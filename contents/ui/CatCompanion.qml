import QtQuick
import "CatBeat.js" as Beat

Item {
    id: kitty
    property int styleIndex: 0
    property real playheadMs: 0
    property bool playing: false
    property real bpm: 120
    property real beatOffset: 0

    readonly property int pose: Beat.frameFor(playheadMs,bpm,beatOffset,playing)

    // Preload all four poses so the head changes without loading flicker.
    Repeater {
        model: 4
        delegate: Image {
            required property int index
            anchors.fill: parent
            visible: index === kitty.pose
            source: Qt.resolvedUrl("../images/cat/" +
                                   (kitty.styleIndex === 1 ? "hd-" : "pixel-") +
                                   index + ".png")
            fillMode: Image.PreserveAspectFit
            smooth: kitty.styleIndex === 1
            mipmap: kitty.styleIndex === 1
            asynchronous: false
            cache: true
        }
    }
}
