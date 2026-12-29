import QtQuick
import qs.core
import qs.services

// Место, за которое тянут размер виджета: ax вправо, ay вниз. Отдельным файлом, а не внутри Frame.qml:
// новые вложенные компоненты в уже загруженном файле перезагрузка на ходу не видит.
MouseArea {
    id: grip
    property var frame               // рамка: wid, w, desk
    property int ax: 1
    property int ay: 1
    visible: frame.edit && !frame.locked; preventStealing: true; hoverEnabled: true; cursorShape: ax && ay ? Qt.SizeFDiagCursor : ax ? Qt.SizeHorCursor : Qt.SizeVerCursor
    onPressed: { const f = frame, w = f.w; f.sizing = true; f.desk.focusKeys(); Widgets.picked = [f.wid]; Widgets.preview = { [f.wid]: { x: w.x, y: w.y, w: w.w, h: w.h } }; Sfx.play("lift"); }
    onPositionChanged: e => {
        const f = frame, p = Widgets.preview?.[f.wid]; if (!pressed || !p) return; const d = f.desk, q = mapToItem(f, e.x, e.y);
        const s = Widgets.size(f.w.type, ax ? (q.x + d.gap) / d.step : p.w, ay ? (q.y + d.gap) / d.step : p.h), w = Math.min(s[0], d.cols - p.x), h = Math.min(s[1], d.rows - p.y);
        if (w !== p.w || h !== p.h) { Widgets.preview = { [f.wid]: { x: p.x, y: p.y, w: w, h: h } }; Sfx.play("tick"); }
    }
    onReleased: { frame.sizing = false; if (Widgets.preview) Sfx.play(Widgets.commit() ? "drop" : "error"); }
    onCanceled: { frame.sizing = false; Widgets.preview = null; }
}
