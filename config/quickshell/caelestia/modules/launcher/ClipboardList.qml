pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell
import Caelestia.Config
import Caelestia.I18n
import Caelestia.Scheme
import qs.components
import qs.components.containers
import qs.components.controls
import qs.modules.launcher.items
import qs.modules.launcher.services

ColumnLayout {
    id: root

    required property SearchBar search
    required property ScreenState screenState

    property bool pinnedOnly: false

    readonly property var imageItems: {
        const _all = Clipboard.all;
        const items = LayoutSearch.query(root.search.text, q => Clipboard.queryImages(q));
        return pinnedOnly ? items.filter(it => !!it.pinned) : items;
    }
    readonly property var textItems: {
        const _all = Clipboard.all;
        const items = LayoutSearch.query(root.search.text, q => Clipboard.queryTexts(q));
        return pinnedOnly ? items.filter(it => !!it.pinned) : items;
    }

    property string activePane: textItems.length > 0 ? "text" : "image"
    property int imageIndex: 0
    property int textIndex: 0

    readonly property int count: imageItems.length + textItems.length
    readonly property var currentItem: {
        if (activePane === "image" && imageItems.length > 0)
            return imageRepeater.itemAt(Math.min(imageIndex, imageItems.length - 1));
        if (textItems.length > 0)
            return textRepeater.itemAt(Math.min(textIndex, textItems.length - 1));
        if (imageItems.length > 0)
            return imageRepeater.itemAt(Math.min(imageIndex, imageItems.length - 1));
        return null;
    }

    function switchPane(dir: string): void {
        if (dir === "left" && imageItems.length > 0) {
            activePane = "image";
            _scrollItemIntoView(imageRepeater.itemAt(Math.min(imageIndex, imageItems.length - 1)));
        } else if (dir === "right" && textItems.length > 0) {
            activePane = "text";
            _scrollItemIntoView(textRepeater.itemAt(Math.min(textIndex, textItems.length - 1)));
        }
    }

    function _scrollItemIntoView(item: Item): void {
        if (!item)
            return;
        const top = item.y;
        const bottom = item.y + item.height;
        if (top < scroller.contentY)
            scroller.contentY = top;
        else if (bottom > scroller.contentY + scroller.height)
            scroller.contentY = Math.max(0, bottom - scroller.height);
    }

    function incrementCurrentIndex(): void {
        if (activePane === "image" && imageItems.length > 0) {
            imageIndex = (imageIndex + 1) % imageItems.length;
            _scrollItemIntoView(imageRepeater.itemAt(imageIndex));
        } else if (textItems.length > 0) {
            textIndex = (textIndex + 1) % textItems.length;
            _scrollItemIntoView(textRepeater.itemAt(textIndex));
        }
    }

    function decrementCurrentIndex(): void {
        if (activePane === "image" && imageItems.length > 0) {
            imageIndex = (imageIndex - 1 + imageItems.length) % imageItems.length;
            _scrollItemIntoView(imageRepeater.itemAt(imageIndex));
        } else if (textItems.length > 0) {
            textIndex = (textIndex - 1 + textItems.length) % textItems.length;
            _scrollItemIntoView(textRepeater.itemAt(textIndex));
        }
    }

    onImageItemsChanged: {
        imageIndex = 0;
        scroller.contentY = 0;
    }
    onTextItemsChanged: {
        textIndex = 0;
        scroller.contentY = 0;
    }

    readonly property real listFixedHeight: (Tokens.sizes.launcher.itemHeight + Tokens.spacing.small) * Config.launcher.maxShown

    spacing: Tokens.spacing.small
    implicitHeight: (Clipboard.all.length > 0 || count > 0) ? (header.implicitHeight + spacing + listFixedHeight) : 0

    // Top bar: per-column headers & clear buttons + Pinned filter toggle
    RowLayout {
        id: header

        Layout.fillWidth: true
        Layout.leftMargin: Tokens.padding.small
        Layout.rightMargin: Tokens.padding.small
        spacing: Tokens.spacing.small

        // Left section: Images count + Clear images
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 46
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "image"
                color: root.activePane === "image" ? Colours.palette.primary : Colours.palette.tertiary
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                text: Tr.tr("Images · %1/20").arg(Clipboard.imageCount)
                font: Tokens.font.label.medium
                color: root.activePane === "image" ? Colours.palette.onSurface : Colours.palette.onSurfaceVariant
            }

            Item {
                Layout.fillWidth: true
            }

            IconTextButton {
                visible: Clipboard.imageCount > 0
                icon: "delete_sweep"
                text: Tr.tr("Clear")
                type: TextButton.Tonal
                verticalPadding: Tokens.padding.extraSmall
                horizontalPadding: Tokens.padding.small
                font: Tokens.font.label.small
                onClicked: Clipboard.clearImages()
            }
        }

        // Right section: Text count + Pinned toggle + Clear pins + Clear texts
        RowLayout {
            Layout.fillWidth: true
            Layout.preferredWidth: 54
            spacing: Tokens.spacing.small

            MaterialIcon {
                text: "content_paste"
                color: root.activePane === "text" ? Colours.palette.primary : Colours.palette.onSurfaceVariant
                fontStyle: Tokens.font.icon.medium
            }

            StyledText {
                text: Tr.tr("Text · %1/50").arg(Clipboard.textCount)
                font: Tokens.font.label.medium
                color: root.activePane === "text" ? Colours.palette.onSurface : Colours.palette.onSurfaceVariant
            }

            Item {
                Layout.fillWidth: true
            }

            IconTextButton {
                visible: Clipboard.pinnedCount > 0 || root.pinnedOnly
                icon: "keep"
                text: Tr.tr("Pinned (%1)").arg(Clipboard.pinnedCount)
                type: root.pinnedOnly ? TextButton.Filled : TextButton.Tonal
                verticalPadding: Tokens.padding.extraSmall
                horizontalPadding: Tokens.padding.small
                font: Tokens.font.label.small
                onClicked: root.pinnedOnly = !root.pinnedOnly
            }

            IconTextButton {
                visible: Clipboard.pinnedCount > 0 && root.pinnedOnly
                icon: "keep_off"
                text: Tr.tr("Clear pins")
                type: TextButton.Tonal
                verticalPadding: Tokens.padding.extraSmall
                horizontalPadding: Tokens.padding.small
                font: Tokens.font.label.small
                onClicked: {
                    root.pinnedOnly = false;
                    Clipboard.clearPins();
                }
            }

            IconTextButton {
                visible: Clipboard.textCount > 0
                icon: "delete_sweep"
                text: Tr.tr("Clear")
                type: TextButton.Tonal
                verticalPadding: Tokens.padding.extraSmall
                horizontalPadding: Tokens.padding.small
                font: Tokens.font.label.small
                onClicked: Clipboard.clearTexts()
            }
        }
    }

    // Shared unified scroll container for BOTH columns (Left: Images | Right: Text)
    StyledFlickable {
        id: scroller

        Layout.fillWidth: true
        Layout.preferredHeight: root.listFixedHeight
        clip: true
        flickableDirection: Flickable.VerticalFlick
        contentWidth: width
        contentHeight: columnsRow.implicitHeight

        StyledScrollBar.vertical: StyledScrollBar {
            flickable: scroller
        }

        RowLayout {
            id: columnsRow

            width: scroller.width - Tokens.padding.small
            spacing: Tokens.spacing.small

            // LEFT COLUMN: IMAGES
            Item {
                id: leftPane

                Layout.fillWidth: true
                Layout.preferredWidth: 46
                Layout.alignment: Qt.AlignTop
                implicitHeight: Math.max(imageCol.implicitHeight, root.listFixedHeight)

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    hoverEnabled: true
                    onEntered: {
                        if (root.imageItems.length > 0)
                            root.activePane = "image";
                    }
                }

                Column {
                    id: imageCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: 4

                    Repeater {
                        id: imageRepeater

                        model: root.imageItems

                        delegate: ClipboardItem {
                            required property int index

                            list: root
                            maxColumnImgWidth: leftPane.width
                            selected: root.activePane === "image" && root.imageIndex === index
                        }
                    }
                }

                Column {
                    visible: root.imageItems.length === 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.listFixedHeight / 2 - height / 2
                    spacing: 4

                    MaterialIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "image"
                        color: Colours.palette.outlineVariant
                        fontStyle: Tokens.font.icon.large
                    }

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.pinnedOnly ? Tr.tr("No pinned images") : Tr.tr("No images")
                        color: Colours.palette.outline
                        font: Tokens.font.body.small
                    }
                }
            }

            // Subtle vertical divider spanning full content height
            StyledRect {
                Layout.fillHeight: true
                Layout.topMargin: 4
                Layout.bottomMargin: 4
                implicitWidth: 1
                color: Colours.tPalette.outlineVariant
                opacity: 0.5
            }

            // RIGHT COLUMN: TEXT
            Item {
                id: rightPane

                Layout.fillWidth: true
                Layout.preferredWidth: 54
                Layout.alignment: Qt.AlignTop
                implicitHeight: Math.max(textCol.implicitHeight, root.listFixedHeight)

                MouseArea {
                    anchors.fill: parent
                    acceptedButtons: Qt.NoButton
                    hoverEnabled: true
                    onEntered: {
                        if (root.textItems.length > 0)
                            root.activePane = "text";
                    }
                }

                Column {
                    id: textCol

                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    spacing: 4

                    Repeater {
                        id: textRepeater

                        model: root.textItems

                        delegate: ClipboardItem {
                            required property int index

                            list: root
                            selected: root.activePane === "text" && root.textIndex === index
                        }
                    }
                }

                Column {
                    visible: root.textItems.length === 0
                    anchors.horizontalCenter: parent.horizontalCenter
                    y: root.listFixedHeight / 2 - height / 2
                    spacing: 4

                    MaterialIcon {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: "content_paste_off"
                        color: Colours.palette.outlineVariant
                        fontStyle: Tokens.font.icon.large
                    }

                    StyledText {
                        anchors.horizontalCenter: parent.horizontalCenter
                        text: root.pinnedOnly ? Tr.tr("No pinned text") : Tr.tr("No text items")
                        color: Colours.palette.outline
                        font: Tokens.font.body.small
                    }
                }
            }
        }
    }
}
