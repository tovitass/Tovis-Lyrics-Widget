import QtQuick
import org.kde.plasma.configuration

ConfigModel {
    ConfigCategory {
        name: qsTr("Playback")
        icon: "audio-x-generic"
        source: "ConfigGeneral.qml"
    }
    ConfigCategory {
        name: qsTr("Loadouts")
        icon: "document-open-recent"
        source: "ConfigLoadouts.qml"
    }
    ConfigCategory {
        name: qsTr("Typography")
        icon: "preferences-desktop-font"
        source: "ConfigAppearance.qml"
    }
    ConfigCategory {
        name: qsTr("Colour")
        icon: "preferences-desktop-color"
        source: "ConfigColours.qml"
    }
    ConfigCategory {
        name: qsTr("Layout & position")
        icon: "preferences-desktop-display"
        source: "ConfigPosition.qml"
    }
    ConfigCategory {
        name: qsTr("Intro animation")
        icon: "media-playback-start"
        source: "ConfigIntro.qml"
    }
    ConfigCategory {
        name: qsTr("Idle & outro")
        icon: "media-playback-stop"
        source: "ConfigIdle.qml"
    }
    ConfigCategory {
        name: qsTr("Cat companion")
        icon: "face-smile"
        source: "ConfigCat.qml"
    }
}
