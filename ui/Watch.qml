import QtQuick

// Держит службу включённой, пока active. Службы считают смотрящих и без них ничего не опрашивают.
QtObject {
    id: root
    property var target
    property bool active: true
    property bool _in: false
    function _sync() { if (active === _in || !target) return; _in = active; target.watchers += active ? 1 : -1; }
    onActiveChanged: _sync()
    Component.onCompleted: _sync()
    Component.onDestruction: if (_in) target.watchers--
}
