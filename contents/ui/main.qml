import QtQuick
import QtQuick.Layouts
import org.kde.plasma.plasmoid
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasma5support as Plasma5Support

PlasmoidItem {
    id: root
    Plasmoid.backgroundHints: PlasmaCore.Types.NoBackground
    preferredRepresentation: fullRepresentation

    // A one-shot local process obtains Spotify's MPRIS data using playerctl.
    // The animation clock below runs independently between snapshots.
    property var snapshot: ({ mode: "idle", message: qsTr("Connecting to Spotify…"), lines: [] })
    property string pendingCommand: ""
    property double pendingSince: 0
    property double nowMs: Date.now()
    readonly property bool demo: Plasmoid.configuration.previewMode
    property double demoStarted: Date.now()
    onDemoChanged: {
        demoStarted = Date.now()
        nowMs = demoStarted
    }

    readonly property var demoTrack: ({
        mode: "ready", title: "City Lights", artist: "LyricFlow • original demo",
        track_id: "demo", status: "Playing", duration_ms: 24000,
        lines: [
            {ms: 0, text: "The city settles into blue", end_ms: 3900, segments: [
                {start: 0, end: 3, ms: 0, end_ms: 370},
                {start: 4, end: 6, ms: 450, end_ms: 780},
                {start: 6, end: 8, ms: 780, end_ms: 1050},
                {start: 9, end: 12, ms: 1200, end_ms: 1500},
                {start: 12, end: 16, ms: 1500, end_ms: 1900},
                {start: 17, end: 21, ms: 2100, end_ms: 2500},
                {start: 22, end: 26, ms: 2800, end_ms: 3500}
            ]},
            {ms: 4000, text: "A little light escapes the room"},
            {ms: 8000, text: "Paper stars across the ceiling"},
            {ms: 12000, text: "Every window holds a feeling"},
            {ms: 16000, text: "Let the evening drift away"},
            {ms: 20000, text: "We can start another day"}
        ]
    })
    // Online result belongs to one exact track signature. A late reply cannot
    // display over another song. Local LRC files always take priority.
    readonly property bool lrclibEnabled: Plasmoid.configuration.onlineEnabled
    readonly property bool unisonEnabled: Plasmoid.configuration.unisonEnabled
    readonly property bool onlineEnabled: lrclibEnabled || unisonEnabled
    readonly property string onlineContact: Plasmoid.configuration.onlineContact || ""
    readonly property string onlineKey: JSON.stringify([snapshot.track_id || "",
        snapshot.title || "", snapshot.artist || "", snapshot.album || "", snapshot.duration_ms || 0])
    property var onlineResult: ({mode: "", lines: []})
    property string onlineResultKey: ""
    property string lookupCommand: ""
    property string lookupKey: ""
    property double lookupSince: 0
    property double nextLookupAt: 0
    property double onlineResultAt: 0
    function resetLookup() {
        if (lookupCommand !== "") onlineReader.disconnectSource(lookupCommand)
        lookupCommand = ""
        onlineResult = {mode: "", lines: []}
        onlineResultKey = ""
        nextLookupAt = 0
    }
    onLrclibEnabledChanged: resetLookup()
    onUnisonEnabledChanged: resetLookup()
    onOnlineContactChanged: resetLookup()
    readonly property var track: {
        if (demo) return demoTrack
        if (!onlineEnabled || snapshot.mode !== "missing") return snapshot
        var merged = {}
        for (var field in snapshot) merged[field] = snapshot[field]
        if (onlineResultKey === onlineKey) {
            if (onlineResult.mode === "ready") {
                merged.mode = "ready"
                merged.lines = onlineResult.lines
                merged.provider = onlineResult.provider
                merged.attribution = onlineResult.attribution
            } else {
                merged.message = onlineResult.message || qsTr("Searching for synchronized lyrics…")
            }
        } else {
            merged.message = qsTr("Searching for synchronized lyrics…")
        }
        return merged
    }
    readonly property bool ready: track.mode === "ready"
    readonly property real durationMs: Number(track.duration_ms || 0)
    readonly property real positionMs: {
        if (demo)
            return Math.max(0, nowMs - demoStarted) % 24000
        var position = Number(track.position_ms || 0)
        if (track.status === "Playing")
            position += Math.max(0, Math.min(2500, nowMs - Number(track.sample_ms || nowMs)))
        return Math.max(0, durationMs > 0 ? Math.min(durationMs, position) : position)
    }
    readonly property var lines: track.lines || []
    readonly property real syncTime: positionMs + Number(Plasmoid.configuration.syncOffset || 0)
    readonly property int lineIndex: {
        if (!ready || !lines.length) return -1
        // Find the latest timestamp at or before the playback position.
        var lo = 0, hi = lines.length
        while (lo < hi) {
            var mid = Math.floor((lo + hi) / 2)
            if (Number(lines[mid].ms) <= syncTime)
                lo = mid + 1
            else
                hi = mid
        }
        return lo - 1
    }
    readonly property string currentText: {
        // Deliberately show nothing when paused, between cues, or without lyrics.
        if (ready) {
            if (track.status !== "Playing" || lineIndex < 0) return ""
            if (lines[lineIndex].end_ms && syncTime >= Number(lines[lineIndex].end_ms)) return ""
            return String(lines[lineIndex].text || "")
        }
        // Optional setup diagnostics remain plain text and are off by default.
        if (Plasmoid.configuration.showStatus) {
            if (!onlineEnabled && track.mode === "missing" && track.expected_file)
                return qsTr("Add %1 to your lyrics folder").arg(track.expected_file)
            return track.message || qsTr("Waiting for Spotify…")
        }
        return ""
    }

    function shellQuote(s) {
        return "'" + String(s).replace(/'/g, "'\\''") + "'"
    }

    // Beat analysis is separate from the lyric reader and never blocks it.
    readonly property bool lyricBpmResponse: !!Plasmoid.configuration.kineticEnabled &&
        ((Number(Plasmoid.configuration.idleMode || 0) > 0 &&
          Number(Plasmoid.configuration.idleIntensityBpmResponse || 0) !== 0) ||
         (Number(Plasmoid.configuration.exitMode || 0) !== 8 &&
          Number(Plasmoid.configuration.exitBpmResponse || 0) !== 0))
    readonly property bool autoBeatEnabled: !demo && (lyricBpmResponse ||
        (!!Plasmoid.configuration.catEnabled && !!Plasmoid.configuration.catAutoBeat))
    readonly property string beatPlaybackKey: onlineKey + ":" + String(snapshot.status || "")
    property string beatCommand: ""
    property string beatRequestKey: ""
    property double beatSince: 0
    property double beatNextAt: 0
    property var beatResult: null
    property int beatGeneration: 0
    property int beatRequestGeneration: 0
    readonly property var activeCatBeat: autoBeatEnabled && beatResult &&
        beatResult.key === beatPlaybackKey && nowMs - beatResult.received_ms < 35000 ? beatResult : null
    function resetBeat() {
        beatGeneration++
        beatResult = null
        beatNextAt = 0
    }
    onBeatPlaybackKeyChanged: resetBeat()
    onAutoBeatEnabledChanged: resetBeat()

    function maybeBeat() {
        var now = Date.now()
        if (beatCommand !== "") {
            if (now - beatSince < 30000) return
            beatReader.disconnectSource(beatCommand)
            beatCommand = ""
            beatNextAt = now + 5000
        }
        if (!autoBeatEnabled || snapshot.status !== "Playing" || !snapshot.track_id || now < beatNextAt) return
        var path = decodeURIComponent(Qt.resolvedUrl("../scripts/catbeat.py").toString().replace(/^file:\/\//, ""))
        beatRequestKey = beatPlaybackKey
        beatRequestGeneration = beatGeneration
        beatSince = now
        beatCommand = "python3 " + shellQuote(path) + " --track-id=" + shellQuote(snapshot.track_id) + " --request-id=" + now
        beatReader.connectSource(beatCommand)
    }
    Plasma5Support.DataSource {
        id: beatReader
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            if (sourceName !== root.beatCommand) return
            if (data["stdout"] === undefined && data["exit code"] === undefined) return
            disconnectSource(sourceName)
            root.beatCommand = ""
            if (!root.autoBeatEnabled || root.beatRequestKey !== root.beatPlaybackKey ||
                root.beatRequestGeneration !== root.beatGeneration) return
            var value
            try { value = JSON.parse(String(data["stdout"] || "")) }
            catch (error) { value = {mode: "unavailable"} }
            var now = Date.now()
            if (value.mode === "ready" && isFinite(value.bpm) && value.bpm >= 40 &&
                value.bpm <= 240 && isFinite(value.beat_ms) && Math.abs(now-value.beat_ms)<4000) {
                root.nowMs = now
                root.beatResult = {key: root.beatPlaybackKey, bpm: value.bpm, confidence: value.confidence,
                    origin_ms: root.positionMs - (now - value.beat_ms), received_ms: now}
                root.beatNextAt = now + 5000
            } else {
                // Keep a recent good estimate briefly; then use the manual BPM.
                root.beatNextAt = now + (value.mode === "unavailable" ? 15000 : 4000)
            }
        }
    }

    function poll() {
        if (pendingCommand !== "") {
            if (Date.now() - pendingSince < 4500) return
            executable.disconnectSource(pendingCommand)
            pendingCommand = ""
            snapshot = {mode: "error", message: qsTr("The local Spotify reader timed out."), lines: []}
        }
        var url = Qt.resolvedUrl("../scripts/lyrics.py").toString()
        var path = decodeURIComponent(url.replace(/^file:\/\//, ""))
        var folder = Plasmoid.configuration.lyricsFolder || ""
        pendingCommand = "python3 " + shellQuote(path) + " --folder=" + shellQuote(folder) + " --request-id=" + Date.now()
        pendingSince = Date.now()
        executable.connectSource(pendingCommand)
    }
    function maybeLookup() {
        var now = Date.now()
        if (lookupCommand !== "") {
            if (now - lookupSince < 22000) return
            onlineReader.disconnectSource(lookupCommand)
            if (lookupKey === onlineKey) {
                onlineResultKey = lookupKey
                onlineResult = {mode: "retry", message: qsTr("The lyrics provider timed out.")}
            }
            lookupCommand = ""
            nextLookupAt = Math.max(nextLookupAt, now + 60000)
        }
        if (!onlineEnabled || demo || snapshot.mode !== "missing" || snapshot.status !== "Playing") return
        if (onlineResultKey === onlineKey && onlineResult.mode !== "retry") return
        if (now < nextLookupAt) return
        if (!unisonEnabled && !onlineContact.trim()) {
            onlineResultKey = onlineKey
            onlineResult = {mode: "setup", message: qsTr("Set a public project/contact URL in settings.")}
            return
        }
        var path = decodeURIComponent(Qt.resolvedUrl("../scripts/lyrics.py").toString().replace(/^file:\/\//, ""))
        lookupKey = onlineKey
        lookupSince = now
        lookupCommand = "python3 " + shellQuote(path) + " --online-lookup"
            + " --title=" + shellQuote(snapshot.title || "")
            + " --artist=" + shellQuote(snapshot.artist || "")
            + " --album=" + shellQuote(snapshot.album || "")
            + " --duration-ms=" + Math.max(0, Math.round(Number(snapshot.duration_ms || 0)))
            + " --track-id=" + shellQuote(snapshot.track_id || "")
            + (unisonEnabled ? " --use-unison" : "")
            + (!lrclibEnabled || !onlineContact.trim() ? " --no-lrclib" : "")
            + " --contact=" + shellQuote(onlineContact)
            + " --request-id=" + now
        onlineReader.connectSource(lookupCommand)
    }

    Plasma5Support.DataSource {
        id: onlineReader
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            if (sourceName !== root.lookupCommand) return
            if (data["stdout"] === undefined && data["exit code"] === undefined) return
            var requestKey = root.lookupKey
            disconnectSource(sourceName)
            root.lookupCommand = ""
            var result
            try {
                result = JSON.parse(String(data["stdout"] || ""))
            } catch (error) {
                result = {mode: "retry", retry_after: 60, message: qsTr("Could not read the lyrics provider response.")}
            }
            root.nextLookupAt = Math.max(root.nextLookupAt,
                Date.now() + (result.mode === "retry" ? Math.max(1, Number(result.retry_after || 60)) * 1000 : 500))
            if (root.onlineEnabled && requestKey === root.onlineKey) {
                root.onlineResultKey = requestKey
                root.onlineResult = result
                root.onlineResultAt = Date.now()
            }
        }
    }

    Plasma5Support.DataSource {
        id: executable
        engine: "executable"
        connectedSources: []
        onNewData: (sourceName, data) => {
            if (sourceName !== root.pendingCommand) return
            if (data["stdout"] === undefined && data["exit code"] === undefined) return
            disconnectSource(sourceName)
            root.pendingCommand = ""
            try {
                var value = JSON.parse(String(data["stdout"] || ""))
                root.snapshot = value
                root.nowMs = Date.now()
                root.maybeLookup()
            } catch (error) {
                root.snapshot = {mode: "error", message: qsTr("The local lyrics reader did not return valid data."), lines: []}
            }
        }
    }

    Timer {
        interval: 1000
        repeat: true
        running: true
        triggeredOnStart: true
        onTriggered: { root.poll(); root.maybeLookup(); root.maybeBeat() }
    }
    Timer {
        interval: 60
        repeat: true
        running: root.demo || root.track.status === "Playing"
        onTriggered: root.nowMs = Date.now()
    }

    // Cue duration limits the entry animation for short lyric lines.
    readonly property real cueLengthMs: {
        if (ready && lineIndex >= 0) {
            var start = Number(lines[lineIndex].ms)
            var end = lineIndex + 1 < lines.length ? Number(lines[lineIndex + 1].ms) : (durationMs || start + 2000)
            if (lines[lineIndex].end_ms) end = Math.min(end, Number(lines[lineIndex].end_ms))
            return Math.max(100, end - start)
        }
        return 2000
    }

    fullRepresentation: KineticLyrics {
        Layout.preferredWidth: 650
        Layout.preferredHeight: 340
        Layout.minimumWidth: 130
        Layout.minimumHeight: 70

        currentText: root.currentText
        cueKey: String(root.track.track_id || root.track.title || root.track.mode) + ":" + root.lineIndex + ":" + root.currentText
        cueIndex: Math.max(0,root.lineIndex)
        cueLengthMs: root.cueLengthMs
        cueElapsedMs: root.ready && root.lineIndex >= 0 ?
            Math.max(0, root.syncTime - Number(root.lines[root.lineIndex].ms || 0)) : 0
        playheadMs: root.syncTime
        cueSegments: root.ready && root.lineIndex >= 0 ? (root.lines[root.lineIndex].segments || []) : []
        attribution: root.track.provider === "Unison" && root.track.status === "Playing" ? root.track.attribution : null
        showAttribution: !!attribution && (root.nowMs - root.onlineResultAt < 5000 ||
                         root.lineIndex >= root.lines.length - 1 || root.lineIndex === 0)
        live: root.demo || root.track.status === "Playing"
        catTrackPresent: root.demo || root.track.status === "Playing" || root.track.status === "Paused"
        catPositionMs: root.positionMs
        catBeat: Plasmoid.configuration.catAutoBeat ? root.activeCatBeat : null
        animationBpm: root.activeCatBeat ? root.activeCatBeat.bpm : Number(Plasmoid.configuration.catBpm || 120)
        catOptions: ({
            enabled: Plasmoid.configuration.catEnabled,
            style: Plasmoid.configuration.catStyle,
            size: Plasmoid.configuration.catSize,
            x: Plasmoid.configuration.catX,
            y: Plasmoid.configuration.catY,
            bpm: Plasmoid.configuration.catBpm,
            offset: Plasmoid.configuration.catOffset,
            opacity: Plasmoid.configuration.catOpacity,
            hideOnPause: Plasmoid.configuration.catHideOnPause,
            wrapText: Plasmoid.configuration.catWrapText,
            wrapPadding: Plasmoid.configuration.catWrapPadding
        })
        kineticEnabled: Plasmoid.configuration.kineticEnabled
        options: ({
            fontFamily: Plasmoid.configuration.fontFamily,
            fontSize: Plasmoid.configuration.fontSize,
            bold: Plasmoid.configuration.bold,
            italic: Plasmoid.configuration.italic,
            letterSpacing: Plasmoid.configuration.letterSpacing,
            sizeVariation: Plasmoid.configuration.sizeVariation,
            verticalVariation: Plasmoid.configuration.verticalVariation,
            wordTilt: Plasmoid.configuration.wordTilt,
            phraseMode: Plasmoid.configuration.phraseMode,
            rowTilt: Plasmoid.configuration.rowTilt,
            stairStep: Plasmoid.configuration.stairStep,
            sidewaysChance: Plasmoid.configuration.sidewaysChance,
            sidewaysMaxLetters: Plasmoid.configuration.sidewaysMaxLetters,
            wordSpacing: Plasmoid.configuration.wordSpacing,
            lineGap: Plasmoid.configuration.lineGap,
            colorMode: Plasmoid.configuration.colorMode,
            textColor: Plasmoid.configuration.textColor,
            accentColor: Plasmoid.configuration.accentColor,
            palette: Plasmoid.configuration.palette,
            textOpacity: Plasmoid.configuration.textOpacity,
            textEffect: Plasmoid.configuration.textEffect,
            shadowColor: Plasmoid.configuration.shadowColor,
            richTiming: Plasmoid.configuration.richTiming,
            introUnit: Plasmoid.configuration.introUnit,
            introMode: Plasmoid.configuration.introMode,
            introDuration: Plasmoid.configuration.introDuration,
            introLinePercent: Plasmoid.configuration.introLinePercent,
            introStagger: Plasmoid.configuration.introStagger,
            introEase: Plasmoid.configuration.introEase,
            reverseIntro: Plasmoid.configuration.reverseIntro,
            animationDistance: Plasmoid.configuration.animationDistance,
            fitTiming: Plasmoid.configuration.fitTiming,
            idleMode: Plasmoid.configuration.idleMode,
            motionIntensity: Plasmoid.configuration.motionIntensity,
            idleIntensityBpmResponse: Plasmoid.configuration.idleIntensityBpmResponse,
            idleDistance: Plasmoid.configuration.idleDistance,
            idlePeriod: Plasmoid.configuration.idlePeriod,
            exitUnit: Plasmoid.configuration.exitUnit,
            exitMode: Plasmoid.configuration.exitMode,
            exitDuration: Plasmoid.configuration.exitDuration,
            exitBpmResponse: Plasmoid.configuration.exitBpmResponse,
            exitStagger: Plasmoid.configuration.exitStagger,
            reverseExit: Plasmoid.configuration.reverseExit,
            overlapTransitions: Plasmoid.configuration.overlapTransitions,
            positionMode: Plasmoid.configuration.positionMode,
            lineAlign: Plasmoid.configuration.lineAlign,
            customX: Plasmoid.configuration.customX,
            customY: Plasmoid.configuration.customY,
            travel: Plasmoid.configuration.travel,
            edgePadding: Plasmoid.configuration.edgePadding,
            lineWidth: Plasmoid.configuration.lineWidth
        })
    }
}
