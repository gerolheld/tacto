pragma Singleton
import QtQuick
import Quickshell
import "tint.js" as Tint

// Тема: всё, что видно глазами, берётся отсюда. Цвета перетекают при смене стиля и режима.
Singleton {
    id: root
    readonly property var style: Style.data
    readonly property bool dark: Settings.v.look_mode === "dark"
    readonly property var pal: dark ? style.dark : style.light
    property bool settled: false // первые мгновения цвета меняются без перехода
    Timer { running: true; interval: 200; onTriggered: root.settled = true }

    // Всё, что перетекает при смене стиля: цвета и скругления. Один общий переход, его можно прервать.
    // Свой акцент цвета фона сливался бы с ним: сдвигаем светлоту, пока его не станет видно. Обычные цвета не меняются
    readonly property string look_accent_: { const c = Settings.v.look_accent; return !c ? "" : Tint.seen(c, String(Qt.color(pal.base)), dark ? 2.2 : 1.5, dark); }
    readonly property var want: {
        const o = {};
        for (const n in pal) if (pal[n]) o[n] = Qt.color(pal[n]);
        o.coat = style.surface ? 1 : 0;
        o.veil = Qt.color(pal.veil || pal.scrim);
        o.accent = Qt.color(look_accent_ || pal.accent || style.accent); o.inkAccent = Qt.color(Settings.v.look_accent ? Tint.ink(String(o.accent)) : pal.inkAccent || style.inkAccent);      // чернила стиля подобраны к его цвету, своему нужны свои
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
        if (settled && Motion.on) { _k = 0; flow.start(); } else _k = 1;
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
    readonly property color pitch: "#000000"          // чёрный и ровный серый за отъехавшим столом, от стиля не зависят
    readonly property color slate: dark ? "#242427" : "#a9a9ae"
    readonly property color dotOff: _at("dotOff")
    readonly property color veil: _at("veil")          // вуаль под окном оболочки: на ней бывают подписи
    readonly property color accent: _at("accent")
    // Светлые буквы поверх обложки
    readonly property color pale: inkAccent.hslLightness > 0.6 ? inkAccent : dark ? text : card
    readonly property color inkAccent: _at("inkAccent")
    readonly property string skin: style.surface       // отделка поверхностей: clay
    readonly property real coat: _at("coat")
    readonly property color splitA: _at("splitA")      // вторая пара цветов, ею рисуют живые фоны
    readonly property color splitB: _at("splitB")
    readonly property color warn: accent               // ошибка и «занято»
    readonly property color inkWarn: inkAccent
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
    readonly property bool wet: Settings.v.look_drops && style.round > 0.5 && style.surface === ""      // капли: у «Чертежа» всё прямое, у «Пластилина» свой материал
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
    readonly property string fontNum: style.fonts.num
    readonly property string fontHead: Settings.v.look_dotHeads ? style.fonts.head : style.fonts.ui
    readonly property int thin: style.weight[0]
    readonly property int bold: style.weight[1]
    readonly property real fk: Settings.v.look_fontScale
    readonly property int tXs: Math.round(style.size.xs * fk)
    readonly property int tS: Math.round(style.size.s * fk)
    readonly property int tM: Math.round(style.size.m * fk)
    readonly property int tL: Math.round(style.size.l * fk)
    readonly property int tXl: Math.round(style.size.xl * fk)
    readonly property int tXxl: Math.round(style.size.xxl * fk)

    // Стиль может подменить элемент своим файлом: components: { "Toggle": "Toggle.qml" }
    function component(name) { const f = style.components[name]; return f && style.dir ? Qt.resolvedUrl(style.dir + "/" + f) : ""; }

    // Шрифты отдельных стилей грузятся, только когда нужны
    // У переменных шрифтов толщину задаёт ось wght: обычный font.weight Qt для них только подрисовывает. Поэтому в текст идут обе величины
    readonly property var _varied: ["Nunito"]
    function axes(family, w) { return _varied.includes(family) ? { wght: w } : {}; }
    function heft(family, w) { return _varied.includes(family) ? Font.Normal : w; }
    property var _fonts: []
    function _need() { const l = _varied.filter(n => _fonts.includes(n) || Object.values(style.fonts).includes(n)); if (l.length !== _fonts.length) _fonts = l; }
    onStyleChanged: _need()
    Component.onCompleted: _need()
    Instantiator { model: root._fonts; FontLoader { required property string modelData; source: Env.asset("fonts/" + modelData + ".ttf") } }
    FontLoader { source: Env.asset("fonts/Geist.ttf") }
    FontLoader { source: Env.asset("fonts/GeistMono.ttf") }
    FontLoader { source: Env.asset("fonts/Doto.ttf") }
    FontLoader { source: Env.asset("fonts/MatrixSansPrint-Regular.ttf") }
    FontLoader { source: Env.asset("fonts/MatrixSans-Regular.ttf") }
    FontLoader { source: Env.asset("fonts/MatrixSansScreen-Regular.ttf") }
}
