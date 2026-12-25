pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs.core

// Язык интерфейса. В коде пишется по-русски, L.t("…") берёт перевод из assets/lang/<язык>.json.
// Чего нет в словаре, то показывается по-русски.
Singleton {
    id: root
    readonly property var all: [["ru", "Русский"], ["uk", "Українська"], ["en", "English"], ["pl", "Polski"], ["zh", "中文"]]
    // Язык системы. Нет своего перевода: английский
    readonly property string system: {
        const e = Quickshell.env("LC_ALL") || Quickshell.env("LC_MESSAGES") || Quickshell.env("LANG") || "", c = e.slice(0, 2).toLowerCase();
        return all.some(a => a[0] === c) ? c : "en";
    }
    readonly property string lang: all.some(a => a[0] === Settings.v.look_lang) ? Settings.v.look_lang : system
    FileView { id: file; path: root.lang === "ru" ? "" : Env.shellDir + "/assets/lang/" + root.lang + ".json"; blockLoading: true; printErrors: false }
    readonly property var dict: { if (lang === "ru") return ({}); const s = file.text(); try { return JSON.parse(s); } catch (e) { return ({}); } }
    function t(s) { return dict[s] ?? s; }
    // Причины отказа из core/ бывают с хвостом: "допустимо от 1 до 5"
    function why(s) {
        const p = s in dict ? "" : ["файл не читается, работают прежние значения: ", "файл не читается: ", "допустимо от ", "нужно чисел: ", "нужен тип "].find(x => s.startsWith(x));
        return p ? t(p) + s.slice(p.length).replace(" до ", t(" до ")) : t(s);
    }

    // Даты: порядок слов у языков разный, поэтому таблицы здесь, а не в словаре
    readonly property var tables: ({
        ru: { m: "январь февраль март апрель май июнь июль август сентябрь октябрь ноябрь декабрь", of: "января февраля марта апреля мая июня июля августа сентября октября ноября декабря",
              s: "янв фев мар апр мая июн июл авг сен окт ноя дек", d: "вс пн вт ср чт пт сб", dl: "воскресенье понедельник вторник среда четверг пятница суббота", ago: ["сейчас", " мин", " ч", " д"] },
        uk: { m: "січень лютий березень квітень травень червень липень серпень вересень жовтень листопад грудень", of: "січня лютого березня квітня травня червня липня серпня вересня жовтня листопада грудня",
              s: "січ лют бер кві тра чер лип сер вер жов лис гру", d: "нд пн вт ср чт пт сб", dl: "неділя понеділок вівторок середа четвер п'ятниця субота", ago: ["зараз", " хв", " г", " д"] },
        en: { m: "January February March April May June July August September October November December", of: "January February March April May June July August September October November December",
              s: "Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec", d: "Sun Mon Tue Wed Thu Fri Sat", dl: "Sunday Monday Tuesday Wednesday Thursday Friday Saturday", ago: ["now", " min", " h", " d"] },
        pl: { m: "styczeń luty marzec kwiecień maj czerwiec lipiec sierpień wrzesień październik listopad grudzień", of: "stycznia lutego marca kwietnia maja czerwca lipca sierpnia września października listopada grudnia",
              s: "sty lut mar kwi maj cze lip sie wrz paź lis gru", d: "nd pn wt śr cz pt sb", dl: "niedziela poniedziałek wtorek środa czwartek piątek sobota", ago: ["teraz", " min", " godz.", " d"] },
        zh: { m: "1月 2月 3月 4月 5月 6月 7月 8月 9月 10月 11月 12月", of: "1月 2月 3月 4月 5月 6月 7月 8月 9月 10月 11月 12月",
              s: "1月 2月 3月 4月 5月 6月 7月 8月 9月 10月 11月 12月", d: "周日 周一 周二 周三 周四 周五 周六", dl: "星期日 星期一 星期二 星期三 星期四 星期五 星期六", ago: ["刚刚", "分钟", "小时", "天"] }
    })
    readonly property var cur: tables[lang]
    readonly property var months: cur.m.split(" ")
    readonly property var monthsOf: cur.of.split(" ")
    readonly property var short: cur.s.split(" ")
    readonly property var days: cur.d.split(" ")
    readonly property var daysLong: cur.dl.split(" ")
    // Для точечного экрана: иероглифов и польских букв в точечном шрифте нет
    function dotDay(i) { return lang === "zh" || lang === "pl" ? tables.en.d.split(" ")[i] : days[i]; }
    function date(d) { return lang === "zh" ? (d.getMonth() + 1) + "月" + d.getDate() + "日" : d.getDate() + " " + monthsOf[d.getMonth()]; }
    function full(d) { return lang === "zh" ? date(d) + " " + daysLong[d.getDay()] : daysLong[d.getDay()] + ", " + date(d); }
    function plural(n, one, few, many) {
        const a = Math.abs(n), h = a % 100, b = a % 10;
        if (lang === "en") return a === 1 ? one : many;
        if (lang === "zh") return one;
        if (lang === "pl") return a === 1 ? one : b > 1 && b < 5 && (h < 12 || h > 14) ? few : many;
        return h > 10 && h < 20 ? many : b === 1 ? one : b > 1 && b < 5 ? few : many;
    }
    function count(n, one, few, many) { return n + (lang === "zh" ? "" : " ") + plural(n, one, few, many); }
    function cap(s) { return s.charAt(0).toUpperCase() + s.slice(1); }
    function ago(time, now) { const s = Math.max(0, (now - time) / 1000), a = cur.ago; return s < 60 ? a[0] : s < 3600 ? Math.floor(s / 60) + a[1] : s < 86400 ? Math.floor(s / 3600) + a[2] : Math.floor(s / 86400) + a[3]; }
}
