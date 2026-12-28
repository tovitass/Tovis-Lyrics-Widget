import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

LFSettingsPage {
    id: config
    property alias cfg_introMode: introMode.currentIndex
    property alias cfg_introUnit: introUnit.currentIndex
    property alias cfg_richTiming: richTiming.checked
    property alias cfg_introDuration: introDuration.value
    property alias cfg_introLinePercent: introLinePercent.value
    property alias cfg_introStagger: introStagger.value
    property alias cfg_introEase: introEase.currentIndex
    property alias cfg_reverseIntro: reverseIntro.checked
    property alias cfg_animationDistance: animationDistance.value
    property alias cfg_fitTiming: fitTiming.checked

    LFSection {
        title: qsTr("Entrance")

        LFChoice {
            id: introMode
            label: qsTr("Animation")
            hint: qsTr("How each lyric enters the desktop.")
            model: [qsTr("Typewriter"), qsTr("Fade"), qsTr("Rise & fade"), qsTr("Drop & fade"), qsTr("Pop"), qsTr("Slide"), qsTr("Spin"), qsTr("Scatter"), qsTr("Instant")]
        }
        LFChoice {
            id: introUnit
            label: qsTr("Reveal unit")
            hint: qsTr("Animate each letter, each word, or the whole line.")
            model: [qsTr("Letter"), qsTr("Word"), qsTr("Entire line")]
            visible: introMode.currentIndex !== 8
        }
        LFToggle {
            id: richTiming
            visible: introMode.currentIndex !== 8 && introUnit.currentIndex !== 2
            label: qsTr("Let Unison override intro speed")
            hint: qsTr("Rich-sync records reveal letters or words as they are sung, overriding duration and stagger. Off means your own timing. :P")
        }
    }
    LFSection {
        title: qsTr("Duration")
        subtitle: richTiming.checked && introUnit.currentIndex !== 2 ? qsTr("These timings are the fallback when no rich-sync syllable timestamps are available.") : ""
        visible: introMode.currentIndex !== 8

        LFChoice {
            id: introTimingMode
            objectName: "introTimingMode"
            label: qsTr("Timing mode")
            hint: qsTr("Use a fixed duration or a proportion of the lyric interval.")
            model: [qsTr("Fixed duration"), qsTr("% of lyric line")]
            currentIndex: introLinePercent.value > 0 ? 1 : 0
            onActivated: function(index) { if (index === 0) introLinePercent.value = 0; else if (introLinePercent.value === 0) introLinePercent.value = 50 }
        }
        LFSpin {
            id: introDuration
            label: qsTr("Duration (ms)")
            hint: qsTr("How long the entrance animation lasts.")
            minimum: 50; maximum: 3000; step: 50
            visible: introLinePercent.value === 0
        }
        LFSpin {
            id: introLinePercent
            label: qsTr("Line duration (%)")
            hint: qsTr("50 means half the line’s duration. 0 returns to fixed duration.")
            minimum: 0; maximum: 100; step: 1
            visible: value > 0
        }
    }
    LFSection {
        title: qsTr("Transition detail")

        LFSpin {
            id: introStagger
            visible: introMode.currentIndex !== 8 && introUnit.currentIndex !== 2
            label: qsTr("Stagger (%)")
            hint: qsTr("Spread the reveal over time instead of animating everything at once.")
            minimum: 0; maximum: 94; step: 2
        }
        LFChoice {
            id: introEase
            visible: introMode.currentIndex !== 8
            label: qsTr("Easing")
            hint: qsTr("Change the acceleration of the entrance.")
            model: [qsTr("Linear"), qsTr("Ease-out"), qsTr("Ease in/out"), qsTr("Elastic")]
        }
        LFToggle {
            id: reverseIntro
            visible: introMode.currentIndex !== 8 && introUnit.currentIndex !== 2
            label: qsTr("Reverse reveal")
            hint: qsTr("Reveal the last letter or word first.")
        }
        LFSpin {
            id: animationDistance
            label: qsTr("Transition travel (px)")
            hint: qsTr("Travel distance for movement-based entrances and exits.")
            minimum: 0; maximum: 70; step: 2
        }
        LFToggle {
            id: fitTiming
            label: qsTr("Fit short lyrics")
            hint: qsTr("Shortens fixed intros and outros when the lyric interval is short.")
        }
    }
}
