"""Optional free public API client, for lyric content the user is authorized to use.

No automatic requests until the user opts in. Searches metadata first, then
retrieves a single existing record; never uploads, scrapes, or triggers an
external-source search. The widget retains results only in memory.
"""
from __future__ import annotations

import email.utils
import json
import math
import time
from urllib.parse import urlencode, urlsplit
from urllib.request import Request, build_opener, HTTPRedirectHandler
from urllib.error import HTTPError, URLError

BASE = "https://lrclib.net"
MAX_JSON = 3_000_000
TIMEOUT = 4
VERSION = "1.3.0"


class NoRedirect(HTTPRedirectHandler):
    def redirect_request(self, *args, **kwargs):
        return None


def retry_seconds(value: str | None, default: int = 60) -> int:
    if value:
        try:
            return max(1, int(value))
        except ValueError:
            try:
                stamp = email.utils.parsedate_to_datetime(value).timestamp()
                return max(1, math.ceil(stamp - time.time()))
            except (ValueError, TypeError, OverflowError):
                pass
    return default


def valid_contact(contact: str) -> bool:
    if len(contact) > 400 or any(ord(char) < 33 or ord(char) > 126 for char in contact):
        return False
    try:
        url = urlsplit(contact)
        return bool(url.scheme in ("https", "http") and url.hostname and
                    not url.username and not url.password and not url.query and not url.fragment)
    except ValueError:
        return False


def request_json(path: str, contact: str):
    request = Request(BASE + path, headers={
        "User-Agent": f"LyricFlow/{VERSION} ({contact})",
        "Accept": "application/json",
    })
    with build_opener(NoRedirect()).open(request, timeout=TIMEOUT) as response:
        payload = response.read(MAX_JSON + 1)
        if len(payload) > MAX_JSON:
            raise ValueError("Oversized response")
        return json.loads(payload)


def matches(row, title, artist, duration_ms, normalize):
    if not isinstance(row, dict):
        return False
    name = row.get("trackName")
    performer = row.get("artistName")
    duration = row.get("duration")
    if not isinstance(name, str) or not isinstance(performer, str):
        return False
    try:
        close = abs(float(duration) * 1000 - duration_ms) <= 2000
    except (ValueError, TypeError, OverflowError):
        return False
    return bool(close and normalize(name) == normalize(title) and
                normalize(performer) == normalize(artist))


def select_record(rows, title, artist, album, duration_ms, normalize):
    """Match only title/artist and duration; prefer the exact album."""
    if not isinstance(rows, list):
        return None
    candidates = []
    for row in rows:
        if not matches(row, title, artist, duration_ms, normalize):
            continue
        if row.get("instrumental") or not row.get("hasSyncedLyrics"):
            continue
        if type(row.get("id")) is not int or row["id"] <= 0:
            continue
        candidates.append(row)
    if not candidates:
        return None
    album_matches = [row for row in candidates
                     if album and isinstance(row.get("albumName"), str) and
                     normalize(row["albumName"]) == normalize(album)]
    pool = album_matches if album_matches else candidates
    pool.sort(key=lambda row: (abs(float(row["duration"]) * 1000 - duration_ms), row["id"]))
    # If multiple different albums remain and none match, don't guess between versions.
    if not album_matches and len({normalize(str(row.get("albumName", ""))) for row in pool}) > 1:
        return None
    return pool[0]


def lookup(title, artist, album, duration_ms, contact, parse_lrc, normalize):
    if not valid_contact(contact):
        return {"mode": "setup", "message": "Set a public project/contact URL in LyricFlow settings."}
    if not title or not artist or not (1000 <= duration_ms <= 3_600_000):
        return {"mode": "missing", "message": "Spotify has not provided a complete track signature."}
    try:
        query = urlencode({"track_name": title, "artist_name": artist})
        # Search metadata only; this beta endpoint does not include lyric text.
        rows = request_json("/api/v2/search?" + query, contact)
        selected = select_record(rows, title, artist, album, duration_ms, normalize)
        if selected is None:
            return {"mode": "missing", "message": "No matching synchronized LRCLIB record."}
        # Be considerate of the free service.
        time.sleep(0.35)
        record = request_json("/api/get/" + str(selected["id"]), contact)
        if not matches(record, title, artist, duration_ms, normalize) or record.get("id") != selected["id"]:
            return {"mode": "missing", "message": "The returned record did not match this track."}
        data = record.get("syncedLyrics")
        if not isinstance(data, str) or not data or len(data.encode("utf-8")) > 1_000_000:
            return {"mode": "missing", "message": "No synchronized lyrics for this track."}
        lines = parse_lrc(data)
        if not any(line["text"] for line in lines):
            return {"mode": "missing", "message": "No valid timestamps in the LRCLIB record."}
        return {"mode": "ready", "lines": lines, "provider": "LRCLIB"}
    except HTTPError as exc:
        if exc.code == 404:
            return {"mode": "missing", "message": "No matching LRCLIB record or endpoint unavailable."}
        if exc.code in (429, 503):
            return {"mode": "retry", "retry_after": retry_seconds(exc.headers.get("Retry-After")),
                    "message": "LRCLIB is busy; waiting before retrying."}
        return {"mode": "retry", "retry_after": 60, "message": f"LRCLIB HTTP error {exc.code}."}
    except (URLError, TimeoutError, OSError, ValueError, UnicodeError):
        return {"mode": "retry", "retry_after": 60, "message": "LRCLIB connection or response error."}
