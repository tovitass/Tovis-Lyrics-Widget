import QtQuick
import "CatBeat.js" as Beat

Item {
    id: stage
    property string currentText: ""
    property string cueKey: currentText
    property int cueIndex: 0
    property real cueLengthMs: 2000
    property real cueElapsedMs: 0
    property bool live: true
    property bool catTrackPresent: false
    property real catPositionMs: 0
    property var catOptions: ({})
    property var catBeat: null
    property real animationBpm: 120
    readonly property bool proportionalIntro: Number(options.introLinePercent || 0) > 0
    readonly property real effectiveIntroDuration: proportionalIntro ?
        Beat.proportionalIntroDuration(cueLengthMs, options.introLinePercent, 120, 0) :
        Math.max(50,Math.min(3000,Number(options.introDuration || 750)))
    readonly property real effectiveExitDuration: Beat.adaptiveValue(Number(options.exitDuration || 320), animationBpm, options.exitBpmResponse, 50, 4400)
    readonly property real effectiveIdlePeriod: Math.max(300,Math.min(7000,Number(options.idlePeriod || 2300)))
    readonly property real effectiveIdleStrength: Beat.adaptiveValue(Number(options.motionIntensity || 0), animationBpm, options.idleIntensityBpmResponse, 0, 100)/100
    readonly property bool stickToCat: Number(options.positionMode) === 14
    readonly property var catAvoidRect: {
        if ((!catOptions.wrapText && !stickToCat) || !catItem.visible || catItem.opacity <= 0) return null
        var padding = Math.max(0,Number(catOptions.wrapPadding || 0))
        // Union of visible sprite pixels across all four poses (with a
        // small safety inset for filtering). Stable during head animation.
        var hd = catItem.styleIndex === 1
        var left = hd ? 16/240 : 4/48
        var right = hd ? 224/240 : 44/48
        var top = hd ? 5/240 : 1/48
        var bottom = hd ? 215/240 : 44/48
        return {x:catItem.x+catItem.width*left-padding,
                y:catItem.y+catItem.height*top-padding,
                width:catItem.width*(right-left)+2*padding,
                height:catItem.height*(bottom-top)+2*padding,
                wrap:!!catOptions.wrapText}
    }
    readonly property real catFooter: attribution ? Math.min(24, height * .18) : 0
    property real playheadMs: 0
    property var cueSegments: []
    property var attribution: null
    property bool showAttribution: false
    property var activeSegments: []
    property var outgoingSegments: []
    property real outgoingPlayhead: 0
    property real lastActivePlayhead: 0
    onPlayheadMsChanged: {
        if (activeKey === cueKey) lastActivePlayhead = playheadMs
    }
    property bool kineticEnabled: true
    property var options: ({})

    property string activeText: ""
    property string activeKey: ""
    property int activeIndex: 0
    property int placementSequence: -1
    property string outgoingText: ""
    property string outgoingKey: ""
    property int outgoingIndex: 0
    property real outgoingEntrance: 1
    property real entrance: 1
    property real exitProgress: 1
    property real motionClock: 0
    property int entryMs: 600
    property int entryRunMs: 600
    property real entryFrom: 0
    property int exitMs: 240
    property bool initialized: false
    property bool pendingCue: false
    property bool waitingForExit: false

    function duration(configured, factor, fallback) {
        var desired = Math.max(50, Number(configured || fallback))
        return options.fitTiming ? Math.max(50, Math.min(desired, Math.round(cueLengthMs*factor))) : desired
    }
    function commitActive() {
        if(currentText.length && (activeKey !== cueKey || !activeText)) placementSequence++
        activeKey = cueKey
        activeIndex = Math.max(0,placementSequence)
        activeText = currentText
        activeSegments = cueSegments
        lastActivePlayhead = playheadMs
        entranceAnim.stop()
        // The percentage already accounts for line length, so do not apply
        // the old 58% cap. A late update/seek skips the elapsed intro portion.
        entryMs = Math.round(proportionalIntro ? effectiveIntroDuration : duration(effectiveIntroDuration,.58,750))
        entryFrom = proportionalIntro ? Beat.introProgressAt(cueElapsedMs,entryMs) : 0
        entryRunMs = Math.max(1,Math.round(entryMs*(1-entryFrom)))
        entrance = kineticEnabled && Number(options.introMode)!==8 && activeText.length ? entryFrom : 1
        if(entrance < 1) entranceAnim.restart()
    }
    function finishExit() {
        outgoingText = ""
        exitProgress = 1
        if(waitingForExit){
            waitingForExit=false
            commitActive()
        }
    }
    function updateCue() {
        pendingCue=false
        if(!initialized)return
        if(waitingForExit) return // latest cue is read when the old cue finishes
        if(activeText===currentText&&activeKey===cueKey)return
        entranceAnim.stop()
        exitAnim.stop()
        outgoingText=""
        exitProgress=1
        if(kineticEnabled&&activeText.length&&Number(options.exitMode)!==8){
            outgoingKey=activeKey
            outgoingIndex=activeIndex
            outgoingEntrance=entrance
            outgoingSegments=activeSegments
            outgoingPlayhead=lastActivePlayhead
            outgoingText=activeText
            exitProgress=0
            exitMs=Math.round(duration(effectiveExitDuration,.35,320))
            if(!options.overlapTransitions){
                activeText=""
                waitingForExit=true
            } else commitActive()
            exitAnim.restart()
        } else commitActive()
    }
    function requestCue(){
        if(!initialized||pendingCue)return
        pendingCue=true
        Qt.callLater(updateCue)
    }
    onCurrentTextChanged: requestCue()
    onCueKeyChanged: requestCue()
    onCueIndexChanged: requestCue()
    onCueSegmentsChanged: {
        if (activeKey === cueKey) activeSegments = cueSegments
    }
    onKineticEnabledChanged: {
        if(!initialized)return
        exitAnim.stop(); entranceAnim.stop()
        waitingForExit=false; outgoingText=""; exitProgress=1
        commitActive()
    }
    Component.onCompleted: {
        initialized=true
        commitActive()
    }

    NumberAnimation {
        id: entranceAnim
        target: stage
        property: "entrance"
        from: stage.entryFrom
        to: 1
        duration: stage.entryRunMs
        easing.type: Easing.Linear
    }
    NumberAnimation {
        id: exitAnim
        target: stage
        property: "exitProgress"
        from: 0
        to: 1
        duration: stage.exitMs
        easing.type: Easing.Linear
        onFinished: stage.finishExit()
    }
    NumberAnimation {
        id: drift
        target: stage
        property: "motionClock"
        from: 0
        to: Math.PI*2
        duration: Math.round(stage.effectiveIdlePeriod)
        loops: Animation.Infinite
        running: stage.kineticEnabled&&stage.live&&Number(stage.options.idleMode)>0
                 &&(stage.activeText.length>0||stage.outgoingText.length>0)
    }
    // Independent companion behind the lyrics, never an overlay/card.
    CatCompanion {
        id: catItem
        width: Math.max(0, Math.min(Number(stage.catOptions.size || 88), stage.width-12,
                                    stage.height-stage.catFooter-12))
        height: width
        x: 6 + Math.max(0,stage.width-width-12)*Math.max(0,Math.min(1,Number(stage.catOptions.x || 0)/100))
        y: 6 + Math.max(0,stage.height-stage.catFooter-height-12)*Math.max(0,Math.min(1,Number(stage.catOptions.y || 0)/100))
        visible: !!stage.catOptions.enabled && stage.catTrackPresent && width >= 12 &&
                 (stage.live || !stage.catOptions.hideOnPause)
        opacity: Math.max(0,Math.min(1,Number(stage.catOptions.opacity === undefined ? 100 : stage.catOptions.opacity)/100))
        styleIndex: Number(stage.catOptions.style || 0)
        playing: stage.live
        playheadMs: stage.catPositionMs
        bpm: stage.catBeat ? stage.catBeat.bpm : Number(stage.catOptions.bpm || 120)
        beatOffset: Number(stage.catOptions.offset || 0) - (stage.catBeat ? stage.catBeat.origin_ms : 0)
    }

    KineticCue {
        anchors.fill: parent
        anchors.bottomMargin: stage.attribution ? Math.min(24, stage.height * .18) : 0
        avoidRect: stage.catAvoidRect
        idleStrength: stage.effectiveIdleStrength
        cueText: stage.outgoingText
        segments: stage.outgoingSegments
        playheadMs: stage.outgoingPlayhead
        cueKey: stage.outgoingKey
        cueIndex: stage.outgoingIndex
        introProgress: stage.outgoingEntrance
        exitProgress: stage.exitProgress
        motionClock: stage.motionClock
        kineticEnabled: stage.kineticEnabled
        options: stage.options
    }
    KineticCue {
        anchors.fill: parent
        anchors.bottomMargin: stage.attribution ? Math.min(24, stage.height * .18) : 0
        avoidRect: stage.catAvoidRect
        idleStrength: stage.effectiveIdleStrength
        cueText: stage.activeText
        segments: stage.activeSegments
        playheadMs: stage.playheadMs
        cueKey: stage.activeKey
        cueIndex: stage.activeIndex
        introProgress: stage.entrance
        exitProgress: 0
        motionClock: stage.motionClock
        kineticEnabled: stage.kineticEnabled
        options: stage.options
    }

    // Provider-required attribution, shown at the start and end, never a card.
    Text {
        anchors.bottom: parent.bottom
        anchors.horizontalCenter: parent.horizontalCenter
        width: parent.width
        horizontalAlignment: Text.AlignHCenter
        elide: Text.ElideRight
        visible: stage.showAttribution && !!stage.attribution
        textFormat: Text.RichText
        font.pixelSize: 11
        color: stage.options.textColor || "#FFFFFF"
        linkColor: color
        style: Text.Outline
        styleColor: "#252525"
        function escaped(value) {
            return String(value || "").replace(/&/g,"&amp;").replace(/</g,"&lt;").replace(/>/g,"&gt;").replace(/"/g,"&quot;")
        }
        text: stage.attribution ? '<a href="' + escaped(stage.attribution.song_url) + '">Lyrics from Unison</a> · submitted by <a href="' +
                                  escaped(stage.attribution.curator_url) + '">' + escaped(stage.attribution.name) + '</a>' : ""
        onLinkActivated: (link) => {
            if (stage.attribution && (link === stage.attribution.song_url || link === stage.attribution.curator_url)) Qt.openUrlExternally(link)
        }
    }
}
