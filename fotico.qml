// SPDX-License-Identifier: GPL-3.0-or-later
// The card. The fotico command opens it with everything it needs in one JSON; it closes itself and then
// the process ends, so nothing stays in memory.
//@ pragma Env QSG_RENDER_LOOP=basic
import QtQuick
import QtQuick.Shapes
import Quickshell
import Quickshell.Io
import Quickshell.Wayland

ShellRoot {
    id: root
    property var d: null
    property bool hidden: false      // while another screenshot is taken
    property bool leaving: false
    property bool given: false       // dropped on another window: it still has to ask for the file

    function show(text) {
        try { d = JSON.parse(text); } catch (e) { Qt.quit(); return; }
        hidden = false; leaving = false; given = false;
    }
    function run(what) {
        const c = d.commands[what];
        Quickshell.execDetached(c.includes("{}") ? c.map(x => x === "{}" ? d.file : x) : c.concat(d.file));
        if (what !== "copy") Qt.quit();
    }
    Component.onCompleted: show(Quickshell.env("FOTICO") || "")

    IpcHandler {
        target: "fotico"
        function put(data: string): void { root.show(data); }   // not "show": qs ipc has a command with that name
        function hide(): void { root.hidden = true; }
        function close(): void { Qt.quit(); }
    }
    Timer { running: root.given; interval: 3000; onTriggered: Qt.quit() }
    Timer { running: root.hidden; interval: 60000; onTriggered: Qt.quit() }   // hidden and nobody came back

    LazyLoader {
        active: root.d !== null
        PanelWindow {
            id: win
            readonly property var d: root.d
            readonly property bool atRight: d.corner.endsWith("right")
            readonly property bool atBottom: d.corner.startsWith("bottom")
            readonly property string uri: "file://" + d.file.split("/").map(encodeURIComponent).join("/")
            readonly property bool busy: over.hovered || press.drag.active
            function alpha(color, a) { const c = Qt.color(color); return Qt.rgba(c.r, c.g, c.b, a); }

            visible: !root.hidden && !root.given
            screen: Quickshell.screens.find(s => s.name === d.screen) ?? Quickshell.screens[0]
            anchors { bottom: atBottom; top: !atBottom; right: atRight; left: !atRight }
            implicitWidth: Math.max(d.size, card.atLeast) + 12 + d.margin * 2
            implicitHeight: Math.max(card.tallest, 56) + 12 + d.margin * 2
            exclusionMode: ExclusionMode.Normal
            exclusiveZone: 0
            color: "transparent"
            mask: Region { item: card }
            WlrLayershell.namespace: "fotico"
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

            function wait() { root.leaving = false; if (busy || root.hidden || d.seconds === 0) stay.stop(); else stay.restart(); }
            onBusyChanged: wait()
            onDChanged: wait()
            onVisibleChanged: wait()
            Component.onCompleted: { card.ready = true; wait(); }
            Timer { id: stay; interval: win.d.seconds * 1000; onTriggered: if (win.d.animations) { root.leaving = true; bye.restart(); } else Qt.quit() }
            Timer { id: bye; interval: 180; onTriggered: if (root.leaving) Qt.quit() }

            Rectangle {
                id: card
                property bool ready: false
                readonly property bool seen: ready && !root.leaving
                readonly property real atLeast: Math.max(56, win.d.buttons.length * 38 + 14)     // the buttons always fit
                readonly property real tallest: win.d.size * 0.625
                readonly property real fit: Math.min(1, win.d.size / Math.max(1, photo.implicitWidth), tallest / Math.max(1, photo.implicitHeight))
                x: win.atRight ? win.width - width - win.d.margin : win.d.margin
                y: win.atBottom ? win.height - height - win.d.margin : win.d.margin
                width: Math.max(atLeast, photo.implicitWidth * fit) + 12
                height: Math.max(56, photo.implicitHeight * fit) + 12
                radius: win.d.radius
                color: win.alpha(win.d.colors.background, win.d.colors.opacity)
                border { width: 1; color: win.alpha(win.d.colors.text, 0.25) }
                opacity: press.drag.active ? 0.5 : seen ? 1 : 0
                Behavior on opacity { enabled: win.d.animations; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                transform: Translate {
                    x: card.seen || !win.d.animations ? 0 : win.atRight ? 16 : -16
                    Behavior on x { enabled: win.d.animations; NumberAnimation { duration: 180; easing.type: Easing.OutCubic } }
                }
                HoverHandler { id: over }

                Image {
                    id: photo
                    anchors { fill: parent; margins: 6 }
                    source: win.uri
                    sourceSize.width: win.d.size      // only the width, so it keeps its shape
                    fillMode: Image.PreserveAspectFit
                    asynchronous: true
                    cache: false
                    onStatusChanged: if (status === Image.Error) Qt.quit()
                }

                Item { id: ghost }                    // what the drag moves: the card stays still
                Item {
                    Drag.active: press.drag.active
                    Drag.dragType: Drag.Automatic
                    Drag.supportedActions: Qt.CopyAction
                    Drag.mimeData: ({ "text/uri-list": win.uri + "\r\n" })
                    Drag.imageSource: win.uri
                    Drag.imageSourceSize: Qt.size(160, 100)
                    Drag.onDragFinished: action => { if (action !== Qt.IgnoreAction) root.given = true; else win.wait(); }
                }
                MouseArea {
                    id: press
                    anchors.fill: parent
                    cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor
                    drag.target: ghost
                    onClicked: root.run("open")
                }

                Row {
                    anchors { bottom: parent.bottom; horizontalCenter: parent.horizontalCenter; bottomMargin: 12 }
                    spacing: 6
                    visible: over.hovered && !press.drag.active
                    Repeater {
                        model: win.d.buttons
                        Rectangle {
                            id: button
                            required property string modelData
                            property bool done: false
                            width: 32; height: 32; radius: 16
                            color: area.containsMouse ? Qt.tint(win.d.colors.background, win.alpha(win.d.colors.text, 0.18)) : win.alpha(win.d.colors.background, 0.94)
                            border { width: 1; color: win.alpha(win.d.colors.text, 0.25) }
                            Shape {                   // drawn here: no icon font is needed
                                anchors.centerIn: parent
                                width: 16; height: 16
                                preferredRendererType: Shape.CurveRenderer
                                ShapePath {
                                    strokeWidth: 1.6; fillColor: "transparent"
                                    strokeColor: button.modelData === "delete" ? win.d.colors.danger : win.d.colors.text
                                    capStyle: ShapePath.RoundCap; joinStyle: ShapePath.RoundJoin
                                    PathSvg { path: button.done ? "M3 8.5 L6.5 12 L13 4.5" : ({
                                        edit: "M2.5 13.5 L3.2 10.5 L11 2.7 L13.3 5 L5.5 12.8 Z M9.4 4.3 L11.7 6.6",
                                        copy: "M5.5 5.5 H13.5 V13.5 H5.5 Z M10.5 5.5 V2.5 H2.5 V10.5 H5.5",
                                        phone: "M4.5 1.5 H11.5 V14.5 H4.5 Z M7.3 12.3 H8.7",
                                        "delete": "M2.5 4 H13.5 M6 4 V2 H10 V4 M4 4 L4.6 14 H11.4 L12 4 M6.8 6.8 V11.2 M9.2 6.8 V11.2",
                                        close: "M4 4 L12 12 M12 4 L4 12" })[button.modelData] }
                                }
                            }
                            MouseArea {
                                id: area
                                anchors.fill: parent
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                onClicked: {
                                    if (button.modelData === "close") { Qt.quit(); return; }
                                    button.done = button.modelData === "copy";
                                    root.run(button.modelData);
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
