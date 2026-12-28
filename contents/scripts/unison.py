"""Optional Unison client for authorized lyric material; no audio or credentials."""
from __future__ import annotations

import json
import re
import xml.etree.ElementTree as ET
from urllib.parse import urlencode, quote
from urllib.request import Request, build_opener
from urllib.error import HTTPError, URLError

from provider import NoRedirect, retry_seconds

BASE = "https://unison.betterlyrics.org"
MAX_PAYLOAD = 3_000_000
MAX_LYRICS = 1_000_000
ID = re.compile(r"[A-Za-z0-9_-]{1,128}\Z")


def spotify_id(value):
    match = re.fullmatch(r"(?:spotify:track:|(?:/[^/]+)*/[Tt]rack/)?([A-Za-z0-9]{22})", value.strip())
    return match.group(1) if match else ""


def timestamp(value):
    if not value:
        return None
    value = value.strip()
    if re.fullmatch(r"\d+(?:\.\d+)?(?:ms|s|m|h)", value):
        match = re.fullmatch(r"(\d+(?:\.\d+)?)(ms|s|m|h)", value)
        result = float(match[1]) * {"ms": 1, "s": 1000, "m": 60000, "h": 3600000}[match[2]]
    elif re.fullmatch(r"(?:\d+:)?\d+:\d{2}(?:\.\d+)?", value):
        result = 0
        for part in value.split(":"):
            result = result * 60 + float(part)
        result *= 1000
    else:
        return None
    return round(result) if 0 <= result <= 7_200_000 else None


def local_name(tag):
    return tag.rsplit("}", 1)[-1]


def bounds(node):
    start = timestamp(node.get("begin"))
    end = timestamp(node.get("end"))
    duration = timestamp(node.get("dur"))
    if end is None and duration is not None and start is not None:
        end = start + duration
    return start, end


def utf16_len(value):
    return len(value.encode("utf-16-le")) // 2


def parse_ttml(source):
    """Parse absolute clock-time TTML paragraphs and timed descendant spans."""
    if len(source.encode("utf-8")) > MAX_LYRICS or re.search(r"<!\s*(?:DOCTYPE|ENTITY)", source, re.I):
        raise ValueError("Invalid TTML")
    try:
        root = ET.fromstring(source)
    except ET.ParseError as exc:
        raise ValueError("Invalid TTML") from exc
    cues = []
    for p in root.iter():
        if local_name(p.tag) != "p":
            continue
        start, end = bounds(p)
        chunks = []
        # Ignore explicitly marked alternate text (translations and romanization).
        def walk(node, timing=None):
            begin, finish = bounds(node)
            if node is not p and begin is not None:
                timing = (begin, finish)
            if node.text:
                chunks.append((node.text, timing))
            for child in node:
                kind = local_name(child.tag)
                role = " ".join(v for k, v in child.attrib.items() if local_name(k) == "role").lower()
                if kind == "br":
                    chunks.append((" ", None))
                elif not any(mark in role for mark in ("translation", "romanization", "transliteration", "x-bg")):
                    walk(child, timing)
                if child.tail:
                    chunks.append((child.tail, timing))
        walk(p)
        timed = [t for _, t in chunks if t is not None]
        if start is None and timed:
            start = min(t[0] for t in timed)
        if end is None and timed:
            ends = [t[1] for t in timed if t[1] is not None]
            end = max(ends) if ends else None
        if start is None:
            continue
        # Collapse whitespace while keeping original UTF-16 offsets for QML.
        chars = []
        for string, timing in chunks:
            for char in string:
                if char.isspace():
                    if chars and chars[-1][0] != " ":
                        chars.append((" ", None))
                else:
                    chars.append((char, timing))
        if chars and chars[-1][0] == " ":
            chars.pop()
        line = {"ms": start, "text": "".join(c for c, _ in chars)}
        if end is not None and end > start:
            line["end_ms"] = end
        spans = []
        offset = 0
        for char, timing in chars:
            next_offset = offset + utf16_len(char)
            if timing is not None:
                begin, finish = timing
                # A start without an end can still support a timed reveal.
                finish = max(begin, finish if finish is not None else begin)
                if spans and spans[-1]["ms"] == begin and spans[-1]["end_ms"] == finish and spans[-1]["end"] == offset:
                    spans[-1]["end"] = next_offset
                else:
                    spans.append({"start": offset, "end": next_offset, "ms": begin, "end_ms": finish})
            offset = next_offset
        if spans:
            line["segments"] = spans
        cues.append(line)
    cues.sort(key=lambda c: c["ms"])
    # Simultaneous paragraphs share one cue instead of silently losing a line.
    merged = []
    for cue in cues:
        if merged and cue["ms"] == merged[-1]["ms"]:
            previous = merged[-1]
            shift = utf16_len(previous["text"]) + 1
            previous["text"] += "\n" + cue["text"]
            previous.setdefault("segments", []).extend(
                {**seg, "start": seg["start"] + shift, "end": seg["end"] + shift}
                for seg in cue.get("segments", []))
            if cue.get("end_ms") and previous.get("end_ms"):
                previous["end_ms"] = max(previous["end_ms"], cue["end_ms"])
            else:
                previous.pop("end_ms", None)
        else:
            merged.append(cue)
    return merged


