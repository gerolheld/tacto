pragma Singleton
import QtQuick
import Quickshell
import "tint.js" as Tint

// Тема: всё, что видно глазами, берётся отсюда. Цвета перетекают при смене стиля и режима.
Singleton {
    id: root
    readonly property var style: Style.data
    readonly property bool dark: Settings.v.look_mode === "dark"
    // У стекла цвет выбирается отдельно от стиля
    readonly property var glassTint: style.glass.on ? Tint.make(Settings.v.look_glass, dark, dark ? style.dark : style.light) : null
    readonly property var glitchTint: style.glitch.on ? Tint.split(Settings.v.look_glitchPal, dark, dark ? style.dark : style.light) : null
    readonly property var tint: glassTint ?? glitchTint
    readonly property var pal: tint ? tint.pal : dark ? style.dark : style.light
    property bool dragging: false // цвет ведут пальцем: меняется сразу, без перехода
    property bool settled: false // первые мгновения цвета меняются без перехода
    Timer { running: true; interval: 200; onTriggered: root.settled = true }

    // Стекло прозрачно, только пока за ним есть размытие. Без него (выключено или экономный профиль) оно матовое и плотное
    readonly property bool frosted: style.glass.on && Settings.v.win_blur && Perf.winFx !== "none"

    // Всё, что перетекает при смене стиля: цвета и скругления. Один общий переход, его можно прервать.
    readonly property var want: {
        const o = {};
        for (const n in pal) o[n] = Qt.color(pal[n]);
        // Плотность стекла одним ползунком. Ниже порога не пускаем: под текстом должно оставаться достаточно стекла
        if (style.glass.on) for (const n of ["bar", "panel", "card", "raised", "control"]) o[n] = Qt.rgba(o[n].r, o[n].g, o[n].b, frosted ? Math.max(0.72, Math.min(0.96, o[n].a * Settings.v.look_glassDensity)) : Math.max(o[n].a, 0.95));
        o.glass = style.glass.on ? 1 : 0; o.glitch = style.glitch.on && Settings.v.look_glitch ? Math.min(1.5, Settings.v.look_glitchPower) : 0;
        o.accent = Qt.color(Settings.v.look_accent || (tint ? tint.accent : style.accent)); o.inkAccent = Qt.color(tint ? Tint.ink(String(o.accent)) : style.inkAccent);
        // Свой акцент горит и на включённом, и на ползунках
        if (glassTint && Settings.v.look_accent) { o.solid = o.accent; o.inkSolid = o.inkAccent; }
        o.warn = tint ? Qt.color(tint.warn) : o.accent; o.inkWarn = tint ? Qt.color(Tint.ink(tint.warn)) : o.inkAccent;
        const q = Settings.v.look_radius, r = style.radius;
        o.radiusS = r.s * q; o.radiusM = r.m * q; o.radiusL = r.l * q; o.radiusXl = r.xl * q; o.round = style.round * Math.min(1, q + 0.2);
        return o;
    }
    property var _from: want
    property var _to: want
    property real _k: 1
    onWantChanged: {
        const cur = {};
        for (const n in want) cur[n] = _at(n);
        flow.stop();
        _from = cur; _to = want;
        if (settled && Motion.on && !dragging) { _k = 0; flow.start(); } else _k = 1;
    }
    NumberAnimation { id: flow; target: root; property: "_k"; from: 0; to: 1; duration: Motion.ms(Motion.slowMs); easing.type: Easing.InOutQuad }
    function _at(n) {
        const a = _from[n], b = _to[n];
        return _k >= 1 ? b : typeof b === "number" ? a + (b - a) * _k : Qt.rgba(a.r + (b.r - a.r) * _k, a.g + (b.g - a.g) * _k, a.b + (b.b - a.b) * _k, a.a + (b.a - a.a) * _k);
    }
    readonly property color base: _at("base")
    readonly property color bar: _at("bar")
    readonly property color panel: _at("panel")
    readonly property color card: _at("card")
    readonly property color raised: _at("raised")
    readonly property color control: _at("control")
    readonly property color line: _at("line")
    readonly property color text: _at("text")
    readonly property color text2: _at("text2")
    readonly property color text3: _at("text3")
    readonly property color solid: _at("solid")
    readonly property color inkSolid: _at("inkSolid")
    readonly property color scrim: _at("scrim")
    readonly property color dotOff: _at("dotOff")
    readonly property color accent: _at("accent")
    readonly property color inkAccent: _at("inkAccent")
    readonly property color rim: _at("rim")
    readonly property color glint: _at("glint")
    readonly property real glass: _at("glass")
    readonly property real glitch: _at("glitch")
    readonly property color splitA: _at("splitA")      // два цвета, на которые расходится картинка
    readonly property color splitB: _at("splitB")
    readonly property color warn: _at("warn")          // ошибка и «занято»
    readonly property color inkWarn: _at("inkWarn")
    readonly property color clear: "transparent"

    function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, c.a * a); }
    function mix(a, b, k) { if (a.a === 0) return alpha(b, k); return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, a.a + (b.a - a.a) * k); }

    // Форма
    readonly property real radiusS: _at("radiusS")
    readonly property real radiusM: _at("radiusM")
    readonly property real radiusL: _at("radiusL")
    readonly property real radiusXl: _at("radiusXl")
    readonly property real round: _at("round")
    // Скругление капсулы или круга с высотой h
    readonly property bool wet: Settings.v.look_drops && style.round > 0.5 && !style.glitch.on      // капли: у «Чертежа» всё прямое, у «Глитча» разрезы
    function pill(h) { return h / 2 * round + Math.min(radiusS * 0.5, h / 2) * (1 - round); }

    readonly property int xs: style.space.xs
    readonly property int s: style.space.s
    readonly property int m: style.space.m
    readonly property int l: style.space.l
    readonly property int xl: style.space.xl
    readonly property real lineW: style.line
    readonly property real focusW: style.focusLine
    readonly property bool hardware: style.hardware && Settings.v.look_hardware
    readonly property real iconStroke: style.icons.stroke
    readonly property bool iconAccent: style.icons.accent
    readonly property var dots: style.dots
    readonly property bool caps: style.caps

    // Шрифты
    readonly property string fontUi: style.fonts.ui
    readonly property string fontMono: style.fonts.mono
    readonly property string fontDot: style.fonts.dot
    readonly property string fontHead: Settings.v.look_dotHeads ? style.fonts.head : style.fonts.ui
    readonly property real fk: Settings.v.look_fontScale
    readonly property int tXs: Math.round(style.size.xs * fk)
    readonly property int tS: Math.round(style.size.s * fk)
    readonly property int tM: Math.round(style.size.m * fk)
    readonly property int tL: Math.round(style.size.l * fk)
    readonly property int tXl: Math.round(style.size.xl * fk)
    readonly property int tXxl: Math.round(style.size.xxl * fk)

    // Стиль может подменить элемент своим файлом: components: { "Toggle": "Toggle.qml" }
    function component(name) { const f = style.components[name]; return f && style.dir ? Qt.resolvedUrl(style.dir + "/" + f) : ""; }

    FontLoader { source: Env.asset("fonts/Geist.ttf") }
    FontLoader { source: Env.asset("fonts/GeistMono.ttf") }
    FontLoader { source: Env.asset("fonts/Doto.ttf") }
    FontLoader { source: Env.asset("fonts/MatrixSansPrint-Regular.ttf") }
    FontLoader { source: Env.asset("fonts/MatrixSans-Regular.ttf") }
    FontLoader { source: Env.asset("fonts/MatrixSansScreen-Regular.ttf") }
}
