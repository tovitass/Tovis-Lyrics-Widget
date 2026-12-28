import QtQuick

// No background, panel, controls, icons, frames or decorative elements.
// The entire desktop representation consists of one fading lyric.
Item {
    id: stage

    property string currentText: ""
    property color foreground: "white"
    property int lyricSize: 44
    property string fontFamily: "sans-serif"
    property bool centered: true
    property bool bold: true
    property bool shadow: true
    property bool animations: true

    property string displayedText: ""
    property real textOpacity: 0
    property bool initialized: false

    function showCue() {
        fadeSwap.stop()
        fadeIn.stop()

        if (!animations) {
            displayedText = currentText
            textOpacity = currentText.length > 0 ? 1 : 0
            return
        }

        // Rapid seeks and very short cues interrupt the in-flight fade cleanly.
        // Never queue an outdated line or overlap two lines on screen.
        if (displayedText === currentText) {
            if (currentText.length > 0)
                fadeIn.restart()
            else
                textOpacity = 0
        } else if (displayedText.length === 0 || textOpacity < 0.02) {
            displayedText = currentText
            textOpacity = 0
            if (currentText.length > 0)
                fadeIn.restart()
        } else {
            fadeSwap.restart()
        }
    }

    onCurrentTextChanged: {
        if (initialized) showCue()
    }

    onAnimationsChanged: {
        if (initialized) showCue()
    }

    Component.onCompleted: {
        initialized = true
        showCue()
    }

    // Fade the old cue away first, swap at zero opacity, then reveal the new one.
    // The title-sized text stays in exactly the same position throughout.
    SequentialAnimation {
        id: fadeSwap
        NumberAnimation {
            target: stage
            property: "textOpacity"
            to: 0
            duration: 170
            easing.type: Easing.InQuad
        }
        ScriptAction {
            script: stage.displayedText = stage.currentText
        }
        NumberAnimation {
            target: stage
            property: "textOpacity"
            to: stage.currentText.length > 0 ? 1 : 0
            duration: 260
            easing.type: Easing.OutQuad
        }
    }

    NumberAnimation {
        id: fadeIn
        target: stage
        property: "textOpacity"
        to: 1
        duration: 260
        easing.type: Easing.OutQuad
    }

    Item {
        anchors.fill: parent
        anchors.margins: 5
        opacity: stage.textOpacity
        visible: opacity > 0 && stage.displayedText.length > 0

        // A tiny text-only shadow can be disabled for a completely flat look.
        Text {
            anchors.fill: lyric
            visible: stage.shadow
            text: stage.displayedText
            color: "#99000000"
            font: lyric.font
            fontSizeMode: lyric.fontSizeMode
            minimumPixelSize: lyric.minimumPixelSize
            wrapMode: lyric.wrapMode
            horizontalAlignment: lyric.horizontalAlignment
            verticalAlignment: lyric.verticalAlignment
            textFormat: Text.PlainText
            transform: Translate { x: 1.5; y: 2 }
        }

        Text {
            id: lyric
            anchors.fill: parent
            text: stage.displayedText
            color: stage.foreground
            font.family: stage.fontFamily
            font.pixelSize: stage.lyricSize
            font.weight: stage.bold ? Font.Bold : Font.Normal
            fontSizeMode: Text.Fit
            minimumPixelSize: 12
            wrapMode: Text.Wrap
            horizontalAlignment: stage.centered ? Text.AlignHCenter : Text.AlignLeft
            verticalAlignment: Text.AlignVCenter
            textFormat: Text.PlainText
        }
    }
}
