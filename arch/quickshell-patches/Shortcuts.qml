import qs.modules.common
import qs.modules.common.widgets
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io

Item {
    id: root
    property real padding: 12
    property var sections: []
    property var expandedSections: ({})

    // ## セクション と | key | desc | テーブル行をパース
    function parseMarkdown(text) {
        var result = []
        var current = null
        var lines = text.split("\n")
        for (var i = 0; i < lines.length; i++) {
            var line = lines[i].trim()
            if (line.startsWith("## ")) {
                if (current) result.push(current)
                current = { title: line.substring(3), items: [] }
            } else if (line.startsWith("|") && current) {
                if (line.includes("---") || line.includes("キー") || line.includes("操作")) continue
                var parts = line.split("|").map(function(p) { return p.trim() }).filter(function(p) { return p !== "" })
                if (parts.length >= 2) {
                    var key = parts[0].replace(/`/g, "")
                    var desc = parts[1]
                    current.items.push({ key: key, desc: desc })
                }
            }
        }
        if (current) result.push(current)
        return result
    }

    function toggleSection(index) {
        if (index < 0 || index >= root.sections.length) return
        var title = root.sections[index].title
        var s = Object.assign({}, root.expandedSections)  // 新オブジェクトで変更検知させる
        s[title] = !(s[title] !== false)
        root.expandedSections = s
    }

    Keys.onPressed: (event) => {
        var num = event.key - Qt.Key_1
        if (num >= 0 && num <= 8) {
            toggleSection(num)
            event.accepted = true
        }
    }

    FileView {
        id: keybindsFile
        path: "/home/gtn-74/dotfiles/arch/keybinds.md"
        watchChanges: true
        onLoadedChanged: {
            if (keybindsFile.loaded) {
                const content = keybindsFile.text()
                if (content) {
                    const parsed = root.parseMarkdown(content)
                    root.sections = parsed
                    // 1つ目だけ展開、残りは折り畳む
                    const states = {}
                    for (var i = 0; i < parsed.length; i++) {
                        states[parsed[i].title] = (i === 0)
                    }
                    root.expandedSections = states
                }
            }
        }
    }

    ScrollView {
        anchors.fill: parent
        contentWidth: availableWidth
        clip: true

        ColumnLayout {
            width: parent.width
            spacing: 0

            Item { Layout.preferredHeight: root.padding }

            RowLayout {
                Layout.leftMargin: root.padding
                Layout.rightMargin: root.padding

                StyledText {
                    text: "キーバインド"
                    font.pixelSize: Appearance.font.pixelSize.large
                    color: Appearance.colors.colOnLayer1
                    font.weight: Font.Medium
                }

                Item { Layout.fillWidth: true }

                StyledText {
                    text: "1〜" + root.sections.length + " でトグル"
                    font.pixelSize: Appearance.font.pixelSize.smaller
                    color: Appearance.colors.colSubtext
                }
            }

            Item { Layout.preferredHeight: 8 }

            Repeater {
                model: root.sections
                delegate: ColumnLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    spacing: 0

                    // セクションヘッダー
                    Rectangle {
                        Layout.fillWidth: true
                        Layout.leftMargin: root.padding
                        Layout.rightMargin: root.padding
                        Layout.topMargin: index === 0 ? 0 : 6
                        implicitHeight: headerRow.implicitHeight + 12
                        radius: Appearance.rounding.small
                        color: headerMouse.containsMouse
                            ? Appearance.colors.colLayer2
                            : "transparent"

                        Behavior on color {
                            ColorAnimation { duration: Appearance.animation.elementMoveFast.duration }
                        }

                        MouseArea {
                            id: headerMouse
                            anchors.fill: parent
                            hoverEnabled: true
                            cursorShape: Qt.PointingHandCursor
                            onClicked: root.toggleSection(index)
                        }

                        RowLayout {
                            id: headerRow
                            anchors {
                                left: parent.left
                                right: parent.right
                                verticalCenter: parent.verticalCenter
                                leftMargin: 8
                                rightMargin: 8
                            }
                            spacing: 6

                            // セクション番号バッジ
                            Rectangle {
                                implicitWidth: numText.implicitWidth + 8
                                implicitHeight: numText.implicitHeight + 4
                                radius: Appearance.rounding.small
                                color: Appearance.colors.colLayer2

                                StyledText {
                                    id: numText
                                    anchors.centerIn: parent
                                    text: index + 1
                                    font.pixelSize: Appearance.font.pixelSize.smaller
                                    font.family: Appearance.font.family.mono
                                    color: Appearance.colors.colSubtext
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                text: modelData.title
                                font.pixelSize: Appearance.font.pixelSize.normal
                                color: Appearance.colors.colOnLayer1
                                font.weight: Font.Medium
                            }

                            // 展開/折り畳みアイコン
                            StyledText {
                                text: root.expandedSections[modelData.title] !== false ? "▲" : "▼"
                                font.pixelSize: Appearance.font.pixelSize.smaller
                                color: Appearance.colors.colSubtext

                                Behavior on color {
                                    ColorAnimation { duration: Appearance.animation.elementMoveFast.duration }
                                }
                            }
                        }
                    }

                    // アコーディオン本体
                    Revealer {
                        Layout.fillWidth: true
                        vertical: true
                        reveal: root.expandedSections[modelData.title] !== false

                        ColumnLayout {
                            width: parent.width
                            spacing: 2

                            Item { Layout.preferredHeight: 2 }

                            Repeater {
                                model: modelData.items
                                delegate: Rectangle {
                                    required property var modelData
                                    Layout.fillWidth: true
                                    Layout.leftMargin: root.padding
                                    Layout.rightMargin: root.padding
                                    implicitHeight: rowContent.implicitHeight + 10
                                    radius: Appearance.rounding.small
                                    color: "transparent"

                                    RowLayout {
                                        id: rowContent
                                        anchors {
                                            left: parent.left
                                            right: parent.right
                                            verticalCenter: parent.verticalCenter
                                            leftMargin: 4
                                            rightMargin: 4
                                        }
                                        spacing: 8

                                        Rectangle {
                                            implicitWidth: Math.max(keyText.implicitWidth + 12, 40)
                                            implicitHeight: keyText.implicitHeight + 6
                                            radius: Appearance.rounding.small
                                            color: Appearance.colors.colLayer2

                                            StyledText {
                                                id: keyText
                                                anchors.centerIn: parent
                                                text: modelData.key ?? ""
                                                font.pixelSize: Appearance.font.pixelSize.small
                                                font.family: Appearance.font.family.mono
                                                color: Appearance.colors.colOnLayer1
                                            }
                                        }

                                        StyledText {
                                            Layout.fillWidth: true
                                            text: modelData.desc ?? ""
                                            font.pixelSize: Appearance.font.pixelSize.small
                                            color: Appearance.colors.colOnLayer1
                                            elide: Text.ElideRight
                                        }
                                    }
                                }
                            }

                            Item { Layout.preferredHeight: 2 }
                        }
                    }
                }
            }

            Item { Layout.preferredHeight: root.padding }
        }
    }
}
