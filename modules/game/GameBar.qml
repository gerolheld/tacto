import QtQuick
import Quickshell
import qs.core
import qs.ui
import qs.services

// Игровой оверлей: капсула сверху и четыре карточки по углам, середина экрана свободна.
Overlay {
    id: root
    name: "game"; shade: Settings.v.game_shade
    // Пока оверлей на экране, его анимации идут и на паузе в игре (Perf.guest), потом снова тишина
    Timer { running: Perf.guest && !root.open; interval: Motion.ms(900) + 60; onTriggered: Perf.guest = false }
    Component.onCompleted: Binds.refresh()
    content: Component {
        Item {
            id: page
            // Части появляются по очереди и так же уходят: всё от одной пружины, поэтому прервать можно в любой миг
            function at(i) { const d = Motion.brief ? 0 : 0.07 * i; return Math.max(0, (root.k - d) / (1 - d)); }
            CrossMark { anchors.centerIn: parent; visible: opacity > 0.01; opacity: Settings.v.cross_on ? Math.max(0, Math.min(1, root.k)) : 0; Behavior on opacity { enabled: root.k > 0.99; NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
            component Top: Card {
                id: top
                property real k: 1
                anchors.horizontalCenter: parent.horizontalCenter; y: Theme.l - (1 - k) * 90; width: row.implicitWidth + Theme.s * 2; height: 54; radius: Theme.pill(54); color: Theme.panel; border.width: Theme.lineW; border.color: Theme.line; opacity: Math.max(0, Math.min(1, k * 1.4))
                SystemClock { id: clock; precision: SystemClock.Minutes }
                MouseArea { anchors.fill: parent; acceptedButtons: Qt.AllButtons }
                Row {
                    id: row
                    x: Theme.s; height: parent.height; spacing: Theme.m
                    Head { anchors.verticalCenter: parent.verticalCenter; leftPadding: Theme.m; title: Qt.formatTime(clock.date, "HH:mm"); font.pixelSize: Theme.tXl }
                    Txt { visible: text !== ""; anchors.verticalCenter: parent.verticalCenter; width: Math.min(260, implicitWidth); text: Games.found?.title ?? ""; dim: true }
                    Btn { anchors.verticalCenter: parent.verticalCenter; icon: Perf.paused ? "game" : "close"; text: Perf.paused ? L.t("В игру") : L.t("Закрыть"); look: "solid"; onClicked: Ctl.close("game") }
                }
            }
            // На узком экране капсуле не хватает места между карточками: верхние встают под неё
            readonly property real w: Math.min(380, (width - Theme.l * 3) / 2)
            readonly property real low: width < w * 2 + cap.width + Theme.l * 2 + Theme.m * 2 ? cap.height + Theme.m : 0
            readonly property real room: height - low - Theme.l * 2 - Theme.m
            Top { id: cap; k: page.at(0) }
            Box { id: a; part: "mix"; k: page.at(0); dx: -240; x: Theme.l; y: Theme.l + page.low; width: page.w; height: Math.min(natural, page.room * 0.56); Behavior on height { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } } }
            Box { part: "cross"; k: page.at(2); dx: -240; x: Theme.l; y: parent.height - height - Theme.l; width: page.w; height: Math.min(natural, page.room - a.height) }
            Box { id: b; part: "pin"; k: page.at(1); dx: 240; x: parent.width - width - Theme.l; y: Theme.l + page.low; width: page.w; height: Math.min(natural, page.room * 0.45); Behavior on height { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutCubic } } }
            Box { part: "clip"; k: page.at(3); dx: 240; x: parent.width - width - Theme.l; y: parent.height - height - Theme.l; width: page.w; height: Math.min(natural, page.room - b.height) }
        }
    }
}
