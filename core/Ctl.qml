pragma Singleton
import QtQuick
import Quickshell
import "schema.js" as Schema

// Что сейчас открыто. Одновременно открыта только одна панель.
Singleton {
    id: root
    property string panel: ""        // launcher, quick, dash, clip, emoji, power, game, news
    property string mode: ""         // уточнение: с чего открыть лаунчер и т.п.
    property bool settings: false
    property string settingsPage: "home"
    property string settingsKey: ""  // подсветить строку, «@имя» это часть раздела
    property string settingsSub: ""  // вкладка открытой части, пусто: первая
    property bool settingsHere: true // окно настроек на том столе, где сейчас человек. Пишет само окно
    signal summon()                  // настройки уже открыты, но их позвали снова: пусть придут
    property bool showcase: false
    property bool locked: false
    property bool overview: false    // обзор окон, ведёт служба Survey
    property bool editWidgets: false
    property bool editBar: false
    signal osd(string kind)
    signal shot(string kind)
    signal nextWallpaper()
    signal dock()

    // Сколько мс ждать, пока панель уедет с экрана: перед снимком, записью и пипеткой
    property real _shut: 0
    property string _was: ""
    onPanelChanged: { if (_was && !panel) _shut = Date.now(); _was = panel; }
    function leaving() { const all = Motion.ms(420) + 60; return panel ? all : Math.max(1, Math.min(all, _shut + all - Date.now())); }

    function open(name, m) { overview = false; mode = m || ""; if (name === "game") Perf.guest = true; if (panel !== name) Sfx.play("open"); panel = name; }
    function close(name) { if (!name || panel === name) panel = ""; }
    function toggle(name, m) { if (panel === name) close(); else open(name, m); }
    // Без имени окно открывается там же, где его оставили
    function openSettings(page, key) { overview = false; if (page || key) seek(page || settingsPage, key); if (settings) summon(); else { settingsHere = true; settings = true; } panel = ""; }
    // Встать на часть по имени (прежнему тоже) или на строку настройки
    function seek(name, key) {
        const to = Schema.locate(name, key);
        settingsKey = ""; settingsSub = to.tab;
        settingsPage = to.page; settingsKey = to.key;
    }
    function toggleSettings() { if (settings && settingsHere) settings = false; else openSettings(); }
}
