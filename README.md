# Tovi's Lyrics Widget

A native KDE Plasma 6 widget that displays floating, time-synced lyrics
directly on the desktop. No background, panel, player controls, or other
visible interface. Each cue is arranged as living typography with separate letter
entrances, idle effects, exits, multiple colour modes, and movable placement.

## Install on Fedora KDE

```bash
sudo dnf install playerctl plasma5support
kpackagetool6 -t Plasma/Applet -i ~/Downloads/LyricFlow-1.8.0.plasmoid
```

If updating the installed widget, leave the existing instance on the desktop
so its settings are preserved, and use `-u` instead of `-i`:

```bash
kpackagetool6 -t Plasma/Applet -u ~/Downloads/LyricFlow-1.8.0.plasmoid
systemctl --user restart plasma-plasmashell.service
```

Right-click the desktop, enter Edit Mode / Add Widgets, search for
**LyricFlow Studio**, and drag the widget onto the desktop. You can move and
resize it like any Plasma widget. It stays behind normal windows.

The widget is intentionally completely invisible when there are no lyrics,
when music is paused, or before the first timestamp. Use desktop Edit Mode
to find the widget and right-click to configure it. New widgets start with the
built-in preview automatically. Turn off **Preview sample** in Playback and apply
to follow Spotify; the choice is saved for that widget.

You can also test it in a separate window:

```bash
plasmawindowed io.github.tovitas.lyricflow
```

## Unison (optional, first choice)

In **Playback**, enable **Unison**. No API key, account or contact URL is required for Unison.
Turn preview off. Local LRC files still take priority; optionally keep LRCLIB
enabled with its existing URL as a fallback. Unison receives the Spotify
track ID or song/artist/album/duration, never account credentials.
Unison's community database is free for personal non-commercial use;
it does not grant rights to the underlying lyrics. See
https://unison.betterlyrics.org/docs. The required linked provider/contributor
credit appears at the start and end of Unison-sourced lyrics, without a card.

In **Intro animation**, enable **Let Unison override intro speed** for rich-sync.
Absolute-clock TTML spans contain real syllable timestamps; letters are
interpolated within each timed span and words start at their first timed
character. The reveal schedule and per-character fade follow those timestamps
instead of your manual intro duration, reverse order or stagger. Turn the
override off to use your own timing. Whole-line and Instant reveals use their
ordinary animation settings.
Plain, whole-line, untimed, complex-script and unsupported TTML material
uses the existing simpler behavior or falls back to LRCLIB if no synced
cue can be parsed. Linked-video version matches may have timing differences.
The original preview's first line demonstrates timed spans without music.

## LRCLIB fallback (optional)

LRCLIB offers a documented free public API, with no account or API key
required. It is not a blanket copyright license. Only enable retrieval for
lyrics you are authorized to display; see https://lrclib.net/terms and
https://lrclib.net/docs.

In LyricFlow's settings:

1. Enable **LRCLIB fallback**.
2. Enter a public app/project contact URL you control. The provider requests
   client identification including an app version and a project/contact URL.
   Do not enter a password, private link, or personal credentials.
3. Enable **Show playback status** while testing and disable
   preview mode. Apply the settings and play an authorized track.

The widget automatically checks the current title, artist, album and duration
for matching records, queries lightweight search metadata and retrieves a
single existing record if it matches. Online lookup is independent of
playback polling, and responses are kept only in the widget's memory.
The app sends track title and artist, and your selected URL in its client
identification header, to LRCLIB. The app does not download audio, modify
Spotify, or send your Spotify account or credentials. Availability is not
guaranteed for all tracks. Missing, untimed, mismatched and unavailable
records stay blank unless troubleshooting is enabled.

A matching local LRC file takes priority over online lookup.

## Synchronized local lyrics

Play a track in the Spotify desktop client. Add a synced LRC file you have
permission to use to `~/.local/share/lyricflow/lyrics/` (or
`$XDG_DATA_HOME/lyricflow/lyrics/` if set). By default the local reader
creates this directory. You can configure a different existing directory.

