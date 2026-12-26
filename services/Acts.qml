pragma Singleton
import QtQuick
import Quickshell
import qs.core

// Действия, которые можно назначить на щелчок и колесо.
Singleton {
    readonly property var clicks: [["own", L.t("Обычное")], ["none", L.t("Ничего")], ["launcher", L.t("Лаунчер")], ["overview", L.t("Обзор окон")], ["quick", L.t("Быстрые настройки")], ["dash", L.t("Дашборд")], ["settings", L.t("Настройки")], ["tape", L.t("Лента окон")], ["perf", L.t("Режим производительности")], ["clip", L.t("Буфер обмена")], ["emoji", L.t("Эмодзи")], ["shot", L.t("Снимок области")], ["wall", L.t("Следующие обои")], ["mute", L.t("Без звука")], ["play", L.t("Пауза плеера")], ["theme", L.t("Сменить тему")], ["power", L.t("Питание")]]
    readonly property var wheels: [["own", L.t("Обычное")], ["none", L.t("Ничего")], ["volume", L.t("Громкость")], ["bright", L.t("Яркость")], ["desks", L.t("Рабочие столы")], ["track", L.t("Треки")], ["tape", L.t("Лента окон")], ["layout", L.t("Раскладка")]]
    function run(a) {
        if (["launcher", "quick", "dash", "clip", "emoji", "power"].includes(a)) Ctl.toggle(a);
        else if (a === "overview") Survey.toggle(); else if (a === "settings") Ctl.toggleSettings(); else if (a === "shot") Ctl.shot("area"); else if (a === "wall") Ctl.nextWallpaper(); else if (a === "tape") Tape.toggle(); else if (a === "perf") Perf.toggle(); else if (a === "mute") Audio.toggleMute();
        else if (a === "play") Players.toggle(); else if (a === "theme") Settings.set("look.mode", Theme.dark ? "light" : "dark");
    }
    function turn(a, n) {
        const d = n > 0 ? 1 : -1;
        if (a === "volume") Audio.add(d * 0.05); else if (a === "bright") Bright.add(d * Bright.step); else if (a === "desks") { Spaces.wheel(n); return; } else if (a === "tape") { Hypr.evalLua("if tacto_spaces then tacto_spaces.slideRoll(" + (n < 0) + ") end"); return; } else if (a === "track") d > 0 ? Players.next() : Players.prev(); else if (a === "layout") Hypr.nextLayout(); else return;
        Sfx.play("tick");
    }
}
