#!/usr/bin/env python3
"""Estimate the beat from Spotify's local playback stream. No files or network."""
import argparse
import array
import json
import math
import os
import select
import subprocess
import sys
import time

RATE = 16000
HOP = 320
SECONDS = 8

def command(*args):
    return subprocess.check_output(args, timeout=2, stderr=subprocess.DEVNULL).decode()

def spotify_id():
    return command("playerctl", "--player=spotify", "metadata", "--format", "{{mpris:trackid}}").strip()

def select_stream(inputs, sinks, sources):
    matches = []
    for row in inputs:
        p = row.get("properties") or {}
        if str(p.get("application.name", "")).lower() == "spotify" or str(p.get("application.process.binary", "")).lower() == "spotify" or str(p.get("application.id", "")).lower() == "com.spotify.client":
            if str(row.get("corked", False)).lower() not in ("true", "yes", "1"):
                matches.append(row)
    if len(matches) != 1:
        raise ValueError("Expected exactly one active Spotify audio stream.")
    stream = matches[0]
    sink = next((s for s in sinks if str(s.get("index")) == str(stream.get("sink"))), None)
    if sink is None:
        raise ValueError("Spotify output not found.")
    monitor = sink.get("monitor_source")
    if monitor is None:
        raise ValueError("Spotify output has no monitor.")
    source = next((s for s in sources if str(monitor) in (str(s.get("index")), str(s.get("name")))), None)
    if not source or not str(source.get("name", "")).endswith(".monitor"):
        raise ValueError("No verified output monitor (microphones are never selected).")
    return int(stream["index"]), str(source["name"])

def capture():
    inputs, sinks, sources = (json.loads(command("pactl", "-f", "json", "list", kind))
                              for kind in ("sink-inputs", "sinks", "sources"))
    index, monitor = select_stream(inputs, sinks, sources)
    args = ["parec", "--raw", "--format=s16le", f"--rate={RATE}", "--channels=1",
            "--latency-msec=40", "--process-time-msec=20",
            "--device=" + monitor, "--monitor-stream=" + str(index),
            "--client-name=LyricFlow Beat Detector"]
    proc = subprocess.Popen(args, stdout=subprocess.PIPE, stderr=subprocess.DEVNULL)
    pcm = bytearray()
    deadline = time.monotonic() + SECONDS + 3
    target = RATE * SECONDS * 2
    try:
        while len(pcm) < target:
            remaining = deadline - time.monotonic()
            if remaining <= 0 or not select.select([proc.stdout], [], [], remaining)[0]:
                raise ValueError("Spotify audio monitor timed out.")
            data = os.read(proc.stdout.fileno(), min(8192, target-len(pcm)))
            if not data:
                raise ValueError("Spotify stream monitoring is unavailable.")
            pcm.extend(data)
        end_ms = time.time() * 1000 - 40  # approximate capture buffer delay
    finally:
        if proc.poll() is None:
            proc.terminate()
            try:
                proc.wait(timeout=1)
            except subprocess.TimeoutExpired:
                proc.kill()
                proc.wait()
        proc.stdout.close()
    samples = array.array("h")
    samples.frombytes(pcm)
    if sys.byteorder != "little":
        samples.byteswap()
    return samples, end_ms

def detect(samples, end_ms):
    """Bass/broadband onset envelope, periodicity and grid phase."""
    low = dc = energy = bass = 0.0
    prev_e = prev_b = 0.0
    onsets = []
    for i, sample in enumerate(samples):
        x = sample / 32768
        dc += .009 * (x-dc)
        low += .061 * (x-dc-low)
        energy += (x-dc)**2
        bass += low**2
        if (i+1) % HOP == 0:
            e = math.log1p(30*math.sqrt(energy/HOP))
            b = math.log1p(45*math.sqrt(bass/HOP))
            onsets.append(.7*max(0, b-prev_b)+.3*max(0, e-prev_e))
            prev_e, prev_b = e, b
            energy = bass = 0.0
    if len(onsets) < 200 or max(onsets, default=0) < .035:
        return {"mode": "uncertain", "message": "No clear beat."}
    onsets[0] = 0
    baseline = sorted(onsets)[len(onsets)//2]
    values = [max(0, x-baseline) for x in onsets]
    def corr(lag):
        a, b = values[lag:], values[:-lag]
        denom = math.sqrt(sum(x*x for x in a)*sum(x*x for x in b))
        return sum(x*y for x,y in zip(a,b))/denom if denom else 0
    scores = {lag: corr(lag) for lag in range(13, 77)}
    peaks = [lag for lag in range(15, 75) if scores[lag] >= scores[lag-1] and scores[lag] >= scores[lag+1]]
    if not peaks:
        return {"mode": "uncertain", "message": "No stable tempo."}
    # Fractional lag refinement and phase coverage help reject half/quarter
    # tempos that happen to land on a more exact integer lag.
    total = sum(values)
    candidates = []
    for lag in peaks:
        if scores[lag] < .33 or total <= 0:
            continue
        left, middle, right = scores[lag-1], scores[lag], scores[lag+1]
        denom = left-2*middle+right
        period = lag + max(-.5, min(.5, .5*(left-right)/denom)) if denom < -1e-8 else float(lag)
        def phase_score(phase):
            return sum(v*max(0, 1-abs((i-phase+period/2)%period-period/2)/2.5)
                       for i,v in enumerate(values))
        phase = max(range(round(period)), key=phase_score)
        coverage = phase_score(phase)/total
        if coverage < .19:
            continue
        bpm = 3000/period
        rank = .45*scores[lag]+.55*coverage-.045*abs(math.log2(bpm/115))
        candidates.append((rank, period, phase, scores[lag]))
    if not candidates:
        return {"mode": "uncertain", "message": "No stable tempo or beat phase."}
    _, period, phase, confidence = max(candidates)
    last = phase + math.floor((len(values)-1-phase)/period)*period
    beat_ms = end_ms - (len(values)-1-last)*HOP*1000/RATE
    return {"mode": "ready", "bpm": round(3000/period, 2),
            "confidence": round(confidence, 3), "beat_ms": round(beat_ms)}

def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--track-id", default="")
    parser.add_argument("--request-id", default="")
    args = parser.parse_args()
    try:
        track = spotify_id()
        if not track or (args.track_id and track != args.track_id):
            raise ValueError("Spotify track changed.")
        if command("playerctl", "--player=spotify", "status").strip() != "Playing":
            raise ValueError("Spotify is not playing.")
        samples, end = capture()
        if spotify_id() != track or command("playerctl", "--player=spotify", "status").strip() != "Playing":
            raise ValueError("Spotify changed or paused during analysis.")
        result = detect(samples, end)
    except (OSError, ValueError, subprocess.SubprocessError) as exc:
        result = {"mode": "unavailable", "message": str(exc)}
    print(json.dumps(result))

if __name__ == "__main__":
    main()
