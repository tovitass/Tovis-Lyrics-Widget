import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami
import "Loadouts.js" as Loadouts

LFSettingsPage {
    id: config
    // Plasma initializes and commits cfg_* on the current settings page.
    // These are mirrors of the style pages, so loading a slot is staged
    // until Apply or OK, just like adjusting individual appearance controls.
    property bool cfg_kineticEnabled: true
    property string cfg_fontFamily: "sans-serif"
    property int cfg_fontSize: 44
    property bool cfg_bold: true
    property bool cfg_italic: false
    property int cfg_letterSpacing: 0
    property int cfg_sizeVariation: 80
    property int cfg_verticalVariation: 65
    property int cfg_wordTilt: 55
    property int cfg_wordSpacing: 52
    property int cfg_lineGap: 10
    property int cfg_phraseMode: 0
    property int cfg_rowTilt: 0
    property int cfg_stairStep: 0
    property int cfg_sidewaysChance: 0
    property int cfg_sidewaysMaxLetters: 3
    property int cfg_colorMode: 1
    property string cfg_textColor: "#FFFFFF"
    property string cfg_accentColor: "#A78BFA"
    property string cfg_palette: "#A78BFA, #F7A8DB, #FACD86, #9CD9FF, #99D6B2"
    property int cfg_textOpacity: 100
    property int cfg_textEffect: 0
    property string cfg_shadowColor: "#181818"
    property int cfg_introUnit: 0
    property int cfg_introMode: 2
    property int cfg_introDuration: 750
    property int cfg_introLinePercent: 0
    property int cfg_introStagger: 82
    property int cfg_introEase: 1
    property bool cfg_reverseIntro: false
    property int cfg_animationDistance: 16
    property bool cfg_fitTiming: true
    property int cfg_idleMode: 2
    property int cfg_motionIntensity: 80
    property int cfg_idleIntensityBpmResponse: 0
    property int cfg_idleDistance: 7
    property int cfg_idlePeriod: 2300
    property int cfg_exitUnit: 0
    property int cfg_exitMode: 0
    property int cfg_exitDuration: 320
    property int cfg_exitBpmResponse: 0
    property int cfg_exitStagger: 38
    property bool cfg_reverseExit: true
    property bool cfg_overlapTransitions: true
    property int cfg_positionMode: 9
    property int cfg_lineAlign: 0
    property int cfg_customX: 50
    property int cfg_customY: 50
    property int cfg_travel: 100
    property int cfg_edgePadding: 20
    property int cfg_lineWidth: 78
    property bool cfg_catEnabled: false
    property int cfg_catStyle: 0
    property int cfg_catSize: 88
    property int cfg_catX: 100
    property int cfg_catY: 100
    property int cfg_catBpm: 120
    property int cfg_catOffset: 0
    property int cfg_catOpacity: 100
    property bool cfg_catHideOnPause: false
    property bool cfg_catWrapText: false
    property int cfg_catWrapPadding: 4
    property bool cfg_catAutoBeat: false
    property bool cfg_richTiming: true
    property string cfg_loadoutOverrides: "{}"

    readonly property var stored: Loadouts.decode(cfg_loadoutOverrides)
    readonly property var currentStyle: Loadouts.capture(config)
    property string notice: ""

    function loadSlot(index) {
        var slot=Loadouts.slotFor(index, stored)
        Loadouts.load(config,slot.values)
        notice=qsTr("%1 is ready. Click Apply to activate it.").arg(slot.name)
    }
    function saveSlot(index,name) {
        cfg_loadoutOverrides=Loadouts.save(cfg_loadoutOverrides,index,name,currentStyle)
        notice=qsTr("Loadout saved! Click Apply to keep it. :]")
    }
    function restoreSlot(index) {
        cfg_loadoutOverrides=Loadouts.restore(cfg_loadoutOverrides,index)
        notice=qsTr("Factory loadout restored. Click Apply to keep it.")
    }

    LFSection {
        title: qsTr("Choose your vibe")
        subtitle: qsTr("Load a style, then Apply. To make your own, adjust the other style pages, apply those changes, then overwrite any slot. Lyrics providers, preview mode and sync offset stay as they are.")
        QQC2.Label {
            Layout.fillWidth: true
            visible: config.notice.length>0
            text: config.notice
            wrapMode: Text.WordWrap
            color: Kirigami.Theme.highlightColor
        }
    }
    Repeater {
        model: 5
        delegate: LFSection {
            id: card
            required property int index
            readonly property var slot: Loadouts.slotFor(index,config.stored)
            readonly property var colors: Loadouts.swatches(slot.values)
            readonly property bool current: Loadouts.same(config.currentStyle,slot.values)
            title: slot.name + (current ? qsTr(" · Selected") : "")
            subtitle: slot.description
            RowLayout {
                Layout.fillWidth: true
                spacing: 10
                Row {
                    spacing: 5
                    Repeater {
                        model: card.colors
                        Rectangle {
                            required property string modelData
                            width: 19; height: 19; radius: 5
                            color: modelData
                            border.width: 1
                            border.color: Qt.rgba(Kirigami.Theme.textColor.r,Kirigami.Theme.textColor.g,Kirigami.Theme.textColor.b,.28)
                        }
                    }
                }
                QQC2.Label {
                    Layout.fillWidth: true
                    wrapMode: Text.WordWrap
                    text: qsTr("%1 px · %2").arg(card.slot.values.fontSize).arg(card.slot.values.catEnabled ? qsTr("Cat on") : qsTr("Cat off"))
                    opacity: .8
                }
            }
            GridLayout {
                Layout.fillWidth: true
                columns: card.width<390 ? 2 : 3
                columnSpacing: 8; rowSpacing: 5
                QQC2.Button {
                    Layout.fillWidth: true
                    text: qsTr("Load")
                    icon.name: "document-open"
                    onClicked: config.loadSlot(card.index)
                }
                QQC2.Button {
                    Layout.fillWidth: true
                    text: qsTr("Overwrite")
                    icon.name: "document-save"
                    onClicked: {
                        editDialog.slotIndex=card.index
                        nameField.text=card.slot.name
                        editDialog.open()
                    }
                }
                QQC2.Button {
                    Layout.fillWidth: true
                    visible: card.slot.custom
                    text: qsTr("Restore original")
                    icon.name: "edit-undo"
                    onClicked: config.restoreSlot(card.index)
                }
            }
        }
    }

    QQC2.Dialog {
        id: editDialog
        property int slotIndex: 0
        parent: QQC2.Overlay.overlay
        anchors.centerIn: parent
        width: Math.min(380, parent ? parent.width-24 : 380)
        modal: true
        title: qsTr("Overwrite loadout")
        standardButtons: QQC2.Dialog.Save | QQC2.Dialog.Cancel
        onAccepted: config.saveSlot(slotIndex,nameField.text)
        ColumnLayout {
            anchors.fill: parent
            QQC2.Label {
                Layout.fillWidth: true
                text: qsTr("Save the current style in this slot. You can rename it, too!")
                wrapMode: Text.WordWrap
            }
            QQC2.TextField {
                id: nameField
                Layout.fillWidth: true
                maximumLength: 40
                placeholderText: qsTr("Loadout name")
                selectByMouse: true
            }
        }
    }
}