Name the file `Artist - Song Title.lrc`. The app also supports
`Title - Artist.lrc` or exact LRC metadata tags. For example, an original
sample demonstrating the format:

```text
[ar:Example Artist]
[ti:City Lights]
[00:00.00]The city settles into blue
[00:04.00]A little light escapes the room
[00:08.00]Paper stars across the ceiling
```

The example is not an actual Spotify track. The title/artist must match the
playing track. The widget automatically finds matching local files and tracks
playback, pause, resume, seeking and track changes. Lyrics are not bundled. Spotify's local MPRIS data does not provide lyrics.

To diagnose an absent file, temporarily enable **Show playback status** in settings. This will display the expected LRC filename or a
playback connection message as plain text. Otherwise missing lyrics are silent.

## Settings

- **Loadouts:** five factory styles: Midnight Pulse, Neon Drift, Paper Ghost,
  Pixel Riot and Velvet Orbit. Load and Apply, or overwrite any slot with
  your current style and optionally rename it. Restore original resets that
  slot to its factory definition. Overrides are stored per widget; loading
  a slot leaves playback, provider, preview and sync-offset settings alone.

- **Playback:** local lyrics, authorized providers, sync offset, preview and status.
- **Typography:** font, size, weight, letter spacing, word variation and tilt.
- **Colour:** palettes, accent, opacity and text edges.
- **Layout & position:** fixed, moving or cat-attached placement, row alignment,
  bounds, line breaks, rotation and sideways words.
- **Intro animation:** fixed duration or percentage of the lyric interval,
  syllable timing, reveal, easing, stagger and direction. Intro timing does not
  use BPM.
- **Idle & outro:** fixed or BPM-responsive idle intensity and exit duration;
  the idle loop period is always fixed.
- **Cat companion:** optional pixel or high-resolution dancer, position,
  collision-only wrapping and manual or automatic tempo. BPM-responsive idle
  and outro modes also work with the cat hidden. Beat analysis uses the local
  Spotify playback stream in memory; no audio is saved or uploaded.

The default style uses a letter-by-letter rising reveal, purple emphasized
words, a gentle wiggle, fading old lines, and alternating diagonals.

### Let lyrics move across the whole desktop

Enter Plasma desktop Edit Mode and **resize the widget to cover the region
where you want lyrics to appear**. Its transparent rectangle is the movement
area: all coordinates are relative to that rectangle, not arbitrary windows
or other monitors. If a cue fills most of the area, there is naturally less
room to reposition it. Select Centre, fixed corners, moving placement or
Custom position in the Positioning tab. You can also adjust the maximum line
width or edge padding to leave more room.

With rich TTML, the animation follows provided syllable timestamps; letters are interpolated within those spans. LRC and line-level TTML fall back to the existing line-based animations. Long cues and complex-script
lyrics fall back to ordinary text for readability. A positive sync offset
advances the line; negative values delay it.

## Troubleshooting

If Spotify is not detected, check its local MPRIS player:

```bash
playerctl -l
playerctl --player=spotify metadata --format '{{artist}} - {{title}}'
playerctl --player=spotify position
```

Browser playback and remote sessions might not expose a compatible Spotify
MPRIS player. If the updated widget does not appear immediately or still
shows the old design, restart the plasma-plasmashell user service or log out
and back in. Avoid removing the widget, as that resets its per-widget settings.

Uninstall after removing the widget from the desktop:

```bash
kpackagetool6 -t Plasma/Applet -r io.github.tovitas.lyricflow
```

Uninstalling does not remove local lyric files.

## Implementation and validation

The package contains QML, KConfig and a Python helper using only Python's
standard library and playerctl. No Spotify patch, audio recording,
or Spotify credentials are involved. Network calls require an enabled provider. Backend tests use mocked playback and provider responses with original fixtures. JavaScript tests cover layout, color, placement, letter reveal, and timestamp-driven animation. The full Plasma 6 runtime and live provider responses still need verification on a Fedora KDE desktop. No actual lyrics are bundled.
