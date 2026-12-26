pragma Singleton
import QtQuick
import Quickshell

// Звуки нажатий. Файлы набора загружаются заранее, в играх и при «не беспокоить» молчат.
Singleton {
    id: root
    readonly property bool allowed: Settings.v.sfx_on && Perf.sounds === "yes" && !Settings.v.notif_dnd
    readonly property var sets: ["dot", "glass", "water", "ceramic", "mech", "clay"]
    readonly property string set: { const s = Settings.v.sfx_set === "auto" ? Style.data.sounds : Settings.v.sfx_set; return sets.includes(s) ? s : "dot"; }
    readonly property var groups: ({ press: "sfx_taps", release: "sfx_taps", on: "sfx_taps", off: "sfx_taps", tick: "sfx_ticks", hover: "sfx_hover", open: "sfx_panels", close: "sfx_panels", notify: "sfx_notify" })
    property int played: 0
    property string last: ""
    property real when: 0
    property real _tickAt: 0
    property int _n: 0
    function wake() {}               // первое обращение создаёт службу и грузит звуки, это 0,1 с: делаем вскоре после старта, а не на первом щелчке

    // name: что случилось. v: 0..1, где стоит ползунок, от этого высота тона. at: элемент, звук слегка смещается в его сторону
    function play(name, v, at) {
        if (!allowed || !name) return;
        const g = groups[name]; if (g && !Settings.v[g]) return;
        let f = 1;
        if (name === "tick") {
            const now = Date.now(), gap = now - _tickAt; if (gap < 22) return; _tickAt = now;
            f = gap > 140 ? 0.85 : 1 - 0.45 * (1 - (gap - 22) / 118);       // частая дробь тише, иначе это пулемёт
        }
        played++; last = name; when = Date.now(); _n++;
        if (pool.item) pool.item.play(_file(name, v, at), f * (0.9 + Math.random() * 0.1));
    }
    function _file(name, v, at) {
        if (name === "tick") return "tick" + (v === undefined ? 3 + _n % 3 : Math.round(Math.max(0, Math.min(1, v)) * 8));
        if (name !== "press" && name !== "release") return name;
        return name + "_" + _side(at) + _n % 3;
    }
    function _side(at) {
        const w = at?.Window?.window ?? null; if (!w || !w.width) return "c";
        const x = at.mapToItem(null, at.width / 2, 0).x / w.width; return x < 0.3 ? "l" : x > 0.7 ? "r" : "c";
    }
    LazyLoader { id: pool; activeAsync: Settings.v.sfx_on; SfxPool { set: root.set } }

    // «Послушать»: короткая сценка любым набором, даже если звуки выключены
    property string sample: ""
    property int _at: -1
    readonly property var scene: [["press_c0", 260], ["release_c0", 110], ["tick0", 260], ["tick2", 70], ["tick4", 70], ["tick6", 70], ["tick8", 70], ["on", 260], ["notify", 420]]
    signal beat(string set)          // карточка набора вздрагивает в такт
    function listen(set) { sample = ""; sample = set; _at = -1; seq.interval = 90; seq.restart(); }
    LazyLoader { id: demo; active: root.sample !== ""; SfxPool { set: root.sample } }
    Timer {
        id: seq
        onTriggered: {
            if (!root.sample) return;
            if (!demo.item?.ready) { interval = 30; restart(); return; }
            root._at++; if (root._at >= root.scene.length) { root.sample = ""; return; }
            demo.item.play(root.scene[root._at][0], 1); root.beat(root.sample);
            interval = root._at + 1 < root.scene.length ? root.scene[root._at + 1][1] : 900; restart();
        }
    }
}
