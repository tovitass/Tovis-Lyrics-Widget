#!/usr/bin/env python3
"""Read Spotify MPRIS metadata and user-supplied LRC files.

An explicitly enabled provider command can look up authorized lyrics.
"""
from __future__ import annotations

import argparse
import json
import os
from pathlib import Path
import re
import subprocess
import time
import unicodedata
from typing import Any

MAX_LRC_BYTES = 1_000_000
SEPARATOR = "\x1f"
FIELDS = ("title", "artist", "album", "mpris:trackid", "status", "position", "mpris:length")
FORMAT = SEPARATOR.join("{{" + field + "}}" for field in FIELDS)
TIME_TAG = re.compile(r"\[(\d{1,4}):(\d{1,2})(?:[.:](\d{1,3}))?\]")
META_TAG = re.compile(r"^\s*\[([a-zA-Z]+)\s*:(.*?)\]\s*$", re.MULTILINE)
WORD_TAG = re.compile(r"<\d{1,4}:\d{1,2}(?:[.:]\d{1,3})?>")

def normalize(value: str) -> str:
    value = unicodedata.normalize("NFKC", value).casefold()
    return "".join(ch for ch in value if ch.isalnum())

def default_directory() -> Path:
    return Path(os.environ.get("XDG_DATA_HOME") or Path.home() / ".local/share") / "lyricflow" / "lyrics"

def safe_directory(value: str) -> Path:
    path = Path(os.path.expandvars(value)).expanduser() if value.strip() else default_directory()
    return path.resolve()

def metadata(text: str) -> dict[str, str]:
    return {match[1].lower(): match[2].strip() for match in META_TAG.finditer(text)}

def parse_lrc(text: str) -> list[dict[str, Any]]:
    """Standard LRC timestamps, repeated timestamps, offsets, blank cue breaks.

    A positive LRC offset advances the displayed lyrics.
    Enhanced-LRC inline word timing is stripped; synchronization is line-level.
    """
    text = text.lstrip("\ufeff")
    tags = metadata(text)
    try:
        offset = int(tags.get("offset", "0"))
    except ValueError:
        offset = 0

    by_time: dict[int, list[str]] = {}
    seen: set[tuple[int, str]] = set()
    for raw in text.splitlines():
        # Consume only leading timestamps; bracketed text in lyrics is preserved.
        body = raw.lstrip()
        times: list[int] = []
        while (match := TIME_TAG.match(body)) is not None:
            minute, second, fraction = match.groups()
            if int(second) < 60:
                ms = int(minute) * 60_000 + int(second) * 1000
                ms += int((fraction or "").ljust(3, "0"))
                times.append(max(0, ms - offset))
            body = body[match.end():].lstrip()
        if not times:
            continue
        line = WORD_TAG.sub("", body).strip()
        for ms in times:
            if (ms, line) not in seen:
                by_time.setdefault(ms, []).append(line)
                seen.add((ms, line))
    return [{"ms": ms, "text": "\n".join(filter(None, by_time[ms]))}
            for ms in sorted(by_time)]

def read_lrc(path: Path) -> str:
    if path.is_symlink() or not path.is_file() or path.stat().st_size > MAX_LRC_BYTES:
        return ""
    return path.read_text(encoding="utf-8-sig", errors="replace")

def filename_component(value: str) -> str:
    return re.sub(r'[\\/:*?"<>|\x00-\x1f]', "_", value).strip(" .")[:80] or "Unknown"

def suggested_name(artist: str, title: str) -> str:
    return f"{filename_component(artist)} - {filename_component(title)}.lrc"

def find_lyrics(folder: Path, artist: str, title: str) -> tuple[Path | None, list[dict[str, Any]]]:
    """Prefer Artist - Title names; then use exact LRC [ar:] and [ti:] tags."""
    if not artist or not title or not folder.is_dir():
        return None, []
    wanted = {normalize(f"{artist} - {title}"), normalize(f"{title} - {artist}")}
    target_artist, target_title = normalize(artist), normalize(title)
    try:
        files = sorted((p for p in folder.iterdir()
                        if p.suffix.lower() == ".lrc" and not p.is_symlink() and p.is_file()),
                       key=lambda p: p.name.casefold())
    except OSError:
        return None, []
    for path in files:
        if normalize(path.stem) in wanted:
            try:
                lines = parse_lrc(read_lrc(path))
                if lines:
                    return path, lines
            except OSError:
                continue
    for path in files:
        try:
            content = read_lrc(path)
            tags = metadata(content)
            if normalize(tags.get("ar", "")) == target_artist and normalize(tags.get("ti", "")) == target_title:
                lines = parse_lrc(content)
                if lines:
                    return path, lines
        except OSError:
            continue
    return None, []

