import QtQuick
import qs.core
import qs.services

// Основа модуля панели. Модуль говорит, какой длины хочет быть, остальное решает панель.
Item {
    property var bar
    property string pid: ""
    property bool hot: false             // курсор на модуле
    property bool ping: false            // есть что сказать: спрятанный модуль покажется сам
    property real want: t                // длина вдоль панели
    property real most: want             // длина, когда на панель смотрят: место под неё учтено заранее
    readonly property bool vert: bar.vert
    readonly property bool slim: bar.slim          // без подложек, значки в одну нитку
    readonly property bool awake: bar.awake        // на панель смотрят
    readonly property color ink: bar.ink           // цвет значков: в покое приглушён
    readonly property real t: bar.body   // толщина детали
    readonly property real cell: Math.max(22, Math.round(t * 0.7))   // шаг значков в нитке
    readonly property var conf: Bars.get(pid) ?? ({})
    readonly property bool far: conf.zone === "end"                  // модуль у дальнего края: растёт внутрь панели
    function tap(own) { const a = conf.click; if (!a || a === "own") own(); else Acts.run(a); }
    function wheel(n) { return false; }  // своё действие колеса, true если сработало
    function rad(h, k) { return Math.min(Theme.pill(h), h / 2) * (k ?? 1) * Settings.v.bar_round / 100; }
}
