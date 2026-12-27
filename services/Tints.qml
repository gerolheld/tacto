pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core
import "../core/tint.js" as Tint

// Цвет стекла: выбор, свои цвета, пипетка и цвет с обоев.
Singleton {
    id: root
    readonly property string now: Settings.v.look_glass
    readonly property var bases: Tint.bases
    readonly property var saved: Settings.v.look_glassSaved
    readonly property bool own: now.startsWith("#")
    // Куда вернёт «вернуть базовый»: последний готовый цвет, кто бы его ни поставил, и после перезапуска тоже
    readonly property string base: own ? Settings.v.look_glassBase : now
    onNowChanged: _keepBase()
    Component.onCompleted: _keepBase()
    function _keepBase() { if (!now.startsWith("#") && !Settings.previewing && Settings.v.look_glassBase !== now) Settings.set("look.glassBase", now); }
    property string note: ""
    readonly property string wallFile: Settings.v.wall_kind === "engine" ? Settings.v.wall_engineId : Settings.v.wall_kind === "image" ? Env.expand(Settings.v.wall_path) : ""

    function spec(id) { return Tint.spec(id); }
    function hsl(c) { return Tint.hsl(c); }
    function fromHsl(h, s, l) { return Tint.fromHsl(h, s, l); }
    // Выбрали цвет стекла: акцент снова берётся из него
    function set(id) {
        Settings.set("look.glass", id);
        if (Settings.v.look_accent !== "") Settings.set("look.accent", "");
    }
    function code(t) { if (!/^#?[0-9a-fA-F]{6}$/.test(t)) return false; set("#" + t.replace("#", "").toUpperCase()); return true; }
    function keep() { if (own && !saved.includes(now)) Settings.set("look.glassSaved", saved.concat([now])); }
    function drop(c) { Settings.set("look.glassSaved", saved.filter(x => x !== c)); if (now === c) set(base); }
    // Кому отдать найденный цвет. Без хозяина он становится цветом стекла
    property var _to: null
    function _got(c) { if (_to) _to(c.toUpperCase()); else code(c); }
    function eye(to) { _to = to ?? null; note = ""; dropper.running = true; }
    function fromWall(to) { _to = to ?? null; if (!wallFile) { note = Settings.v.wall_kind === "dots" ? L.t("У точечных обоев своего цвета нет") : L.t("Фоны tacto сами берут цвет из темы. Свой цвет есть у картинки и живых обоев"); return; } note = ""; wall.running = true; }

    Process {
        id: dropper
        command: ["hyprpicker", "--no-fancy", "--format=hex"]
        stdout: StdioCollector { onStreamFinished: { const m = text.match(/#[0-9a-fA-F]{6}/); if (m) root._got(m[0]); } }
    }
    // У обоев из мастерской берём картинку предпросмотра. Из восьми главных цветов выбираем самый заметный из насыщенных
    Process {
        id: wall
        command: ["sh", "-c", "f=\"$0\"; if [ -d \"$f\" ]; then for n in preview.jpg preview.png preview.gif; do [ -f \"$f/$n\" ] && { f=\"$f/$n\"; break; }; done; fi; magick \"$f[0]\" -resize '96x96!' -colors 8 -depth 8 -format '%c' histogram:info:-", root.wallFile]
        stdout: StdioCollector {
            onStreamFinished: {
                let best = "", top = 0;
                text.split("\n").forEach(l => { const m = l.match(/^\s*(\d+):.*(#[0-9a-fA-F]{6})/); if (!m) return; const q = Tint.hsl(m[2]), w = Number(m[1]) * (0.04 + q.s) * (q.l > 0.1 && q.l < 0.85 ? 1 : 0.15); if (w > top) { top = w; best = m[2]; } });
                if (best) root._got(best); else root.note = L.t("Не получилось взять цвет с обоев");
            }
        }
    }
}
