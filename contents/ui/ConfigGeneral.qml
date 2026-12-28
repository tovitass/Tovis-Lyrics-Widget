import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts

LFSettingsPage {
    id: config
    property alias cfg_lyricsFolder: lyricsFolder.text
    property alias cfg_unisonEnabled: unisonEnabled.checked
    property alias cfg_onlineEnabled: onlineEnabled.checked
    property alias cfg_onlineContact: onlineContact.text
    property alias cfg_syncOffset: syncOffset.value
    property alias cfg_previewMode: previewMode.checked
    property alias cfg_showStatus: showStatus.checked

    LFSection {
        title: qsTr("Lyrics sources")
        subtitle: qsTr("Local files take priority. Online providers receive song metadata; only use lyrics you have permission to display.")

        LFText {
            id: lyricsFolder
            label: qsTr("Local lyrics folder")
            hint: qsTr("Folder containing synchronized .lrc files. Leave empty for the default location.")
            placeholderText: "~/.local/share/lyricflow/lyrics"
        }
        LFToggle {
            id: unisonEnabled
            label: qsTr("Unison")
            hint: qsTr("Unison can provide rich-sync: instead of just a line timestamp, it knows when each syllable is sung! Letters can appear in rhythm with the vocals. Enable its intro speed override in Intro animation. No API key needed.")
        }
        LFToggle {
            id: onlineEnabled
            label: qsTr("LRCLIB fallback")
            hint: qsTr("Search for synchronized lyrics if Unison has no usable match.")
        }
        LFText {
            id: onlineContact
            label: qsTr("Public client URL")
            hint: qsTr("Required by LRCLIB. Use a public project/contact URL, never credentials.")
            placeholderText: "https://your-project.example"
            visible: onlineEnabled.checked
        }
    }
    LFSection {
        title: qsTr("Playback")

        LFSpin {
            id: syncOffset
            label: qsTr("Sync offset (ms)")
            hint: qsTr("Positive values show lyrics earlier; negative values delay them.")
            minimum: -5000; maximum: 5000; step: 50
        }
        LFToggle {
            id: previewMode
            label: qsTr("Preview sample")
            hint: qsTr("See your style without playing a song! :] New widgets start here. Turn off to follow Spotify.")
        }
        LFToggle {
            id: showStatus
            label: qsTr("Show playback status")
            hint: qsTr("Display plain-text connection or missing-lyrics status instead of staying blank.")
        }
    }
}
