import QtQuick
import org.kde.kirigami as Kirigami
import org.kde.plasma.core as PlasmaCore
import org.kde.plasma.plasmoid
import "Dil.js" as Dil

// Sabitlenmiş ve açık uygulamalar. Açık olanın altında neon pembe nokta(lar),
// odaktaki pencerenin altında camgöbeği-pembe ışıklı çizgi.
Island {
    id: apps

    readonly property bool ing: Dil.ingMi(Plasmoid.configuration ? Plasmoid.configuration.dil : 0)
    function dl(tr, en) { return ing ? en : tr; }

    property var model: null

    signal activate(int index)
    signal newInstance(int index)
    signal contextMenu(int index, Item item)

    readonly property real h: height
    readonly property real cell: Math.round(h * 0.8)
    contentWidth: Math.max(cell, row.width)

    SynthColors { id: pal }

    Row {
        id: row
        anchors.verticalCenter: parent.verticalCenter
        spacing: 0

        Repeater {
            model: apps.model

            PlasmaCore.ToolTipArea {
                id: cellItem
                required property int index
                required property var model

                readonly property bool running: !model.IsLauncher
                readonly property bool active: model.IsActive === true
                readonly property bool attention: model.IsDemandingAttention === true
                readonly property int windows: model.IsGroupParent ? Math.max(2, model.ChildCount || 2) : (running ? 1 : 0)

                width: apps.cell
                height: apps.h
                mainText: model.AppName || model.display || ""
                subText: running ? (windows > 1 ? apps.dl(windows + " pencere açık", windows + " windows open") : apps.dl("Açık", "Open")) : apps.dl("Sabitlenmiş · tıkla ve aç", "Pinned · click to open")

                Rectangle {   // fare üstündeyken arkada yumuşak pembe ışık
                    anchors.centerIn: icon
                    width: icon.width * 1.45
                    height: width
                    radius: width / 2
                    color: pal.pink
                    opacity: mouse.containsMouse ? 0.22 : 0
                    Behavior on opacity { NumberAnimation { duration: 140 } }
                }

                Kirigami.Icon {
                    id: icon
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.round(apps.h * 0.11) - (mouse.containsMouse ? Math.round(apps.h * 0.05) : 0)
                    width: Math.round(apps.h * 0.62)
                    height: width
                    source: cellItem.model.decoration
                    opacity: cellItem.model.IsStartup ? 0.55 : 1
                    scale: mouse.pressed ? 0.88 : (mouse.containsMouse ? 1.14 : 1)
                    Behavior on scale { NumberAnimation { duration: 120; easing.type: Easing.OutBack } }
                    Behavior on y { NumberAnimation { duration: 120 } }
                }

                // çalışma göstergesi
                Item {
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: Math.round(apps.h * 0.78)
                    width: parent.width
                    height: Math.max(2, Math.round(apps.h * 0.06))

                    Rectangle {   // odaktaki pencere: ışıklı çizgi
                        visible: cellItem.active
                        anchors.centerIn: parent
                        width: Math.round(apps.h * 0.36)
                        height: parent.height
                        radius: height / 2
                        gradient: Gradient {
                            orientation: Gradient.Horizontal
                            GradientStop { position: 0.0; color: pal.cyan }
                            GradientStop { position: 1.0; color: pal.hotPink }
                        }
                        Rectangle {
                            anchors.centerIn: parent
                            width: parent.width + 4; height: parent.height + 4
                            radius: height / 2
                            color: pal.cyan
                            opacity: 0.25
                            z: -1
                        }
                    }
                    Row {   // açık ama odakta değil: pencere sayısı kadar nokta (en çok 3)
                        visible: cellItem.running && !cellItem.active
                        anchors.centerIn: parent
                        spacing: Math.round(apps.h * 0.05)
                        Repeater {
                            model: Math.min(3, cellItem.windows)
                            Rectangle {
                                width: Math.max(3, Math.round(apps.h * 0.09))
                                height: Math.max(2, Math.round(apps.h * 0.06))
                                radius: height / 2
                                color: cellItem.attention ? pal.amber : pal.hotPink
                            }
                        }
                    }
                    SequentialAnimation on opacity {   // dikkat isteyen pencere: turuncu yanıp söner
                        running: cellItem.attention
                        loops: Animation.Infinite
                        alwaysRunToEnd: true
                        NumberAnimation { to: 0.25; duration: 500 }
                        NumberAnimation { to: 1; duration: 500 }
                    }
                }

                MouseArea {
                    id: mouse
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                    onClicked: mouse => {
                        if (mouse.button === Qt.LeftButton)
                            apps.activate(cellItem.index);
                        else if (mouse.button === Qt.MiddleButton)
                            apps.newInstance(cellItem.index);
                        else
                            apps.contextMenu(cellItem.index, cellItem);
                    }
                }
            }
        }
    }
}
