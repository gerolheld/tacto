pragma Singleton
import QtQuick
import Quickshell
import "schema.js" as Schema

// Что сейчас открыто. Одновременно открыта только одна панель.
Singleton {
    id: root
    property string panel: ""        // launcher, quick, dash, clip, emoji, power
    property string mode: ""         // уточнение: с чего открыть лаунчер и т.п.
    property bool settings: false
    property string settingsPage: "home"
    property string settingsKey: ""  // подсветить строку, «@имя» это часть раздела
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

    function open(name, m) { overview = false; mode = m || ""; if (panel !== name) Sfx.play("open"); panel = name; }
    function close(name) { if (!name || panel === name) panel = ""; }
    function toggle(name, m) { if (panel === name) close(); else open(name, m); }
    function openSettings(page, key) { overview = false; const to = Schema.place(page || settingsPage); settingsKey = ""; settingsPage = to.page; settingsKey = key || to.key; if (settings) summon(); else { settingsHere = true; settings = true; } panel = ""; }
    function toggleSettings() { if (settings && settingsHere) settings = false; else openSettings(); }
}
