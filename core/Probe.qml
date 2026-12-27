pragma Singleton
import QtQuick
import Quickshell

// Щуп для проверок: что и где нарисовано в окне. Работает только в песочнице, на живом столе ничего не помнит.
Singleton {
    id: root
    property var roots: ({})
    function add(name, item) { if (Env.sandbox) roots[name] = item; }
    // Всё видимое: надписи (сколько строк, обрезана ли) и детали с именем. kind: начало имени типа, пусто значит надписи
    function dump(name, kind) {
        if (name === "theme") return JSON.stringify({ accent: String(Theme.accent), base: String(Theme.base), dark: Theme.dark });
        const top = roots[name], out = []; if (!top) return "null";
        const go = (it, op) => {
            if (!it || !it.visible || op * it.opacity < 0.02) return; const o = op * it.opacity, cls = String(it).split("_QML")[0].split("(")[0], text = typeof it.text === "string" && it.contentWidth !== undefined;
            if (kind ? cls === kind || it.objectName === kind || kind === "focus" && it.activeFocus : text && it.text) {
                const p = it.mapToItem(top, 0, 0), q = it.mapToItem(top, it.width, it.height), r = { cls: cls, x: p.x, y: p.y, w: q.x - p.x, h: q.y - p.y, o: o, focus: it.activeFocus, name: it.objectName };
                if (text) { r.t = it.text; r.lines = it.lineCount ?? 1; r.cut = it.truncated ?? false; r.dots = r.cut && it.elide !== Text.ElideNone; r.cw = it.contentWidth; r.color = String(it.color); }
                if (it.value !== undefined && typeof it.value !== "object") r.value = it.value;
                out.push(r);
            }
            for (const c of it.children) go(c, o);
        };
        try { go(top, 1); } catch (e) { return "null"; }
        return JSON.stringify(out);
    }
}
