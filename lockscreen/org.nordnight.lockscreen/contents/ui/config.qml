import QtQuick
import QtQuick.Controls as QQC2
import QtQuick.Layouts
import org.kde.kirigami as Kirigami

// Nord Night lock screen settings (System Settings > Screen Locking > Configure Appearance)
Kirigami.FormLayout {
    id: page
    twinFormLayouts: typeof parentLayout !== "undefined" && parentLayout ? parentLayout : []

    property int cfg_acilis: 0
    property int cfg_mevsim: 0
    property int cfg_denemeSaat: 0
    property int cfg_denemeOlay: 0
    property alias cfg_enlem: enlemAlan.text
    property alias cfg_boylam: boylamAlan.text

    component Kutu: QQC2.ComboBox {
        property string ad
        property var liste: []
        model: liste; implicitContentWidthPolicy: QQC2.ComboBox.WidestText
        onModelChanged: currentIndex = page["cfg_" + ad]
        onActivated: page["cfg_" + ad] = currentIndex
        Component.onCompleted: currentIndex = page["cfg_" + ad]
    }
    component Not: QQC2.Label { Layout.maximumWidth: Kirigami.Units.gridUnit * 24; wrapMode: Text.WordWrap; opacity: 0.7 }

    Kutu { ad: "acilis"; Kirigami.FormData.label: "Opening:"
        liste: ["Full: fly from the wallpaper into the cabin", "Short: the fire catches in the dark room", "None: the room is ready"] }
    Kutu { ad: "mevsim"; Kirigami.FormData.label: "Season:"; liste: ["Automatic (by date)", "Winter", "Spring", "Summer", "Autumn"] }
    Kutu { ad: "denemeSaat"; Kirigami.FormData.label: "Fix the time:"; liste: ["Off (real time)", "Noon", "Sunset", "Night", "After midnight"] }
    RowLayout {
        Kirigami.FormData.label: "Latitude, longitude:"
        QQC2.TextField { id: enlemAlan; placeholderText: "59.9"; Layout.preferredWidth: Kirigami.Units.gridUnit * 6 }
        QQC2.TextField { id: boylamAlan; placeholderText: "10.7"; Layout.preferredWidth: Kirigami.Units.gridUnit * 6 }
    }
    Not { text: "Sunrise and sunset are worked out from this. The installer copies it from the Nord Night wallpaper if you typed it there. Left empty, it is a rough guess from your time zone." }
    Kutu { ad: "denemeOlay"; Kirigami.FormData.label: "Try an event:"
        liste: ["None", "The cat pushes the cup", "The squirrel at the window", "The bear looks in", "The train passes", "The storm opens the door", "Guitar", "Soup", "Reading", "The cat on his lap", "Dozing", "A log on the fire", "Television", "Tea"] }
    Not { text: "The event you pick starts right after the opening, every time you lock. Set it back to None when you're done." }
}
