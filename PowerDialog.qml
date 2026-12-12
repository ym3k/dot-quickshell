import QtQuick
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import Quickshell.Hyprland

// 電源ダイアログ（powerdialog-hyprlua.py の代わり）
//   qs ipc call power open   … 開く（hyprland のキーから呼ぶ）
// 操作: ←→ / Tab で選択、Enter で実行、Esc か外側クリックでキャンセル
//       P: Power Off / R: Reboot / E: Exit（キー 1 つで直接実行）
PanelWindow {
    id: root

    // [ラベル, アイコン, 実行する処理]
    readonly property var actions: [
        { label: "Power Off", icon: "\uf011", run: () => Quickshell.execDetached(["systemctl", "poweroff"]) },
        { label: "Reboot",    icon: "\uf01e", run: () => Quickshell.execDetached(["systemctl", "reboot"]) },
        { label: "Exit",      icon: "\uf08b", run: () => Hyprland.dispatch("hl.dsp.exit()") },   // Lua 設定の Hyprland を終了
        { label: "Cancel",    icon: "\uf00d", run: () => {} }
    ]
    readonly property int cancelIndex: 3
    property int selected: cancelIndex          // 既定は Cancel（誤操作防止）

    function open() {
        screen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
        selected = cancelIndex;
        visible = true;
        keys.forceActiveFocus();
    }

    function close() {
        visible = false;
    }

    function run(i) {
        close();
        actions[i].run();
    }

    IpcHandler {
        target: "power"
        function open(): void { root.open(); }
        function close(): void { root.close(); }
    }

    visible: false
    anchors { top: true; bottom: true; left: true; right: true }
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: visible ? WlrKeyboardFocus.Exclusive : WlrKeyboardFocus.None
    WlrLayershell.namespace: "quickshell-power"

    // 背景（外側クリックでキャンセル）
    Rectangle {
        anchors.fill: parent
        color: "#80000000"
        MouseArea {
            anchors.fill: parent
            onClicked: root.close()
        }
    }

    // キー操作
    Item {
        id: keys
        focus: true
        Keys.onPressed: e => {
            const n = root.actions.length;
            if (e.key === Qt.Key_Escape) root.close();
            else if (e.key === Qt.Key_Left || e.key === Qt.Key_Backtab) root.selected = (root.selected + n - 1) % n;
            else if (e.key === Qt.Key_Right || e.key === Qt.Key_Tab) root.selected = (root.selected + 1) % n;
            else if (e.key === Qt.Key_Return || e.key === Qt.Key_Enter || e.key === Qt.Key_Space) root.run(root.selected);
            else if (e.key === Qt.Key_P) root.run(0);
            else if (e.key === Qt.Key_R) root.run(1);
            else if (e.key === Qt.Key_E) root.run(2);
            else return;
            e.accepted = true;
        }
    }

    Rectangle {
        anchors.centerIn: parent
        width: content.implicitWidth + 48
        height: content.implicitHeight + 40
        radius: Theme.radius + 4
        color: Theme.popupBg
        border.width: 1
        border.color: Theme.barBorder

        MouseArea { anchors.fill: parent }   // 枠内のクリックで閉じないように

        ColumnLayout {
            id: content
            anchors.centerIn: parent
            spacing: 18

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "Choose an action"
                color: Theme.fg
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize + 3
                font.bold: true
            }

            RowLayout {
                spacing: 10

                Repeater {
                    model: root.actions

                    delegate: Rectangle {
                        id: btn
                        required property var modelData
                        required property int index
                        readonly property bool active: root.selected === index

                        implicitWidth: 104
                        implicitHeight: 84
                        radius: Theme.radius + 2
                        color: active ? Theme.accent : (mouse.containsMouse ? Theme.surfaceHover : Theme.surface)
                        Behavior on color { ColorAnimation { duration: Theme.animMs } }

                        ColumnLayout {
                            anchors.centerIn: parent
                            spacing: 8

                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: btn.modelData.icon
                                color: btn.active ? Theme.onAccent : Theme.fg
                                font.family: Theme.iconFontFamily
                                font.pixelSize: 24
                            }
                            Text {
                                Layout.alignment: Qt.AlignHCenter
                                text: btn.modelData.label
                                color: btn.active ? Theme.onAccent : Theme.fg
                                font.family: Theme.fontFamily
                                font.pixelSize: Theme.fontSize
                            }
                        }

                        MouseArea {
                            id: mouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onEntered: root.selected = btn.index
                            onClicked: root.run(btn.index)
                        }
                    }
                }
            }

            Text {
                Layout.alignment: Qt.AlignHCenter
                text: "←→ select   Enter run   P / R / E   Esc cancel"
                color: Theme.subtle
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSize - 2
            }
        }
    }
}
