pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Layouts
import Quickshell.Hyprland
import Quickshell.Wayland
import "."

// ══════════════════════════════════════════════════════════════════════
// VUE D'ENSEMBLE DES FENÊTRES — MISSION CONTROL (OverviewOverlay.qml)
// ══════════════════════════════════════════════════════════════════════
// Grille interactive plein écran sur flou d'arrière-plan Hyprland (sans
// cadre ni surface opaque), barre de filtre centrée en haut, et aperçus
// adaptatifs qui grandissent quand peu de fenêtres sont ouvertes et se
// réduisent automatiquement selon le nombre de fenêtres.
// ══════════════════════════════════════════════════════════════════════

FocusScope {
    id: root

    property var clients: []
    signal closeRequested()
    signal refreshRequested()

    property string query: ""
    property int selectedIndex: 0
    property bool showMinimized: false
    property var contextClient: null

    readonly property int minimizedCount: {
        const list = Array.isArray(clients) ? clients : []
        let count = 0
        for (let i = 0; i < list.length; i++) {
            const c = list[i]
            if (c && c.mapped && MinimizedWindows.estMinimisee(c)) count++
        }
        return count
    }
    property var draggedClient: null
    property var hoveredDropWs: null
    property real dragGhostX: 0
    property real dragGhostY: 0
    property real dragGhostW: 220
    property real dragGhostH: 140

    // Bureaux cibles pour le glisser-déposer (1..5 minimum, étendu si un bureau > 5 est utilisé + Scratchpad)
    readonly property var wsDropTargets: {
        let maxWs = 5
        const list = Array.isArray(clients) ? clients : []
        for (let i = 0; i < list.length; i++) {
            const c = list[i]
            if (c && c.workspace && Number(c.workspace.id) > maxWs && Number(c.workspace.id) <= 10) {
                maxWs = Number(c.workspace.id)
            }
        }
        const out = []
        for (let w = 1; w <= maxWs; w++) {
            out.push({ id: w, label: "Bureau " + w, target: w })
        }
        out.push({ id: -99, label: "Scratchpad", target: "special:scratchpad" })
        return out
    }

    readonly property var filteredClients: {
        const list = Array.isArray(clients) ? clients : []
        const q = query.trim().toLowerCase()
        const out = []
        for (let i = 0; i < list.length; i++) {
            const c = list[i]
            if (!c || !c.mapped) continue
            if (MinimizedWindows.estMinimisee(c)) continue
            const title = String(c.title || "")
            const klass = String(c["class"] || c.initialClass || "")
            const wsName = (c.workspace && c.workspace.name) ? String(c.workspace.name) : ""
            const wsId = (c.workspace && c.workspace.id !== undefined) ? String(c.workspace.id) : ""
            const wsLbl = root.wsLabel(c)
            if (q !== "" && title.toLowerCase().indexOf(q) === -1
                && klass.toLowerCase().indexOf(q) === -1
                && wsName.toLowerCase().indexOf(q) === -1
                && wsId.toLowerCase().indexOf(q) === -1
                && wsLbl.toLowerCase().indexOf(q) === -1) {
                continue
            }
            out.push(c)
        }
        out.sort(function(a, b) {
            const wa = a.workspace ? Number(a.workspace.id) : 999
            const wb = b.workspace ? Number(b.workspace.id) : 999
            if (wa !== wb) return wa - wb
            const ax = (a.at && a.at.length > 0) ? Number(a.at[0]) : 0
            const bx = (b.at && b.at.length > 0) ? Number(b.at[0]) : 0
            return ax - bx
        })
        return out
    }

    readonly property var minimizedClients: {
        const list = Array.isArray(clients) ? clients : []
        const q = query.trim().toLowerCase()
        const out = []
        for (let i = 0; i < list.length; i++) {
            const c = list[i]
            if (!c || !c.mapped || !MinimizedWindows.estMinimisee(c)) continue
            const title = String(c.title || "")
            const klass = String(c["class"] || c.initialClass || "")
            if (q !== "" && title.toLowerCase().indexOf(q) === -1
                && klass.toLowerCase().indexOf(q) === -1) {
                continue
            }
            out.push(c)
        }
        return out
    }

    // Calcul dynamique des colonnes et de la taille des aperçus
    readonly property var gridMetrics: {
        const n = root.filteredClients.length
        const gap = 16
        const availW = Math.max(320, gridArea.width)
        const availH = Math.max(220, gridArea.height)
        const ratio = 1.58

        if (n <= 0) {
            return { cols: 1, cardW: 360, cardH: 230, gap: gap }
        }

        let bestCols = 1
        let bestW = 260
        let bestH = 165
        let bestArea = -1

        const maxCols = Math.min(n, 6)
        for (let c = 1; c <= maxCols; c++) {
            const rows = Math.ceil(n / c)
            const maxWByWidth = (availW - (c - 1) * gap) / c
            const maxHByHeight = (availH - (rows - 1) * gap) / rows

            let w = Math.min(maxWByWidth, 680)
            let h = w / ratio
            if (h > maxHByHeight) {
                h = maxHByHeight
                w = Math.min(maxWByWidth, h * ratio)
            }
            if (w < 220 || h < 150) continue

            const area = w * h
            if (area > bestArea) {
                bestArea = area
                bestCols = c
                bestW = Math.floor(w)
                bestH = Math.floor(h)
            }
        }

        // Si beaucoup de fenêtres dépassent la hauteur, on garde une taille minimale lisible et on défile
        if (bestArea < 0) {
            bestCols = Math.max(1, Math.min(n, Math.floor((availW + gap) / (250 + gap))))
            bestW = Math.floor((availW - (bestCols - 1) * gap) / bestCols)
            bestH = Math.max(165, Math.floor(bestW / ratio))
        }

        return { cols: bestCols, cardW: bestW, cardH: bestH, gap: gap }
    }

    onFilteredClientsChanged: {
        if (selectedIndex >= filteredClients.length) {
            selectedIndex = Math.max(0, filteredClients.length - 1)
        }
    }

    function findWaylandToplevel(address) {
        const key = MinimizedWindows.cleAdresse(address)
        if (!key) return null
        const tops = Hyprland.toplevels ? Hyprland.toplevels.values : []
        for (let i = 0; i < tops.length; i++) {
            const t = tops[i]
            if (t && t.address && MinimizedWindows.cleAdresse(t.address) === key) {
                return t.wayland || null
            }
        }
        return null
    }

    function wsLabel(c) {
        if (!c || !c.workspace) return "?"
        const id = Number(c.workspace.id)
        const name = String(c.workspace.name || "")
        if (name === "special:scratchpad") return "Scratchpad"
        if (name === "special:minimized") return "Minimisée"
        if (id < 0) return name.replace("special:", "")
        return "Bureau " + id
    }

    function focusWindow(c) {
        if (!c || !c.address) return
        const addr = String(c.address)
        if (MinimizedWindows.estMinimisee(c)) {
            MinimizedWindows.rappelerFenetre(addr)
            root.closeRequested()
            return
        }
        const wsName = (c.workspace && c.workspace.name) ? String(c.workspace.name) : ""
        const wsId = (c.workspace && c.workspace.id !== undefined) ? Number(c.workspace.id) : 0
        if (Hyprland.usingLua) {
            if (wsName === "special:scratchpad") {
                Hyprland.dispatch('hl.dsp.focus({ window = "address:' + addr + '" })')
            } else if (wsId > 0) {
                Hyprland.dispatch("hl.dsp.focus({ workspace = " + wsId + " })")
                Hyprland.dispatch('hl.dsp.focus({ window = "address:' + addr + '" })')
            } else {
                Hyprland.dispatch('hl.dsp.focus({ window = "address:' + addr + '" })')
            }
        } else {
            if (wsName === "special:scratchpad") {
                Hyprland.dispatch("togglespecialworkspace scratchpad")
                Hyprland.dispatch("focuswindow address:" + addr)
            } else if (wsId > 0) {
                Hyprland.dispatch("workspace " + wsId)
                Hyprland.dispatch("focuswindow address:" + addr)
            } else {
                Hyprland.dispatch("focuswindow address:" + addr)
            }
        }
        root.closeRequested()
    }

    function closeWindow(c) {
        if (!c || !c.address) return
        const addr = String(c.address)
        if (Hyprland.usingLua) {
            Hyprland.dispatch('hl.dsp.window.close({ window = "address:' + addr + '" })')
        } else {
            Hyprland.dispatch("closewindow address:" + addr)
        }
        refreshDelay.restart()
    }

    function toggleFullscreenWindow(c) {
        if (!c || !c.address) return
        root.contextClient = null
        root.focusWindow(c)
        if (Hyprland.usingLua !== false) {
            Hyprland.dispatch('hl.dsp.window.fullscreen({ mode = "fullscreen", action = "toggle" })')
        } else {
            Hyprland.dispatch("fullscreen 0")
        }
    }

    function toggleFloatingWindow(c) {
        if (!c || !c.address) return
        const addr = String(c.address)
        if (Hyprland.usingLua !== false) {
            Hyprland.dispatch('hl.dsp.window.float({ action = "toggle", window = "address:' + addr + '" })')
        } else {
            Hyprland.dispatch("togglefloating address:" + addr)
        }
        root.contextClient = null
        refreshDelay.restart()
    }

    function moveWindowToWorkspace(c, targetWs) {
        if (!c || !c.address) return
        const addr = String(c.address)
        if (Hyprland.usingLua !== false) {
            const wsExpr = typeof targetWs === "number"
                ? String(targetWs)
                : ('"' + String(targetWs) + '"')
            Hyprland.dispatch('hl.dsp.window.move({ workspace = ' + wsExpr + ', follow = false, window = "address:' + addr + '" })')
        } else {
            Hyprland.dispatch("movetoworkspacesilent " + String(targetWs) + ",address:" + addr)
        }
        root.contextClient = null
        refreshDelay.restart()
    }

    function updateDropHover(rootX, rootY) {
        if (!wsDropBar.visible) {
            root.hoveredDropWs = null
            return
        }
        const localPt = root.mapToItem(wsDropRow, rootX, rootY)
        if (localPt.y < -12 || localPt.y > wsDropRow.height + 12) {
            root.hoveredDropWs = null
            return
        }
        for (let i = 0; i < wsDropRepeater.count; i++) {
            const pill = wsDropRepeater.itemAt(i)
            if (pill && localPt.x >= pill.x && localPt.x <= pill.x + pill.width) {
                root.hoveredDropWs = pill.modelData.target
                return
            }
        }
        root.hoveredDropWs = null
    }

    Timer {
        id: refreshDelay
        interval: 80
        repeat: false
        onTriggered: root.refreshRequested()
    }

    Connections {
        target: Hyprland
        function onRawEvent(event) {
            const n = event ? event.name : ""
            if (n === "openwindow" || n === "closewindow" || n === "movewindow" || n === "movewindowv2"
                    || n === "windowtitlev2" || n === "changefloatingmode" || n === "fullscreen") {
                refreshDelay.restart()
            }
        }
    }

    Connections {
        target: Hyprland.toplevels
        function onValuesChanged() {
            refreshDelay.restart()
        }
    }

    Keys.onEscapePressed: root.closeRequested()

    Connections {
        target: TabletMode
        function onLauncherKeyInjected(keyText, keySpec) {
            if (!Theme.overviewVisible) return
            searchInput.forceActiveFocus()
            if (keySpec === "ACTION_SELECT_ALL") {
                searchInput.selectAll()
            } else if (keySpec === "ACTION_COPY") {
                searchInput.copy()
            } else if (keySpec === "ACTION_CUT") {
                searchInput.cut()
            } else if (keySpec === "ACTION_PASTE") {
                searchInput.paste()
            } else if (keySpec === "KEY_LEFT") {
                if (searchInput.selectedText.length > 0) searchInput.cursorPosition = searchInput.selectionStart
                else searchInput.cursorPosition = Math.max(0, searchInput.cursorPosition - 1)
            } else if (keySpec === "KEY_RIGHT") {
                if (searchInput.selectedText.length > 0) searchInput.cursorPosition = searchInput.selectionEnd
                else searchInput.cursorPosition = Math.min(searchInput.text.length, searchInput.cursorPosition + 1)
            } else if (keySpec === "SHIFT+KEY_LEFT") {
                searchInput.moveCursorSelection(Math.max(0, searchInput.cursorPosition - 1), TextInput.SelectCharacters)
            } else if (keySpec === "SHIFT+KEY_RIGHT") {
                searchInput.moveCursorSelection(Math.min(searchInput.text.length, searchInput.cursorPosition + 1), TextInput.SelectCharacters)
            } else if (keySpec === "CTRL+SHIFT+KEY_LEFT") {
                searchInput.moveCursorSelection(Math.max(0, searchInput.cursorPosition - 1), TextInput.SelectWords)
            } else if (keySpec === "CTRL+SHIFT+KEY_RIGHT") {
                searchInput.moveCursorSelection(Math.min(searchInput.text.length, searchInput.cursorPosition + 1), TextInput.SelectWords)
            } else if (keySpec === "KEY_BACKSPACE") {
                if (searchInput.selectedText.length > 0) {
                    searchInput.remove(searchInput.selectionStart, searchInput.selectionEnd)
                } else if (searchInput.cursorPosition > 0) {
                    searchInput.remove(searchInput.cursorPosition - 1, searchInput.cursorPosition)
                }
            } else if (keySpec === "KEY_SPACE") {
                if (searchInput.selectedText.length > 0) {
                    searchInput.remove(searchInput.selectionStart, searchInput.selectionEnd)
                }
                searchInput.insert(searchInput.cursorPosition, " ")
            } else if (keySpec === "KEY_ENTER") {
                if (root.filteredClients.length > 0) root.focusWindow(root.filteredClients[root.selectedIndex])
            } else if (keyText !== "") {
                if (searchInput.selectedText.length > 0) {
                    searchInput.remove(searchInput.selectionStart, searchInput.selectionEnd)
                }
                searchInput.insert(searchInput.cursorPosition, keyText)
            }
        }
    }

    Component.onCompleted: {
        opacity = 1.0
        searchInput.forceActiveFocus()
    }

    onVisibleChanged: {
        if (!visible) {
            root.contextClient = null
            if (TabletMode.keyboardOpen) TabletMode.keyboardOpen = false
        }
    }

    Component.onDestruction: {
        root.contextClient = null
        if (TabletMode.keyboardOpen && !TabletMode.launcherOpen) TabletMode.keyboardOpen = false
    }

    opacity: 0.0
    Behavior on opacity { NumberAnimation { duration: Theme.panelAnimDuration; easing.type: Easing.OutCubic } }

    // Fond plein écran transparent laissant agir le flou Hyprland (shell-overview)
    Rectangle {
        anchors.fill: parent
        color: Qt.alpha(Theme.bg, 0.32)

        MouseArea {
            anchors.fill: parent
            onClicked: {
                if (root.contextClient !== null) {
                    root.contextClient = null
                } else {
                    root.closeRequested()
                }
            }
        }
    }

    // ── Barre de filtre centrée en haut ───────────────────────────────────
    Rectangle {
        id: filterPill
        anchors.top: parent.top
        anchors.topMargin: 28
        anchors.horizontalCenter: parent.horizontalCenter
        width: Math.min(540, parent.width - 48)
        height: TabletMode.active ? 48 : 40
        radius: Theme.globalRadius > 0 ? Math.min(Theme.globalRadius, 14) : 0
        color: Qt.alpha(Theme.bg, 0.58)
        border.width: 1
        border.color: searchInput.activeFocus ? Qt.alpha(Theme.accent, 0.65) : Qt.alpha(Theme.fg, 0.16)
        z: 10

        MouseArea {
            anchors.fill: parent
            // Absorbe le clic pour éviter de fermer via le fond
        }

        RowLayout {
            anchors.fill: parent
            anchors.leftMargin: 14
            anchors.rightMargin: 10
            spacing: 10

            Icon {
                glyph: "search"
                size: Theme.iconSm
                color: searchInput.activeFocus ? Theme.accent : Qt.alpha(Theme.fg, 0.65)
            }

            TextInput {
                id: searchInput
                Layout.fillWidth: true
                font.family: Theme.fontUi
                font.pixelSize: Theme.textSm
                color: Theme.fg
                selectByMouse: true
                selectionColor: Theme.accent
                selectedTextColor: Theme.bg
                clip: true
                onTextChanged: {
                    root.query = text
                    root.selectedIndex = 0
                }
                onActiveFocusChanged: if (activeFocus && TabletMode.active) TabletMode.keyboardOpen = true
                Keys.onEscapePressed: root.closeRequested()
                Keys.onReturnPressed: {
                    if (root.filteredClients.length > 0) {
                        root.focusWindow(root.filteredClients[root.selectedIndex])
                    }
                }
                Keys.onRightPressed: if (root.filteredClients.length > 0) root.selectedIndex = (root.selectedIndex + 1) % root.filteredClients.length
                Keys.onLeftPressed: if (root.filteredClients.length > 0) root.selectedIndex = (root.filteredClients.length + root.selectedIndex - 1) % root.filteredClients.length
                Keys.onDownPressed: {
                    if (root.filteredClients.length > 0) {
                        root.selectedIndex = Math.min(root.filteredClients.length - 1, root.selectedIndex + root.gridMetrics.cols)
                    }
                }
                Keys.onUpPressed: {
                    if (root.filteredClients.length > 0) {
                        root.selectedIndex = Math.max(0, root.selectedIndex - root.gridMetrics.cols)
                    }
                }

                Text {
                    visible: searchInput.text === ""
                    text: "Filtrer par titre, application ou bureau…"
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.textSm
                    color: Qt.alpha(Theme.fg, 0.45)
                }
            }

            Text {
                text: root.filteredClients.length + " fenêtre" + (root.filteredClients.length > 1 ? "s" : "")
                font.family: Theme.fontUi
                font.pixelSize: Theme.text2xs
                color: Qt.alpha(Theme.fg, 0.6)
            }

            Rectangle {
                visible: TabletMode.active
                Layout.preferredWidth: 34
                Layout.preferredHeight: 34
                radius: 8
                color: TabletMode.keyboardOpen ? Theme.accent : Qt.alpha(Theme.fg, 0.08)

                Icon {
                    anchors.centerIn: parent
                    glyph: "keyboard"
                    size: Theme.iconSm
                    color: TabletMode.keyboardOpen ? Theme.bg : Theme.fg
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        searchInput.forceActiveFocus()
                        TabletMode.toggleVirtualKeyboard()
                    }
                }
            }

            Rectangle {
                Layout.preferredWidth: TabletMode.active ? 34 : 26
                Layout.preferredHeight: TabletMode.active ? 34 : 26
                radius: 8
                color: closeBtnMa.containsMouse ? Qt.alpha(Theme.error, 0.24) : Qt.alpha(Theme.fg, 0.08)

                Text {
                    anchors.centerIn: parent
                    text: "✕"
                    font.pixelSize: Theme.textXs
                    font.weight: Font.Bold
                    color: closeBtnMa.containsMouse ? Theme.error : Qt.alpha(Theme.fg, 0.78)
                }

                MouseArea {
                    id: closeBtnMa
                    anchors.fill: parent
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.closeRequested()
                }
            }
        }
    }

    // ── Grille plein écran adaptative ─────────────────────────────────────
    Item {
        id: gridArea
        anchors.top: filterPill.bottom
        anchors.bottom: wsDropBar.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.topMargin: 24
        anchors.bottomMargin: 20
        anchors.leftMargin: 48
        anchors.rightMargin: 48

        Text {
            visible: root.filteredClients.length === 0
            anchors.centerIn: parent
            text: "Aucune fenêtre correspondante"
            font.family: Theme.fontUi
            font.pixelSize: Theme.textMd
            color: Qt.alpha(Theme.fg, 0.65)
        }

        Flickable {
            id: gridFlick
            anchors.fill: parent
            clip: true
            contentWidth: width
            contentHeight: Math.max(height, winGrid.implicitHeight)
            boundsBehavior: Flickable.StopAtBounds

            Grid {
                id: winGrid
                columns: root.gridMetrics.cols
                spacing: root.gridMetrics.gap
                anchors.horizontalCenter: parent.horizontalCenter
                y: winGrid.implicitHeight < gridFlick.height
                    ? Math.round((gridFlick.height - winGrid.implicitHeight) / 2)
                    : 0

                Repeater {
                    model: root.filteredClients

                    delegate: Rectangle {
                        id: cardDelegate
                        required property var modelData
                        required property int index
                        readonly property bool selected: index === root.selectedIndex
                        readonly property bool isBeingDragged: root.draggedClient !== null && root.draggedClient.address === modelData.address
                        readonly property var waylandToplevel: root.findWaylandToplevel(modelData.address)
                        width: root.gridMetrics.cardW
                        height: root.gridMetrics.cardH
                        opacity: isBeingDragged ? 0.35 : 1.0
                        radius: Math.max(10, Math.round(Theme.globalRadius * 0.75))
                        color: selected
                            ? Qt.alpha(Theme.accent, cardMa.containsMouse ? 0.24 : 0.16)
                            : (cardMa.containsMouse ? Qt.alpha(Theme.surfaceVariant, 0.56) : Qt.alpha(Theme.bg, 0.42))
                        border.width: selected ? 2 : 1
                        border.color: selected ? Theme.accent : Qt.alpha(Theme.fg, 0.14)

                        Behavior on opacity { NumberAnimation { duration: 100 } }
                        Behavior on color { ColorAnimation { duration: 120 } }
                        Behavior on width { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }
                        Behavior on height { NumberAnimation { duration: 140; easing.type: Easing.OutCubic } }

                        MouseArea {
                            id: cardMa
                            anchors.fill: parent
                            hoverEnabled: true
                            acceptedButtons: Qt.LeftButton | Qt.MiddleButton | Qt.RightButton
                            pressAndHoldInterval: 420
                            cursorShape: cardDelegate.isBeingDragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                            property real pressX: 0
                            property real pressY: 0
                            property bool dragging: false
                            property bool suppressClick: false

                            onEntered: if (root.draggedClient === null) root.selectedIndex = index
                            onPressed: mouse => {
                                pressX = mouse.x
                                pressY = mouse.y
                                dragging = false
                                suppressClick = false
                            }
                            onPositionChanged: mouse => {
                                if (!(pressed && (mouse.buttons & Qt.LeftButton))) return
                                const dx = mouse.x - pressX
                                const dy = mouse.y - pressY
                                if (!dragging && (dx * dx + dy * dy) > 100) {
                                    dragging = true
                                    suppressClick = true
                                    root.contextClient = null
                                    root.draggedClient = cardDelegate.modelData
                                    root.dragGhostW = Math.min(240, Math.round(cardDelegate.width * 0.52))
                                    root.dragGhostH = Math.min(150, Math.round(cardDelegate.height * 0.52))
                                }
                                if (dragging) {
                                    const pt = cardMa.mapToItem(root, mouse.x, mouse.y)
                                    root.dragGhostX = pt.x - root.dragGhostW / 2
                                    root.dragGhostY = pt.y - root.dragGhostH / 2
                                    root.updateDropHover(pt.x, pt.y)
                                }
                            }
                            onReleased: {
                                if (dragging) {
                                    if (root.draggedClient !== null && root.hoveredDropWs !== null) {
                                        root.moveWindowToWorkspace(root.draggedClient, root.hoveredDropWs)
                                    }
                                    dragging = false
                                    root.draggedClient = null
                                    root.hoveredDropWs = null
                                }
                            }
                            onCanceled: {
                                dragging = false
                                root.draggedClient = null
                                root.hoveredDropWs = null
                            }
                            onPressAndHold: {
                                if (!dragging) {
                                    root.selectedIndex = index
                                    root.contextClient = cardDelegate.modelData
                                }
                            }
                            onClicked: mouse => {
                                if (suppressClick) {
                                    suppressClick = false
                                    return
                                }
                                if (mouse.button === Qt.MiddleButton) {
                                    root.closeWindow(cardDelegate.modelData)
                                } else if (mouse.button === Qt.RightButton) {
                                    root.selectedIndex = index
                                    root.contextClient = cardDelegate.modelData
                                } else {
                                    root.focusWindow(cardDelegate.modelData)
                                }
                            }
                        }

                        ColumnLayout {
                            anchors.fill: parent
                            anchors.margins: 10
                            spacing: 8

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Rectangle {
                                    Layout.preferredWidth: wsBadgeTxt.implicitWidth + 12
                                    Layout.preferredHeight: 20
                                    radius: 6
                                    color: Qt.alpha(Theme.accent, 0.20)

                                    Text {
                                        id: wsBadgeTxt
                                        anchors.centerIn: parent
                                        text: root.wsLabel(cardDelegate.modelData)
                                        font.family: Theme.fontUi
                                        font.pixelSize: Theme.text2xs
                                        font.weight: Font.Bold
                                        color: Theme.accent
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: String(cardDelegate.modelData["class"] || cardDelegate.modelData.initialClass || "Application")
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.textXs
                                    font.weight: Font.Bold
                                    color: Theme.fg
                                    elide: Text.ElideRight
                                }

                                Rectangle {
                                    Layout.preferredWidth: TabletMode.active ? 36 : 22
                                    Layout.preferredHeight: TabletMode.active ? 36 : 22
                                    radius: 6
                                    color: winCloseMa.containsMouse ? Qt.alpha(Theme.error, 0.25) : "transparent"

                                    Text {
                                        anchors.centerIn: parent
                                        text: "✕"
                                        font.pixelSize: 10
                                        font.weight: Font.Bold
                                        color: winCloseMa.containsMouse ? Theme.error : Qt.alpha(Theme.fg, 0.65)
                                    }

                                    MouseArea {
                                        id: winCloseMa
                                        anchors.fill: parent
                                        hoverEnabled: true
                                        cursorShape: Qt.PointingHandCursor
                                        onClicked: root.closeWindow(cardDelegate.modelData)
                                    }
                                }
                            }

                            // Miniature en direct de la fenêtre (Wayland screencopy)
                            Rectangle {
                                id: thumbBox
                                Layout.fillWidth: true
                                Layout.fillHeight: true
                                radius: 8
                                clip: true
                                color: Qt.alpha(Theme.bg, 0.55)
                                border.width: 1
                                border.color: Qt.alpha(Theme.fg, 0.08)

                                ScreencopyView {
                                    id: thumbView
                                    anchors.centerIn: parent
                                    readonly property real maxW: Math.max(1, thumbBox.width - 4)
                                    readonly property real maxH: Math.max(1, thumbBox.height - 4)
                                    readonly property bool hasDim: hasContent && sourceSize.width > 0 && sourceSize.height > 0
                                    width: hasDim ? Math.min(maxW, maxH * sourceSize.width / sourceSize.height) : maxW
                                    height: hasDim ? Math.min(maxH, maxW * sourceSize.height / sourceSize.width) : maxH
                                    captureSource: cardDelegate.waylandToplevel
                                    live: true
                                    paintCursor: false
                                    constraintSize: Qt.size(Math.max(1, thumbBox.width), Math.max(1, thumbBox.height))
                                    visible: captureSource !== null && hasContent
                                }

                                Icon {
                                    visible: !thumbView.visible
                                    anchors.centerIn: parent
                                    glyph: "widgets"
                                    size: 32
                                    color: Qt.alpha(Theme.fg, 0.28)
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 6

                                Text {
                                    Layout.fillWidth: true
                                    text: String(cardDelegate.modelData.title || "")
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.textXs
                                    color: Qt.alpha(Theme.fg, 0.85)
                                    elide: Text.ElideRight
                                }

                                Text {
                                    visible: Boolean(cardDelegate.modelData.floating) || Number(cardDelegate.modelData.fullscreen || 0) > 0
                                    text: (Number(cardDelegate.modelData.fullscreen || 0) > 0 ? "Plein écran" : "Flottante")
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.text2xs
                                    color: Qt.alpha(Theme.fg, 0.55)
                                }
                            }
                        }

                        // Menu contextuel (appui long / clic droit)
                        Rectangle {
                            id: ctxMenu
                            visible: root.contextClient !== null && root.contextClient.address === cardDelegate.modelData.address
                            anchors.fill: parent
                            radius: parent.radius
                            color: Qt.alpha(Theme.bg, 0.94)
                            border.width: 1
                            border.color: Theme.accent
                            z: 20

                            MouseArea {
                                anchors.fill: parent
                                onClicked: root.contextClient = null
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 6

                                Repeater {
                                    model: [
                                        { lbl: "Plein écran", act: "full" },
                                        { lbl: Boolean(cardDelegate.modelData.floating) ? "Tuilé" : "Flottant", act: "float" },
                                        { lbl: "Fermer la fenêtre", act: "close" }
                                    ]
                                    delegate: Rectangle {
                                        required property var modelData
                                        readonly property var win: cardDelegate.modelData
                                        Layout.fillWidth: true
                                        Layout.preferredHeight: 36
                                        radius: 8
                                        color: modelData.act === "close" ? Qt.alpha(Theme.error, 0.25) : Qt.alpha(Theme.surfaceVariant, 0.85)
                                        Text {
                                            anchors.centerIn: parent
                                            text: modelData.lbl
                                            font.family: Theme.fontUi
                                            font.pixelSize: Theme.textSm
                                            color: modelData.act === "close" ? Theme.error : Theme.fg
                                        }
                                        MouseArea {
                                            anchors.fill: parent
                                            onClicked: {
                                                if (modelData.act === "full") root.toggleFullscreenWindow(win)
                                                else if (modelData.act === "float") root.toggleFloatingWindow(win)
                                                else { root.contextClient = null; root.closeWindow(win) }
                                            }
                                        }
                                    }
                                }

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6
                                    Text {
                                        text: "Bureau"
                                        font.family: Theme.fontUi
                                        font.pixelSize: Theme.textXs
                                        color: Qt.alpha(Theme.fg, 0.72)
                                    }
                                    Repeater {
                                        model: [1, 2, 3, 4, 5]
                                        delegate: Rectangle {
                                            required property int modelData
                                            Layout.fillWidth: true
                                            Layout.preferredHeight: 34
                                            radius: 8
                                            color: Qt.alpha(Theme.accent, 0.2)
                                            Text {
                                                anchors.centerIn: parent
                                                text: modelData
                                                font.bold: true
                                                color: Theme.accent
                                            }
                                            MouseArea {
                                                anchors.fill: parent
                                                onClicked: root.moveWindowToWorkspace(cardDelegate.modelData, modelData)
                                            }
                                        }
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Barre de dépôt des bureaux (glisser-déposer en bas de l'écran) ────
    Rectangle {
        id: wsDropBar
        anchors.bottom: parent.bottom
        anchors.bottomMargin: 24
        anchors.horizontalCenter: parent.horizontalCenter
        width: wsDropRow.implicitWidth + 24
        height: TabletMode.active ? 54 : 44
        radius: Theme.globalRadius > 0 ? Math.min(Theme.globalRadius, 14) : 0
        color: root.draggedClient !== null ? Qt.alpha(Theme.bg, 0.78) : Qt.alpha(Theme.bg, 0.52)
        border.width: root.draggedClient !== null ? 1.5 : 1
        border.color: root.draggedClient !== null ? Qt.alpha(Theme.accent, 0.6) : Qt.alpha(Theme.fg, 0.14)
        z: 15

        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on border.color { ColorAnimation { duration: 120 } }

        MouseArea {
            anchors.fill: parent
        }

        Row {
            id: wsDropRow
            anchors.centerIn: parent
            spacing: 8

            Repeater {
                id: wsDropRepeater
                model: root.wsDropTargets

                delegate: Rectangle {
                    id: dropPill
                    required property var modelData
                    readonly property bool isTarget: root.draggedClient !== null && root.hoveredDropWs === modelData.target
                    readonly property bool isSameWs: {
                        if (!root.draggedClient || !root.draggedClient.workspace) return false
                        if (typeof modelData.target === "number") {
                            return Number(root.draggedClient.workspace.id) === modelData.target
                        }
                        return String(root.draggedClient.workspace.name || "") === String(modelData.target)
                    }

                    width: dropTxt.implicitWidth + 22
                    height: TabletMode.active ? 38 : 30
                    radius: Theme.globalRadius > 0 ? Math.min(Theme.globalRadius, 9) : 0
                    color: isTarget
                        ? Qt.alpha(Theme.accent, 0.35)
                        : (isSameWs ? Qt.alpha(Theme.accent, 0.12) : Qt.alpha(Theme.surfaceVariant, 0.42))
                    border.width: isTarget ? 1.5 : 1
                    border.color: isTarget
                        ? Theme.accent
                        : (isSameWs ? Qt.alpha(Theme.accent, 0.45) : Qt.alpha(Theme.fg, 0.12))
                    scale: isTarget ? 1.07 : 1.0

                    Behavior on scale { NumberAnimation { duration: 100; easing.type: Easing.OutCubic } }
                    Behavior on color { ColorAnimation { duration: 100 } }

                    Text {
                        id: dropTxt
                        anchors.centerIn: parent
                        text: dropPill.modelData.label
                        font.family: Theme.fontUi
                        font.pixelSize: Theme.textXs
                        font.bold: dropPill.isTarget || dropPill.isSameWs
                        color: dropPill.isTarget ? Theme.accent : (dropPill.isSameWs ? Theme.accent : Theme.fg)
                    }
                }
            }
        }
    }

    // ── Colonne superposée à droite : fenêtres minimisées ─────────────────
    Rectangle {
        id: minimizedDrawer
        visible: root.showMinimized
        anchors.right: parent.right
        anchors.top: filterPill.bottom
        anchors.bottom: minimizedToggleBtn.top
        anchors.rightMargin: 28
        anchors.topMargin: 20
        anchors.bottomMargin: 16
        width: Math.min(300, Math.max(240, parent.width * 0.22))
        radius: Math.max(12, Math.round(Theme.globalRadius * 0.85))
        color: Qt.alpha(Theme.bg, 0.84)
        border.width: 1
        border.color: Qt.alpha(Theme.accent, 0.40)
        z: 25

        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            anchors.fill: parent
            anchors.margins: 12
            spacing: 10

            RowLayout {
                Layout.fillWidth: true
                spacing: 8

                Icon {
                    glyph: "visibility"
                    size: Theme.iconSm
                    color: Theme.accent
                }

                Text {
                    Layout.fillWidth: true
                    text: "Fenêtres minimisées (" + root.minimizedClients.length + ")"
                    font.family: Theme.fontUi
                    font.pixelSize: Theme.textXs
                    font.bold: true
                    color: Theme.fg
                    elide: Text.ElideRight
                }
            }

            Text {
                visible: root.minimizedClients.length === 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                horizontalAlignment: Text.AlignHCenter
                verticalAlignment: Text.AlignVCenter
                text: "Aucune fenêtre minimisée"
                font.family: Theme.fontUi
                font.pixelSize: Theme.textXs
                color: Qt.alpha(Theme.fg, 0.55)
            }

            Flickable {
                visible: root.minimizedClients.length > 0
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                contentWidth: width
                contentHeight: minCol.implicitHeight
                boundsBehavior: Flickable.StopAtBounds

                Column {
                    id: minCol
                    width: parent.width
                    spacing: 10

                    Repeater {
                        model: root.minimizedClients

                        delegate: Rectangle {
                            id: minCard
                            required property var modelData
                            readonly property var waylandToplevel: root.findWaylandToplevel(modelData.address)
                            readonly property bool isBeingDragged: root.draggedClient !== null && root.draggedClient.address === modelData.address
                            width: minCol.width
                            height: 170
                            opacity: isBeingDragged ? 0.35 : 1.0
                            radius: Math.max(10, Math.round(Theme.globalRadius * 0.7))
                            color: minCardMa.containsMouse
                                ? Qt.alpha(Theme.accent, 0.16)
                                : Qt.alpha(Theme.surfaceVariant, 0.42)
                            border.width: 1
                            border.color: minCardMa.containsMouse
                                ? Theme.accent
                                : Qt.alpha(Theme.fg, 0.12)

                            Behavior on color { ColorAnimation { duration: 110 } }

                            MouseArea {
                                id: minCardMa
                                anchors.fill: parent
                                hoverEnabled: true
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                cursorShape: minCard.isBeingDragged ? Qt.ClosedHandCursor : Qt.PointingHandCursor
                                property real pressX: 0
                                property real pressY: 0
                                property bool dragging: false
                                property bool suppressClick: false

                                onPressed: mouse => {
                                    pressX = mouse.x
                                    pressY = mouse.y
                                    dragging = false
                                    suppressClick = false
                                }
                                onPositionChanged: mouse => {
                                    if (!(pressed && (mouse.buttons & Qt.LeftButton))) return
                                    const dx = mouse.x - pressX
                                    const dy = mouse.y - pressY
                                    if (!dragging && (dx * dx + dy * dy) > 100) {
                                        dragging = true
                                        suppressClick = true
                                        root.draggedClient = minCard.modelData
                                        root.dragGhostW = 220
                                        root.dragGhostH = 140
                                    }
                                    if (dragging) {
                                        const pt = minCardMa.mapToItem(root, mouse.x, mouse.y)
                                        root.dragGhostX = pt.x - root.dragGhostW / 2
                                        root.dragGhostY = pt.y - root.dragGhostH / 2
                                        root.updateDropHover(pt.x, pt.y)
                                    }
                                }
                                onReleased: {
                                    if (dragging) {
                                        if (root.draggedClient !== null && root.hoveredDropWs !== null) {
                                            root.moveWindowToWorkspace(root.draggedClient, root.hoveredDropWs)
                                        }
                                        dragging = false
                                        root.draggedClient = null
                                        root.hoveredDropWs = null
                                    }
                                }
                                onCanceled: {
                                    dragging = false
                                    root.draggedClient = null
                                    root.hoveredDropWs = null
                                }
                                onClicked: mouse => {
                                    if (suppressClick) {
                                        suppressClick = false
                                        return
                                    }
                                    if (mouse.button === Qt.MiddleButton) {
                                        root.closeWindow(minCard.modelData)
                                    } else {
                                        root.focusWindow(minCard.modelData)
                                    }
                                }
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: 8
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: 6

                                    Text {
                                        Layout.fillWidth: true
                                        text: String(minCard.modelData["class"] || minCard.modelData.initialClass || "Application")
                                        font.family: Theme.fontUi
                                        font.pixelSize: Theme.textXs
                                        font.weight: Font.Bold
                                        color: Theme.accent
                                        elide: Text.ElideRight
                                    }

                                    Rectangle {
                                        Layout.preferredWidth: TabletMode.active ? 32 : 20
                                        Layout.preferredHeight: TabletMode.active ? 32 : 20
                                        radius: 6
                                        color: minCloseMa.containsMouse ? Qt.alpha(Theme.error, 0.25) : "transparent"

                                        Text {
                                            anchors.centerIn: parent
                                            text: "✕"
                                            font.pixelSize: 10
                                            font.weight: Font.Bold
                                            color: minCloseMa.containsMouse ? Theme.error : Qt.alpha(Theme.fg, 0.65)
                                        }

                                        MouseArea {
                                            id: minCloseMa
                                            anchors.fill: parent
                                            hoverEnabled: true
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.closeWindow(minCard.modelData)
                                        }
                                    }
                                }

                                Rectangle {
                                    id: minThumbBox
                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    radius: 8
                                    clip: true
                                    color: Qt.alpha(Theme.bg, 0.55)
                                    border.width: 1
                                    border.color: Qt.alpha(Theme.fg, 0.08)

                                    ScreencopyView {
                                        id: minThumbView
                                        anchors.centerIn: parent
                                        readonly property real maxW: Math.max(1, minThumbBox.width - 4)
                                        readonly property real maxH: Math.max(1, minThumbBox.height - 4)
                                        readonly property bool hasDim: hasContent && sourceSize.width > 0 && sourceSize.height > 0
                                        width: hasDim ? Math.min(maxW, maxH * sourceSize.width / sourceSize.height) : maxW
                                        height: hasDim ? Math.min(maxH, maxW * sourceSize.height / sourceSize.width) : maxH
                                        captureSource: minCard.waylandToplevel
                                        live: true
                                        paintCursor: false
                                        constraintSize: Qt.size(Math.max(1, minThumbBox.width), Math.max(1, minThumbBox.height))
                                        visible: captureSource !== null && hasContent
                                    }

                                    Icon {
                                        visible: !minThumbView.visible
                                        anchors.centerIn: parent
                                        glyph: "widgets"
                                        size: 26
                                        color: Qt.alpha(Theme.fg, 0.28)
                                    }
                                }

                                Text {
                                    Layout.fillWidth: true
                                    text: String(minCard.modelData.title || "")
                                    font.family: Theme.fontUi
                                    font.pixelSize: Theme.text2xs
                                    color: Qt.alpha(Theme.fg, 0.85)
                                    elide: Text.ElideRight
                                }
                            }
                        }
                    }
                }
            }
        }
    }

    // ── Bouton en bas à droite : afficher / masquer les fenêtres minimisées
    Rectangle {
        id: minimizedToggleBtn
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.rightMargin: 28
        anchors.bottomMargin: 24
        width: minToggleRow.implicitWidth + 24
        height: TabletMode.active ? 54 : 44
        radius: Theme.globalRadius > 0 ? Math.min(Theme.globalRadius, 14) : 0
        color: root.showMinimized
            ? Qt.alpha(Theme.accent, minToggleMa.containsMouse ? 0.30 : 0.22)
            : Qt.alpha(Theme.bg, minToggleMa.containsMouse ? 0.72 : 0.52)
        border.width: root.showMinimized ? 1.5 : 1
        border.color: root.showMinimized ? Theme.accent : Qt.alpha(Theme.fg, 0.14)
        z: 15

        Behavior on color { ColorAnimation { duration: 120 } }
        Behavior on border.color { ColorAnimation { duration: 120 } }

        Row {
            id: minToggleRow
            anchors.centerIn: parent
            spacing: 8

            Icon {
                glyph: root.showMinimized ? "visibility" : "visibility_off"
                size: Theme.iconSm
                color: root.showMinimized ? Theme.accent : Qt.alpha(Theme.fg, 0.78)
                anchors.verticalCenter: parent.verticalCenter
            }

            Text {
                text: "Minimisées (" + root.minimizedCount + ")"
                font.family: Theme.fontUi
                font.pixelSize: Theme.textXs
                font.bold: root.showMinimized
                color: root.showMinimized ? Theme.accent : Theme.fg
                anchors.verticalCenter: parent.verticalCenter
            }
        }

        MouseArea {
            id: minToggleMa
            anchors.fill: parent
            hoverEnabled: true
            cursorShape: Qt.PointingHandCursor
            onClicked: root.showMinimized = !root.showMinimized
        }
    }

    // ── Vignette flottante pendant le glisser-déposer ─────────────────────
    Rectangle {
        id: dragGhost
        visible: root.draggedClient !== null
        x: root.dragGhostX
        y: root.dragGhostY
        width: root.dragGhostW
        height: root.dragGhostH
        radius: Math.max(10, Math.round(Theme.globalRadius * 0.75))
        color: Qt.alpha(Theme.bg, 0.82)
        border.width: 2
        border.color: root.hoveredDropWs !== null ? Theme.accent : Qt.alpha(Theme.accent, 0.65)
        z: 100

        Column {
            anchors.centerIn: parent
            width: parent.width - 20
            spacing: 6

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.draggedClient ? String(root.draggedClient["class"] || root.draggedClient.initialClass || "Fenêtre") : ""
                font.family: Theme.fontUi
                font.pixelSize: Theme.textSm
                font.bold: true
                color: Theme.accent
                elide: Text.ElideRight
            }

            Text {
                width: parent.width
                horizontalAlignment: Text.AlignHCenter
                text: root.hoveredDropWs !== null
                    ? ("Déposer → " + (typeof root.hoveredDropWs === "number" ? ("Bureau " + root.hoveredDropWs) : "Scratchpad"))
                    : (root.draggedClient ? String(root.draggedClient.title || "") : "")
                font.family: Theme.fontUi
                font.pixelSize: Theme.textXs
                color: Theme.fg
                elide: Text.ElideRight
            }
        }
    }
}