def request_json(params):
    request = Request(BASE + "/lyrics?" + urlencode(params), headers={
        "User-Agent": "LyricFlow/1.7.0 (personal desktop widget)",
        "Accept": "application/json",
    })
    with build_opener(NoRedirect()).open(request, timeout=4) as response:
        payload = response.read(MAX_PAYLOAD + 1)
        if len(payload) > MAX_PAYLOAD:
            raise ValueError("Oversized response")
        return json.loads(payload)


def decode_response(payload, parse_lrc):
    if not isinstance(payload, dict) or not payload.get("success") or not isinstance(payload.get("data"), dict):
        return {"mode": "missing", "message": "No matching Unison record."}
    data = payload["data"]
    raw = data.get("lyrics")
    fmt = str(data.get("format", "")).lower()
    if not isinstance(raw, str) or not raw or len(raw.encode("utf-8")) > MAX_LYRICS:
        return {"mode": "missing", "message": "No usable Unison lyrics."}
    submitter = data.get("submitter")
    video = data.get("videoId")
    if not isinstance(submitter, dict):
        return {"mode": "missing", "message": "Unison response lacks contributor attribution."}
    name, key = submitter.get("displayName"), submitter.get("keyId")
    if not isinstance(video, str) or not ID.fullmatch(video) or not isinstance(key, str) or not ID.fullmatch(key) or not isinstance(name, str) or not name.strip() or len(name) > 200:
        return {"mode": "missing", "message": "Unison response lacks contributor attribution."}
    try:
        lines = parse_ttml(raw) if fmt == "ttml" else parse_lrc(raw) if fmt == "lrc" else []
    except ValueError:
        lines = []
    if not any(line["text"] for line in lines):
        return {"mode": "missing", "message": "No usable synchronized Unison lyrics."}
    return {"mode": "ready", "provider": "Unison", "lines": lines,
            "attribution": {"song_url": BASE + "/song/" + quote(video, safe=""),
                            "name": name, "curator_url": BASE + "/curator/" + quote(key, safe="")}}


def lookup(title, artist, album, duration_ms, track_id, parse_lrc):
    # Prefer the exact Spotify ID. Metadata lookup is a fallback if unavailable.
    ident = spotify_id(track_id)
    params = []
    if ident:
        params.append({"spotify": ident})
    if title and artist and 1000 <= duration_ms <= 3_600_000:
        params.append({"song": title, "artist": artist, "album": album,
                       "duration": round(duration_ms / 1000)})
    pending = None
    for query in params:
        try:
            result = decode_response(request_json(query), parse_lrc)
            if result["mode"] == "ready":
                return result
        except HTTPError as exc:
            if exc.code == 404:
                continue
            error = {"mode": "retry", "retry_after": retry_seconds(exc.headers.get("Retry-After")),
                     "message": f"Unison HTTP error {exc.code}; retrying later."}
            if exc.code == 503 and "spotify" in query:
                # The ID resolver may be busy; exact metadata is still usable.
                pending = error
                continue
            return error
        except (URLError, TimeoutError, OSError, ValueError, UnicodeError, RecursionError):
            return {"mode": "retry", "retry_after": 60, "message": "Unison connection or response error."}
    return pending or {"mode": "missing", "message": "No matching synchronized Unison record."}