def integer_milliseconds(value: str) -> int | None:
    try:
        microseconds = int(value.strip())
        return microseconds // 1000 if microseconds >= 0 else None
    except (ValueError, AttributeError):
        return None

def playback() -> dict[str, Any]:
    try:
        result = subprocess.run(
            ["playerctl", "--player=spotify", "metadata", "--format", FORMAT],
            capture_output=True, text=True, timeout=1.5, check=False,
            encoding="utf-8", errors="replace"
        )
    except FileNotFoundError:
        return {"mode": "error", "message": "Install playerctl to connect to Spotify."}
    except (subprocess.TimeoutExpired, OSError):
        return {"mode": "error", "message": "Spotify playback is not responding."}
    if result.returncode:
        return {"mode": "idle", "message": "Open the Spotify desktop app and play a song."}
    fields = result.stdout.rstrip("\r\n").split(SEPARATOR)
    if len(fields) != len(FIELDS):
        return {"mode": "error", "message": "Could not read Spotify playback metadata."}
    title, artist, album, track_id, status, position, duration = (field.strip() for field in fields)
    if not title or status not in {"Playing", "Paused"}:
        return {"mode": "idle", "message": "Play a song in Spotify to begin."}
    pos = integer_milliseconds(position)
    return {
        "mode": "track", "title": title, "artist": artist, "album": album, "track_id": track_id,
        "status": status, "position_ms": pos, "duration_ms": integer_milliseconds(duration) or 0,
        "sample_ms": int(time.time() * 1000),
    }

def snapshot(folder_value: str = "") -> dict[str, Any]:
    folder = safe_directory(folder_value)
    try:
        if not folder_value.strip():
            folder.mkdir(parents=True, exist_ok=True)
    except OSError:
        pass
    state: dict[str, Any] = {
        "folder": str(folder), "folder_url": folder.as_uri(),
        "lines": [], "title": "", "artist": "", "album": "", "track_id": "", "status": "",
        "position_ms": 0, "duration_ms": 0, "sample_ms": int(time.time() * 1000),
        "file": "", "expected_file": "", "message": ""
    }
    state.update(playback())
    if state["mode"] != "track":
        return state
    if state["position_ms"] is None:
        state.update(mode="error", position_ms=0, message="Spotify is not reporting a playback position.")
        return state
    state["expected_file"] = suggested_name(state["artist"], state["title"])
    path, lines = find_lyrics(folder, state["artist"], state["title"])
    if path is None:
        state.update(mode="missing", message="Add a synced LRC file for this track.")
        return state
    state.update(mode="ready", file=str(path), lines=lines)
    return state

def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--folder", default="", help="Folder containing your LRC files")
    parser.add_argument("--request-id", default="", help=argparse.SUPPRESS)
    parser.add_argument("--online-lookup", action="store_true", help="Look up authorized synced lyrics")
    parser.add_argument("--title", default="")
    parser.add_argument("--artist", default="")
    parser.add_argument("--album", default="")
    parser.add_argument("--duration-ms", type=int, default=0)
    parser.add_argument("--contact", default="", help="Public app/project contact URL for the provider")
    parser.add_argument("--track-id", default="")
    parser.add_argument("--use-unison", action="store_true")
    parser.add_argument("--no-lrclib", action="store_true")
    args = parser.parse_args()
    try:
        if args.online_lookup:
            state = {"mode": "missing", "message": "No online provider enabled."}
            if args.use_unison:
                from unison import lookup as lookup_unison
                state = lookup_unison(args.title, args.artist, args.album, args.duration_ms,
                                      args.track_id, parse_lrc)
            if state["mode"] != "ready" and not args.no_lrclib:
                from provider import lookup
                fallback = lookup(args.title, args.artist, args.album, args.duration_ms,
                                  args.contact, parse_lrc, normalize)
                if fallback["mode"] == "ready" or state["mode"] != "retry":
                    state = fallback
        else:
            state = snapshot(args.folder)
        print(json.dumps(state, ensure_ascii=False))
    except (OSError, ValueError, RuntimeError) as exc:
        # Keep errors machine-readable for the widget.
        print(json.dumps({"mode": "error", "message": f"LyricFlow: {exc}"}))

if __name__ == "__main__":
    main()
