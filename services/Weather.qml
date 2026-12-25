pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Погода из Open-Meteo. Выключена, пока не назван город. В сеть уходит только название города и его координаты.
Singleton {
    id: root
    readonly property bool on: Settings.v.weather_on && Settings.v.weather_city.trim() !== ""
    readonly property string city: Settings.v.weather_city.trim()
    readonly property var place: Settings.v.weather_place
    readonly property bool f: Settings.v.weather_unit === "f"
    property int watchers: 0
    property var now: null           // { t, feels, wind, hum, code, day }
    property var days: []            // [{ d, code, min, max }]
    property var hours: []           // [{ h, t, code }]
    property string state: ""        // пусто: всё хорошо
    property real at: 0
    readonly property var names: ({ clear: L.t("Ясно"), partly: L.t("Облачно с прояснениями"), cloud: L.t("Пасмурно"), fog: L.t("Туман"), rain: L.t("Дождь"), snow: L.t("Снег"), storm: L.t("Гроза") })
    function kind(c) { return c <= 1 ? "clear" : c === 2 ? "partly" : c === 3 ? "cloud" : c < 50 ? "fog" : c >= 95 ? "storm" : c >= 71 && c <= 77 || c === 85 || c === 86 ? "snow" : "rain"; }
    function deg(t) { return Math.round(f ? t * 9 / 5 + 32 : t) + "°"; }
    onOnChanged: later.restart()
    onCityChanged: later.restart()
    onWatchersChanged: if (watchers > 0 && on && Date.now() - at > 1800000) later.restart()
    Timer { id: later; interval: 900; onTriggered: root.refresh() }
    Timer { interval: 1800000; repeat: true; running: root.on && root.watchers > 0; onTriggered: root.refresh() }
    function refresh() {
        if (!on) { now = null; days = []; hours = []; state = ""; return; }
        if (place.q !== city) { state = L.t("Ищу город"); geo.exec(["curl", "-sfm", "12", "-G", "https://geocoding-api.open-meteo.com/v1/search", "--data-urlencode", "name=" + city, "-d", "count=1&language=" + L.lang]); return; }
        get.exec(["curl", "-sfm", "12", "https://api.open-meteo.com/v1/forecast?latitude=" + place.lat + "&longitude=" + place.lon + "&current=temperature_2m,apparent_temperature,relative_humidity_2m,wind_speed_10m,weather_code,is_day&hourly=temperature_2m,weather_code&daily=weather_code,temperature_2m_min,temperature_2m_max&timezone=auto&forecast_days=5&wind_speed_unit=ms"]);
    }
    // Только для показа в песочнице: погода понарошку
    function pretend(code) {
        if (!Env.sandbox) return; const d = new Date(), t = ({ clear: 24, partly: 17, rain: 9, snow: -4, storm: 21, cloud: 6, fog: 3 })[code] ?? 0;
        now = { t: t, feels: t - 3, wind: 4, hum: 70, code: code, day: true }; state = "";
        days = [0, 1, 2, 3, 4].map(i => ({ d: new Date(d.getFullYear(), d.getMonth(), d.getDate() + i, 12), code: code, min: t - 5, max: t + [0, 1, -2, 3, 2][i] })); hours = [3, 6, 9, 12, 15].map(h => ({ h: String((d.getHours() + h) % 24).padStart(2, "0") + ":00", t: t - h / 4, code: code }));
    }
    Process {
        id: geo
        stdout: StdioCollector { onStreamFinished: { let r = null; try { r = (JSON.parse(text).results || [])[0]; } catch (e) { root.state = L.t("Нет связи с погодой"); return; } if (!r) { root.state = L.t("Город не найден"); return; } Settings.set("weather.place", { q: root.city, n: r.name, lat: Math.round(r.latitude * 100) / 100, lon: Math.round(r.longitude * 100) / 100 }); root.refresh(); } }
    }
    Process {
        id: get
        stdout: StdioCollector {
            onStreamFinished: {
                let j; try { j = JSON.parse(text); } catch (e) { root.state = L.t("Нет связи с погодой"); return; }
                const c = j.current; root.now = { t: c.temperature_2m, feels: c.apparent_temperature, wind: c.wind_speed_10m, hum: c.relative_humidity_2m, code: root.kind(c.weather_code), day: c.is_day === 1 };
                root.days = j.daily.time.map((d, i) => ({ d: new Date(d + "T12:00"), code: root.kind(j.daily.weather_code[i]), min: j.daily.temperature_2m_min[i], max: j.daily.temperature_2m_max[i] }));
                const h0 = c.time.slice(0, 13), i0 = Math.max(0, j.hourly.time.findIndex(t => t.slice(0, 13) === h0));
                root.hours = [3, 6, 9, 12, 15].map(k => ({ h: j.hourly.time[i0 + k]?.slice(11, 16) ?? "", t: j.hourly.temperature_2m[i0 + k], code: root.kind(j.hourly.weather_code[i0 + k]) }));
                root.state = ""; root.at = Date.now();
            }
        }
    }
}
