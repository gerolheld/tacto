pragma Singleton
import QtQuick
import Quickshell
import qs.core
import "../core/tint.js" as Tint

// Палитра «Глитча»: готовые наборы и свои. Свой набор это три краски: слева, справа и оттенок фона.
Singleton {
    id: root
    readonly property string now: Settings.v.look_glitchPal
    readonly property var pairs: Tint.pairs
    readonly property var saved: Settings.v.look_glitchSaved
    readonly property bool own: now.startsWith("#")
    readonly property var cur: Tint.pair(now)
    readonly property string base: own ? Settings.v.look_glitchBase : now     // куда вернёт «вернуть базовый»
    onNowChanged: _keepBase()
    Component.onCompleted: _keepBase()
    function _keepBase() { if (!now.startsWith("#") && !Settings.previewing && Settings.v.look_glitchBase !== now) Settings.set("look.glitchBase", now); }

    function pair(id) { return Tint.pair(id); }
    // Выбрали палитру: акцент снова берётся из неё
    function set(id) {
        Settings.set("look.glitchPal", id);
        if (Settings.v.look_accent !== "") Settings.set("look.accent", "");
    }
    // Меняется одна краска, остальные прежние. which: a, b или base
    function put(which, c) { const p = { a: cur.a, b: cur.b, base: cur.base }; p[which] = c.toUpperCase(); set([p.a, p.b, p.base].join(" ")); }
    function code(which, t) { if (!/^#?[0-9a-fA-F]{6}$/.test(t)) return false; put(which, "#" + t.replace("#", "")); return true; }
    function flip() { set([cur.b, cur.a, cur.base].join(" ")); }
    function keep() { if (own && !saved.includes(now)) Settings.set("look.glitchSaved", saved.concat([now])); }
    function drop(id) { Settings.set("look.glitchSaved", saved.filter(x => x !== id)); if (now === id) set(base); }
}
