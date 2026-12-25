import QtQuick
import qs.core
import qs.ui
import qs.services

// Строка сочетания: действие и клавиши. Щелчок раскрывает место, где ловится новое.
Item {
    id: root
    property string rid: ""
    property bool open: false
    property bool match: true       // подходит под поиск
    readonly property var b: Binds.rows[rid] ?? null
    readonly property bool can: Binds.ready && !!b && !b.fixed
    signal toggled()
    width: parent ? parent.width : 600
    height: (46 + body.implicitHeight * Math.max(0, k.value)) * m.value
    opacity: m.value; visible: m.value > 0.01; clip: k.running || m.running
    Spring { id: k; to: root.open ? 1 : 0; eps: 0.002; onRunningChanged: if (!running && root.open) root.seek() }
    Spring { id: m; to: root.match ? 1 : 0; kind: Motion.gentle; eps: 0.002; Component.onCompleted: jump(root.match ? 1 : 0) }
    // Раскрытая внизу страницы строка не должна прятаться за краем
    function seek() { let p = root.parent; while (p && !(p instanceof Scroller)) p = p.parent; if (p) (p as Scroller).reveal(root, 40); }

    TactileSurface {
        id: head
        width: parent.width; height: 46; radius: Theme.radiusM; depth: 0.5
        color: root.open ? Theme.raised : Theme.clear; hoverColor: root.can ? Theme.raised : Theme.clear; interactive: root.can
        onClicked: root.toggled()
        Behavior on color { ColorAnimation { duration: Motion.ms(Motion.fastMs) } }
        Txt { x: Theme.m; width: parent.width - keys.width - Theme.m * 3 - back.width; anchors.verticalCenter: parent.verticalCenter; text: root.b?.what ?? ""; dim: !root.can }
        KeyCaps { id: keys; anchors.right: parent.right; anchors.rightMargin: Theme.m; anchors.verticalCenter: parent.verticalCenter; caps: root.b?.caps ?? []; hot: root.b?.clash ?? false; empty: L.t("без клавиш"); opacity: root.can ? 1 : 0.6 }
    }
    Btn {
        id: back
        icon: "undo"; look: "ghost"; size: 30
        x: root.width - keys.width - Theme.m - width - Theme.s; y: 8
        scale: root.can && root.b.mine ? 1 : 0; visible: scale > 0.01; onClicked: Binds.restore(root.rid)
        Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } }
    }
    Loader {
        id: body
        x: Theme.s; y: 46 + Theme.xs; width: parent.width - Theme.s * 2; active: k.value > 0.002; opacity: Math.min(1, Math.max(0, k.value))
        sourceComponent: KeyCatch { rid: root.rid; onDone: if (root.open) root.toggled() }
    }
}
