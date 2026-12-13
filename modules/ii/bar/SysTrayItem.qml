pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Services.SystemTray
import Quickshell.Widgets
import Qt5Compat.GraphicalEffects
import qs.services
import qs.modules.common
import qs.modules.common.widgets
import qs.modules.common.functions

MouseArea {
    id: root
    required property SystemTrayItem item
    property bool targetMenuOpen: false
    // Bar tray icons open their menu centered on the right bar pill instead of
    // a narrow card under the glyph. Everything else keeps anchoring to the
    // icon; the band is only meaningful for horizontal bars.
    property bool menuRightAligned: false

    // The right split-hug pill (tray, system icons, battery) pulled from
    // BarContent through the item tree, so menu geometry follows the widgets
    // actually in that part of the bar.
    readonly property Item barRightBand: {
        let p = root.parent
        while (p) {
            if (p.barRightBand !== undefined) return p.barRightBand
            p = p.parent
        }
        return null
    }
    readonly property bool useMenuBand: root.menuRightAligned && !Config.options.bar.vertical && root.barRightBand !== null
    readonly property real menuBandWidth: root.useMenuBand ? root.barRightBand.width : 0

    signal menuOpened(qsWindow: var)
    signal menuClosed()
    signal styleEditorRequested()

    hoverEnabled: true
    acceptedButtons: Qt.LeftButton | Qt.RightButton
    implicitWidth: 20
    implicitHeight: 20
    onPressed: (event) => {
        switch (event.button) {
        case Qt.LeftButton:
            item.activate();
            break;
        }
        event.accepted = true;
    }
    onClicked: (event) => {
        if (event.button !== Qt.RightButton || !item.hasMenu) return;
        if (menu.active && menu.item && typeof menu.item.close === "function")
            menu.item.close();
        else
            menu.open();
    }
    onPressAndHold: (event) => {
        if (event.button === Qt.RightButton) root.styleEditorRequested();
    }
    onEntered: {
        tooltip.text = TrayService.getTooltipForItem(root.item);
    }

    Loader {
        id: menu
        function open() {
            menu.active = true;
        }
        active: false
        sourceComponent: SysTrayMenu {
            Component.onCompleted: this.open();
            trayItemMenuHandle: root.item.menu
            trayItemId: root.item.id
            menuBandWidth: root.menuBandWidth
            anchor {
                window: root.QsWindow.window
                // The right pill centers the menu under itself; other cases
                // keep anchoring to the icon that was right-clicked.
                item: root.useMenuBand ? root.barRightBand : root
                edges: root.useMenuBand
                    ? (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
                    : Config.options.bar.vertical
                        ? (Config.options.bar.bottom ? Edges.Left : Edges.Right)
                        : (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
                gravity: root.useMenuBand
                    ? (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
                    : Config.options.bar.vertical
                        ? (Config.options.bar.bottom ? Edges.Left : Edges.Right)
                        : (Config.options.bar.bottom ? Edges.Top : Edges.Bottom)
            }
            onMenuOpened: (window) => root.menuOpened(window);
            onMenuClosed: {
                root.menuClosed();
                menu.active = false;
            }
        }
    }

    AdaptiveIcon {
        id: trayIcon
        anchors.centerIn: parent
        // Match the workspace logos in the bar: 18px on a 20px hit target, so
        // the two rows of app icons read as one system.
        iconSize: 18
        source: root.item.icon
        monochrome: Config.options.tray.monochromeIcons
    }

    PopupToolTip {
        id: tooltip
        extraVisibleCondition: root.containsMouse
        alternativeVisibleCondition: extraVisibleCondition
        anchorEdges: (!Config.options.bar.bottom && !Config.options.bar.vertical) ? Edges.Bottom : Edges.Top
    }

}
