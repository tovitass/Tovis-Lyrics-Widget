import QtQuick
import "KineticLayout.js" as Typography

Item {
    id: cue
    property string cueText: ""
    property string cueKey: ""
    property int cueIndex: 0
    property real introProgress: 1
    property real exitProgress: 0
    property real motionClock: 0
    property bool kineticEnabled: true
    property var options: ({})
    property var avoidRect: null
    property real idleStrength: strength
    property var segments: []
    property real playheadMs: 0
    readonly property bool richTiming: kineticEnabled && !!options.richTiming && segments.length > 0 && Number(options.introUnit || 0) !== 2 && Number(options.introMode || 0) !== 8
    function revealLetter(wordData, letterData) {
        var unit = Number(options.introUnit || 0)
        if (richTiming) {
            var glyph = unit === 1 ? wordData.letters[0] : letterData
            // A rich-sync cue controls both reveal schedule and local fade.
            // Its speed is independent of the configured intro duration.
            var value = Typography.timedProgress(segments, glyph.start, glyph.end, playheadMs, 140)
            if (value >= 0) return value
        }
        return revealAt(introProgress, unit, Number(options.introStagger || 0),
                        !!options.reverseIntro, wordData.index, letterData.index)
    }
    readonly property real strength: Math.max(0,Math.min(1,Number(options.motionIntensity || 0)/100))
    readonly property real alpha: Math.max(0,Math.min(1,Number(options.textOpacity === undefined?100:options.textOpacity)/100))
    readonly property int introKind: kineticEnabled ? Number(options.introMode || 0) : 8
    readonly property int exitKind: kineticEnabled ? Number(options.exitMode || 0) : 8
    readonly property int idleKind: kineticEnabled ? Number(options.idleMode || 0) : 0
    readonly property real amplitude: kineticEnabled ? Math.min(Number(options.animationDistance || 0),Math.max(0,Math.min(width,height)*.12)) : 0
    readonly property real idleDistance: kineticEnabled ? Math.min(Number(options.idleDistance || 0),Math.max(0,Math.min(width,height)*.08)) * idleStrength : 0

    FontMetrics {
        id: metrics
        font.family: cue.options.fontFamily || "sans-serif"
        font.pixelSize: Math.max(12,Number(cue.options.fontSize || 44))
        font.weight: cue.options.bold ? Font.Bold : Font.Normal
        font.italic: !!cue.options.italic
        font.letterSpacing: Number(cue.options.letterSpacing || 0)
    }
    readonly property var composition: {
        var settings = {}
        for (var k in options) settings[k] = options[k]
        settings.avoidRect = cue.avoidRect
        settings.cueIndex = cueIndex
        settings.cueKey = cueKey
        settings.plain = !kineticEnabled
        var f = metrics.font
        return Typography.build(cueText, function(w) { return metrics.advanceWidth(w) },
                                metrics.height, metrics.advanceWidth(" "), width, height,
                                strength, true, settings)
    }

    function revealAt(progress, unit, stagger, reverse, wordIndex, letterIndex) {
        var rank = unit === 0 ? letterIndex : unit === 1 ? wordIndex : 0
        var count = unit === 0 ? composition.total : unit === 1 ? composition.words.length : 1
        return Typography.revealProgress(progress,rank,count,stagger,reverse)
    }
    function styleMode() {
        return Number(options.textEffect) === 1 ? Text.Outline :
               Number(options.textEffect) === 2 ? Text.Raised :
               Number(options.textEffect) === 3 ? Text.Sunken : Text.Normal
    }
    visible: cueText.length > 0 && exitProgress < 1

    Repeater {
        model: cue.composition.fallback ? [] : cue.composition.words
        delegate: Item {
            id: word
            required property var modelData
            readonly property real a: cue.motionClock + modelData.phase
            readonly property real travel: cue.idleDistance * modelData.fit
            readonly property real sway: Math.sin(a)
            readonly property real wave: Math.sin(2*a)

            width: modelData.width
            height: modelData.height
            x: modelData.x + (cue.idleKind === 2 ? wave*travel*.42 :
                            cue.idleKind === 5 ? sway*travel*.65 :
                            cue.idleKind === 6 ? Math.sin(a*7)*travel*.28 :
                            cue.idleKind === 7 ? Math.cos(a)*travel*.65 : 0)
            y: modelData.y + (cue.idleKind === 1 ? sway*travel :
                            cue.idleKind === 2 ? sway*travel*.55 :
                            cue.idleKind === 6 ? Math.sin(a*9)*travel*.20 :
                            cue.idleKind === 7 ? sway*travel*.65 : 0)
            rotation: modelData.tilt + (cue.idleKind === 2 ? wave*cue.idleStrength*3 :
                      cue.idleKind === 5 ? sway*cue.idleStrength*6 : 0)
            scale: cue.idleKind === 4 ? 1 + sway*.065*cue.idleStrength : 1

            Item {
                id: wordGlyphs
                anchors.centerIn: parent
                width: word.modelData.advance
                height: metrics.height
                transform: Scale {
                    origin.x: wordGlyphs.width/2
                    origin.y: wordGlyphs.height/2
                    xScale: word.modelData.sx
                    yScale: word.modelData.sy
                }
                Repeater {
                    model: word.modelData.letters
                    delegate: Text {
                        id: letter
                        required property var modelData
                        readonly property real rawIn: cue.introKind === 8 ? 1 :
                            cue.revealLetter(word.modelData,modelData)
                        readonly property real rawOut: cue.exitKind === 8 ? (cue.exitProgress > 0 ? 1 : 0) :
                            cue.revealAt(cue.exitProgress,Number(cue.options.exitUnit || 0),Number(cue.options.exitStagger || 0),
                                         !!cue.options.reverseExit,word.modelData.index,modelData.index)
                        readonly property real inEase: Typography.easing(rawIn,Number(cue.options.introEase || 0))
                        readonly property real outEase: Typography.easeIn(rawOut)
                        readonly property real travel: cue.amplitude / Math.max(.25, word.modelData.sx)
                        readonly property real signX: modelData.index % 2 ? 1 : -1
                        readonly property real signY: modelData.index % 3 ? 1 : -1
                        readonly property real introX: cue.introKind === 7 ? signX*travel*(1-inEase) :
                                                     cue.introKind === 5 ? -travel*(1-inEase) : 0
                        readonly property real introY: cue.introKind === 2 ? travel*(1-inEase) :
                                                     cue.introKind === 3 ? -travel*(1-inEase) :
                                                     cue.introKind === 7 ? signY*travel*(1-inEase) : 0
                        readonly property real exitX: cue.exitKind === 5 ? signX*travel*outEase : 0
                        readonly property real exitY: cue.exitKind === 1 ? -travel*outEase :
                                                    cue.exitKind === 2 ? travel*outEase :
                                                    cue.exitKind === 5 ? signY*travel*outEase : 0
                        text: modelData.text
                        textFormat: Text.PlainText
                        font: metrics.font
                        color: Typography.textColor(cue.options,cue.cueKey,word.modelData.index,modelData.index,
                                                    cue.composition.total,word.modelData.hero)
                        style: cue.styleMode()
                        styleColor: Typography.validHex(cue.options.shadowColor,"#181818")
                        x: modelData.x + introX + exitX
                        y: (wordGlyphs.height-height)/2 + introY + exitY
                           + (cue.idleKind === 3 ? Math.sin(cue.motionClock+modelData.index*.50)*cue.idleDistance : 0)
                        rotation: (cue.introKind === 6 ? signX*120*(1-inEase) : 0)
                                  + (cue.exitKind === 6 ? signX*120*outEase : 0)
                        scale: Math.max(0.01,
                               (cue.introKind === 4 ? .35+.65*inEase :
                                cue.introKind === 7 ? .70+.30*inEase : 1)
                              * (cue.exitKind === 3 ? 1-.85*outEase : cue.exitKind === 4 ? 1+.8*outEase : 1))
                        opacity: cue.alpha * (cue.introKind === 0 ? (rawIn>0?1:0) : Math.min(1,Math.max(0,inEase)))
                                 * (cue.exitKind === 7 ? (rawOut>0?0:1) : 1-Math.min(1,Math.max(0,outEase)))
                    }
                }
            }
        }
    }

    // Long or complex-script cues preserve shaping and readability in a plain Text.
    Text {
        visible: cue.composition.fallback
        x: cue.composition.rect ? cue.composition.rect.x : 0
        y: cue.composition.rect ? cue.composition.rect.y : 0
        width: cue.composition.rect ? cue.composition.rect.width : cue.width
        height: cue.composition.rect ? cue.composition.rect.height : cue.height
        text: cue.cueText
        textFormat: Text.PlainText
        font: metrics.font
        color: Typography.textColor(cue.options,cue.cueKey,0,0,1,false)
        style: cue.styleMode()
        styleColor: Typography.validHex(cue.options.shadowColor,"#181818")
        wrapMode: Text.Wrap
        minimumPixelSize: 12
        fontSizeMode: Text.Fit
        horizontalAlignment: {
            var rect = cue.composition.rect
            var align = rect && rect.wrapAlign !== undefined ? rect.wrapAlign : cue.options.lineAlign
            return align === 1 ? Text.AlignLeft : align === 2 ? Text.AlignRight : Text.AlignHCenter
        }
        verticalAlignment: cue.composition.rect && cue.composition.rect.anchorY < .3 ? Text.AlignTop :
                           cue.composition.rect && cue.composition.rect.anchorY > .7 ? Text.AlignBottom : Text.AlignVCenter
        opacity: cue.alpha * (cue.kineticEnabled ? Typography.easeOut(cue.introProgress)*(1-cue.exitProgress) : 1)
    }
}
