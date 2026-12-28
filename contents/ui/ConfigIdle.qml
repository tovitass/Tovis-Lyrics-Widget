import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

LFSettingsPage {
    id: config
    property alias cfg_idleMode: idleMode.currentIndex
    property alias cfg_motionIntensity: motionIntensity.value
    property alias cfg_idleIntensityBpmResponse: idleIntensityBpmResponse.value
    property alias cfg_idleDistance: idleDistance.value
    property alias cfg_idlePeriod: idlePeriod.value
    property alias cfg_exitMode: exitMode.currentIndex
    property alias cfg_exitUnit: exitUnit.currentIndex
    property alias cfg_exitDuration: exitDuration.value
    property alias cfg_exitBpmResponse: exitBpmResponse.value
    property alias cfg_exitStagger: exitStagger.value
    property alias cfg_reverseExit: reverseExit.checked
    property alias cfg_overlapTransitions: overlapTransitions.checked

    LFSection {
        title: qsTr("Idle motion")
        subtitle: qsTr("BPM-responsive intensity uses local Spotify analysis. Set the fallback tempo in Cat companion.")

        LFChoice {
            id: idleMode
            label: qsTr("Animation")
            hint: qsTr("Give the lyrics a little dance, or let them chill. :]")
            model: [qsTr("Still"), qsTr("Float"), qsTr("Wiggle"), qsTr("Letter wave"), qsTr("Pulse"), qsTr("Sway / rock"), qsTr("Jitter"), qsTr("Orbit")]
        }
        LFChoice {
            id: idleIntensityMode
            objectName: "idleIntensityMode"
            label: qsTr("Intensity mode")
            hint: qsTr("Keep intensity steady or adapt it to the song tempo.")
            model: [qsTr("Fixed intensity"), qsTr("BPM-responsive")]
            visible: idleMode.currentIndex !== 0
            currentIndex: idleIntensityBpmResponse.value !== 0 ? 1 : 0
            onActivated: function(index) { if (index === 0) idleIntensityBpmResponse.value = 0; else if (idleIntensityBpmResponse.value === 0) idleIntensityBpmResponse.value = 100 }
        }
        LFSpin {
            id: motionIntensity
            label: qsTr("Motion intensity (%)")
            hint: qsTr("Base amount of motion; at 120 BPM in responsive mode.")
            minimum: 0; maximum: 100; step: 5
            visible: idleMode.currentIndex !== 0
        }
        LFSpin {
            id: idleIntensityBpmResponse
            label: qsTr("Intensity BPM response (%)")
            hint: qsTr("Positive increases intensity at faster tempos; negative reduces it. 0 is fixed.")
            minimum: -200; maximum: 200; step: 25
            visible: idleMode.currentIndex !== 0 && value !== 0
        }
        LFSpin {
            id: idleDistance
            label: qsTr("Movement distance (px)")
            hint: qsTr("Maximum displacement of moving text.")
            minimum: 0; maximum: 30; step: 1
            visible: idleMode.currentIndex !== 0
        }
        LFSpin {
            id: idlePeriod
            label: qsTr("Loop period (ms)")
            hint: qsTr("Fixed time for one complete motion cycle.")
            minimum: 300; maximum: 7000; step: 100
            visible: idleMode.currentIndex !== 0
        }
    }
    LFSection {
        title: qsTr("Exit animation")

        LFChoice {
            id: exitMode
            label: qsTr("Animation")
            hint: qsTr("How the previous line disappears.")
            model: [qsTr("Fade"), qsTr("Rise & fade"), qsTr("Sink & fade"), qsTr("Shrink"), qsTr("Expand"), qsTr("Scatter"), qsTr("Spin"), qsTr("Typewriter erase"), qsTr("Instant")]
        }
        LFChoice {
            id: exitUnit
            label: qsTr("Exit unit")
            hint: qsTr("Animate each letter, each word, or the whole line.")
            model: [qsTr("Letter"), qsTr("Word"), qsTr("Entire line")]
            visible: exitMode.currentIndex !== 8
        }
        LFChoice {
            id: exitTimingMode
            objectName: "exitTimingMode"
            label: qsTr("Timing mode")
            hint: qsTr("Keep exit duration fixed or adapt it to tempo.")
            model: [qsTr("Fixed duration"), qsTr("BPM-responsive")]
            visible: exitMode.currentIndex !== 8
            currentIndex: exitBpmResponse.value !== 0 ? 1 : 0
            onActivated: function(index) { if (index === 0) exitBpmResponse.value = 0; else if (exitBpmResponse.value === 0) exitBpmResponse.value = -100 }
        }
        LFSpin {
            id: exitDuration
            label: qsTr("Duration (ms)")
            hint: qsTr("Exit length; at 120 BPM when responsive.")
            minimum: 50; maximum: 2200; step: 50
            visible: exitMode.currentIndex !== 8
        }
        LFSpin {
            id: exitBpmResponse
            label: qsTr("Duration BPM response (%)")
            hint: qsTr("Negative speeds up faster songs; positive slows them down. 0 is fixed.")
            minimum: -200; maximum: 200; step: 25
            visible: exitMode.currentIndex !== 8 && value !== 0
        }
        LFSpin {
            id: exitStagger
            label: qsTr("Exit stagger (%)")
            hint: qsTr("Spread the disappearance across letters or words.")
            minimum: 0; maximum: 94; step: 2
            visible: exitMode.currentIndex !== 8 && exitUnit.currentIndex !== 2
        }
        LFToggle {
            id: reverseExit
            label: qsTr("Reverse exit")
            hint: qsTr("Make the last letter or word disappear first.")
            visible: exitMode.currentIndex !== 8 && exitUnit.currentIndex !== 2
        }
        LFToggle {
            id: overlapTransitions
            label: qsTr("Overlap transitions")
            hint: qsTr("Let the old line exit while the new one appears.")
            visible: exitMode.currentIndex !== 8
        }
    }
}
