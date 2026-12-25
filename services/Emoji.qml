pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Эмодзи с русскими названиями и недавние.
Singleton {
    id: root
    property var groups: []
    property var recent: []
    FileView { path: Env.shellDir + "/assets/emoji.json"; onLoaded: try { root.groups = JSON.parse(text()); } catch (e) {} }
    FileView { id: keep; path: Env.stateDir + "/emoji.json"; printErrors: false; onLoaded: try { root.recent = JSON.parse(text()); } catch (e) {} }
    function find(q) {
        q = q.toLowerCase().trim(); const s = [], a = [], b = [];
        groups.forEach(g => g.l.forEach(e => { if (e[1].toLowerCase().startsWith(q)) s.push(e); else if ((" " + e[1].toLowerCase()).includes(" " + q)) a.push(e); else if ((" " + e[2]).includes(" " + q)) b.push(e); }));
        return s.sort((x, y) => x[1].length - y[1].length).concat(a, b);
    }
    // В буфер и сразу в окно, которое было активно
    function use(e, type) {
        recent = [e].concat(recent.filter(x => x[0] !== e[0])).slice(0, 27); keep.setText(JSON.stringify(recent));
        Env.run(["sh", "-c", "printf %s \"$0\" | wl-copy" + (type ? "; sleep 0.18; wtype -- \"$0\"" : ""), e[0]]);
    }
}
