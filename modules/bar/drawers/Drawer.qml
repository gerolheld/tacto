import QtQuick
import QtQuick.Shapes
import QtQuick.Effects
import qs.core
import qs.ui
import qs.services

// Один ящик. В покое это язычок у края, под курсором он выезжает и показывает одну вещь.
// Сбоку ящик длинный и выходит целиком. Сверху и снизу выходит язычок, а под ним раскрывается коробка с подробностями.
Item {
    id: it
    required property string modelData
    required property int index
    property var bar
    readonly property string mid: modelData
    readonly property var spec: bar.marks.find(m => m.id === mid) ?? null
    readonly property bool desk: mid[0] !== "@"
    readonly property string part: desk ? "desks" : mid.slice(1)
    readonly property real t: bar.t
    readonly property bool vert: bar.vert
    readonly property bool far: bar.far
    readonly property bool hot: bar.hot === mid && !!spec
    readonly property bool on: desk && Spaces.current === mid
    readonly property int wins: desk ? Spaces.wins(mid).length : 0
    readonly property bool alert: desk ? Spaces.urgent(mid) : part === "status" && bar.news
    readonly property bool lifted: bar.heldPart === part
    // Соседние столы чуть подаются следом, как клавиши
    readonly property int gap: { if (!desk || !bar.open || bar.spot?.part !== "desks") return 9; return Math.abs(Spaces.keys.indexOf(mid) - Spaces.keys.indexOf(bar.hot)); }
    readonly property real calm: !desk || on ? t : wins || bar.edit ? Math.round(t / 2) : 6
    readonly property real rest: calm + (gap === 1 ? 9 : gap === 2 ? 3 : 0) + (alert ? 12 : 0)
    readonly property bool told: hot && bar.told
    readonly property real full: t + 8 + (vert && told ? read.implicitWidth + Theme.xs : 0) + bar.tug * 0.35
    property bool was: false
    onHotChanged: { if (hot) { was = true; bar.slab = slab; } else if (over.hovered) bar.over = 0; }
    onSpecChanged: if (spec) { if (!live) { py.jump(spec.pos); live = true; } }
    property bool live: false        // уже стоял на панели
    Component.onCompleted: ex.start(0)

    Spring { id: ex; kind: it.hot ? Motion.space : Motion.snap; to: !it.spec ? -4 : it.hot ? it.full - 7 * it.bar.press_ : it.rest; eps: 0.05; onSettled: if (!it.hot) it.was = false }
    Spring { id: py; kind: Motion.snap; to: it.spec?.pos ?? to; eps: 0.05 }
    Spring { id: box; to: it.told && !it.vert ? 1 : 0; eps: 0.004 }
    // Прячется вместе со всеми, но событие и смена стола видны всегда
    readonly property bool loud: alert || bar.moved && desk
    Spring { id: lo; to: it.loud ? 1 : 0; eps: 0.004 }
    readonly property real shown: Math.max(bar.shown(py.value), lo.value)
    readonly property real ext: ex.value * shown
    readonly property real dive: lifted ? Math.max(0, (vert ? far ? bar.width - bar.hold.x : bar.hold.x : far ? bar.height - bar.hold.y : bar.hold.y) - t / 2) : 0        // модуль несут мышью
    readonly property real along: lifted ? (vert ? bar.hold.y : bar.hold.x) + (spec ? spec.pos - bar.laid.at[part] - bar.span(part) / 2 : 0) : py.value

    readonly property real h: part === "clock" ? 58 : desk ? step - 4 : step + 0
    readonly property real step: bar.step
    readonly property real tall: 40      // высота коробки у лежачей панели
    readonly property real boxW: Math.max(h, read.implicitWidth + Theme.s * 2)
    readonly property real bw: h + (boxW - h) * Math.max(0, box.value)
    readonly property real bx: Math.max(8, Math.min(bar.width - bw - 8, along - bw / 2))      // левый край коробки в окне
    readonly property real nx: along - h / 2
    readonly property bool wide: !vert && box.value > 0.01
    readonly property real sx: Math.min(nx, wide ? bx : nx)      // левый край целиком
    readonly property real deep: ext + (vert ? 0 : tall * Math.max(0, box.value))
    visible: (live || !!spec) && ext > 0.3 || lifted
    z: lifted ? 5 : hot ? 3 : was ? 2 : 0

    readonly property color fill: alert ? Theme.warn : on ? Theme.solid : hot || was || !desk ? Theme.bar : wins ? Theme.glass > 0.5 ? Theme.mix(Theme.control, Theme.rim, 0.45) : Theme.text2 : Theme.mix(Theme.control, Theme.text3, 0.6)
    readonly property bool pale: desk && !on && !hot && !was && wins > 0
    readonly property color ink: pale && Theme.glass < 0.5 ? Theme.base : alert ? Theme.inkWarn : on ? Theme.inkSolid : Theme.text
    readonly property color edge: on || alert ? Theme.clear : Theme.line
    property color tint: fill
    Behavior on tint { ColorAnimation { duration: Motion.ms(Motion.normalMs) } }

    Item {
        id: slab
        x: it.vert ? it.far ? it.bar.width - width - it.dive : it.dive : it.sx
        y: it.vert ? it.along - it.h / 2 : it.far ? it.bar.height - height - it.dive : it.dive
        width: it.vert ? Math.max(4, it.deep) : Math.max(it.nx + it.h, it.wide ? it.bx + it.bw : 0) - it.sx
        height: it.vert ? it.h : Math.max(4, it.deep)
        GlitchHost { host: slab; tag: "bar" }
        HoverHandler { id: over; enabled: it.hot; onHoveredChanged: it.bar.over = hovered ? 1 : 0 }
        Rectangle {
            readonly property real r: Math.min(Theme.radiusM, (it.vert ? width : height) / 2, it.h / 2)
            anchors.fill: parent; visible: !it.wide; color: it.tint; border.width: Theme.lineW; border.color: it.edge
            topLeftRadius: it.lifted || it.far ? r : 0; topRightRadius: it.lifted || (it.vert ? !it.far : it.far) ? r : 0; bottomLeftRadius: it.lifted || (it.vert ? it.far : !it.far) ? r : 0; bottomRightRadius: it.lifted || !it.far ? r : 0
            Glass { follow: it.hot }
        }
        Loader { // язычок с коробкой одним контуром, на стыке мягкий внутренний угол
            active: it.wide; anchors.fill: parent
            sourceComponent: Shape {
                id: sh
                preferredRendererType: Shape.CurveRenderer
                readonly property real a: it.nx - slab.x
                readonly property real b: a + it.h
                readonly property real l: it.bx - slab.x
                readonly property real r: l + it.bw
                readonly property real n: it.ext
                readonly property real d: it.deep
                readonly property real sl: Math.max(0, a - l) / 2
                readonly property real sr: Math.max(0, r - b) / 2
                readonly property real round: Math.max(0.1, Math.min(Theme.radiusM, (d - n) / 2 + 4))
                function f(s) { return Math.max(0.01, Math.min(8, s, n)); }
                function c(s) { return Math.max(0.01, Math.min(Theme.radiusM, s, (d - n) / 2)); }
                transform: Scale { yScale: it.far ? -1 : 1; origin.y: sh.height / 2 }
                ShapePath {
                    fillColor: it.tint; strokeColor: Theme.mix(it.edge, Theme.rim, Theme.glass * 0.55); strokeWidth: Theme.lineW; startX: sh.a; startY: -2
                    PathLine { x: sh.a; y: sh.n - sh.f(sh.sl) }
                    PathArc { x: sh.a - sh.f(sh.sl); y: sh.n; radiusX: sh.f(sh.sl); radiusY: radiusX }
                    PathLine { x: sh.l + sh.c(sh.sl); y: sh.n }
                    PathArc { x: sh.l; y: sh.n + sh.c(sh.sl); radiusX: sh.c(sh.sl); radiusY: radiusX; direction: PathArc.Counterclockwise }
                    PathLine { x: sh.l; y: sh.d - sh.round }
                    PathArc { x: sh.l + sh.round; y: sh.d; radiusX: sh.round; radiusY: radiusX; direction: PathArc.Counterclockwise }
                    PathLine { x: sh.r - sh.round; y: sh.d }
                    PathArc { x: sh.r; y: sh.d - sh.round; radiusX: sh.round; radiusY: radiusX; direction: PathArc.Counterclockwise }
                    PathLine { x: sh.r; y: sh.n + sh.c(sh.sr) }
                    PathArc { x: sh.r - sh.c(sh.sr); y: sh.n; radiusX: sh.c(sh.sr); radiusY: radiusX; direction: PathArc.Counterclockwise }
                    PathLine { x: sh.b + sh.f(sh.sr); y: sh.n }
                    PathArc { x: sh.b; y: sh.n - sh.f(sh.sr); radiusX: sh.f(sh.sr); radiusY: radiusX }
                    PathLine { x: sh.b; y: -2 }
                }
            }
        }
        Item { // метка на язычке: стоит у края, поэтому не едет вместе с ящиком
            id: tag
            readonly property real face: Math.min(it.t, Math.max(it.t * 0.5, it.ext))
            x: it.vert ? it.far ? parent.width - width - (it.ext < it.t ? it.ext - it.t : 0) : it.ext < it.t ? it.ext - it.t : 0 : it.nx - slab.x
            y: it.vert ? 0 : it.far ? parent.height - height - (it.ext < it.t ? it.ext - it.t : 0) : it.ext < it.t ? it.ext - it.t : 0
            width: it.vert ? it.t : it.h; height: it.vert ? it.h : it.t
            opacity: !it.desk || it.on ? 1 : Math.max(0, Math.min(1, (it.ext - it.t * 0.62) / 10)); visible: opacity > 0.01
            Loader { active: it.part === "clock"; anchors.centerIn: parent; sourceComponent: Hours { flat: !it.vert; px: Theme.tM; ink2: Theme.text2 } }
            Txt { visible: it.desk; anchors.centerIn: parent; text: it.desk ? Spaces.mark(it.mid) : ""; kind: "mono"; strong: true; font.pixelSize: Theme.tS; color: it.ink }
            readonly property string sign: it.part === "status" ? it.bar.lead : it.part
            Txt { visible: it.part === "status" && tag.sign === "layout"; anchors.centerIn: parent; text: it.bar.layoutCode; kind: "mono"; strong: true; font.pixelSize: Theme.tXs; color: it.ink }
            Icon {
                visible: name !== ""; anchors.centerIn: parent; size: 18; color: it.ink; accent: !it.alert
                name: it.desk || it.part === "clock" ? "" : it.part === "logo" || it.part === "power" ? it.part : it.part === "discord" ? Discord.talking ? Discord.micOff ? "micOff" : "mic" : "" : it.part === "spotify" ? "" : it.bar.signIcon(tag.sign)
                opacity: it.part === "net" && !Net.online ? 0.5 : 1
            }
            Loader { // чужие значки без цвета, цвет приходит под курсором
                active: it.part === "spotify" || it.part === "discord" && !Discord.talking; anchors.centerIn: parent
                layer.enabled: Settings.v.bar_trayMono; layer.effect: MultiEffect { saturation: it.hot ? 0 : -1; Behavior on saturation { NumberAnimation { duration: Motion.ms(Motion.normalMs) } } }
                sourceComponent: it.part === "spotify" ? art : app
                Component { id: art; SpotifyArt { side: 20; round: true; dim: !Spotify.running } }
                Component { id: app; AppIcon { size: 18; cls: "discord"; opacity: Discord.running ? 1 : 0.6 } }
            }
            Rectangle { visible: it.part === "discord"; width: 6; height: 6; radius: Theme.pill(6); color: Theme.accent; x: parent.width / 2 + 6; y: parent.height / 2 - 11; scale: Discord.unread > 0 ? 1 : 0; Behavior on scale { NumberAnimation { duration: Motion.ms(Motion.normalMs); easing.type: Easing.OutBack } } }
        }
        Item { // подробности
            clip: true; visible: it.vert ? it.ext > it.t + 4 : it.wide
            x: it.vert ? it.far ? 1 : it.t : it.bx - slab.x; width: it.vert ? parent.width - it.t - 1 : it.bw
            y: it.vert ? 0 : it.far ? 0 : it.ext; height: it.vert ? parent.height : it.deep - it.ext
            Catch { bar: it.bar; enabled: it.hot && !it.bar.edit; anchors.fill: parent; anchors.leftMargin: it.vert && !it.far ? 6 : 0; anchors.rightMargin: it.vert && it.far ? 6 : 0 }      // у самого края ловит полоса панели
            Readout {
                id: read
                bar: it.bar; kind: it.hot || it.was ? it.part : ""; key: it.mid; h: it.vert ? it.h : it.tall; two: it.vert && it.part === "clock"; ink: it.ink; ink2: Theme.alpha(it.ink, 0.65)
                x: it.vert ? it.far ? parent.width - width - 4 : 4 : (parent.width - width) / 2; y: it.vert ? 0 : it.far ? 0 : parent.height - it.tall
                opacity: it.vert ? 1 : Math.max(0, Math.min(1, box.value * 1.6 - 0.4))
            }
        }
    }
    MouseArea { // в правке модуль берут и несут
        id: grab
        // Берётся за всё своё место, а не только за видимый язычок: иначе в зазорах между столами хваталась вся панель
        readonly property real deep: Math.max(it.t, it.vert ? slab.width : slab.height)
        x: it.vert && it.far ? slab.x + slab.width - deep : slab.x - (it.vert ? 0 : 3); y: !it.vert && it.far ? slab.y + slab.height - deep : slab.y - (it.vert ? 3 : 0); width: it.vert ? deep : slab.width + 6; height: it.vert ? slab.height + 6 : deep; enabled: it.bar.edit; visible: enabled; hoverEnabled: true; preventStealing: true; cursorShape: pressed ? Qt.ClosedHandCursor : Qt.OpenHandCursor;
        onPressed: e => { const q = mapToItem(it.parent, e.x, e.y); it.bar.editor_.lift(it.part, q.x, q.y); }
        onPositionChanged: e => { if (!pressed) return; const q = mapToItem(it.parent, e.x, e.y); it.bar.editor_.carry(q.x, q.y); }
        onReleased: it.bar.editor_.drop()
        onCanceled: it.bar.editor_.cancel()
    }
}
