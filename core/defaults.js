.pragma library
// Значения стиля по умолчанию. Если в style.json чего-то нет или оно неправильное, берётся отсюда.
var style = {
    name: "Без имени", about: "", version: 1,
    hidden: false,         // убран из списков, но у тех, кто его уже поставил, работает
    // accent и inkAccent внутри dark и light: свой акцент для этого вида, пусто значит общий. veil: вуаль под открытым окном, пусто значит scrim
    dark: { accent: "", inkAccent: "", veil: "", base: "#000000", bar: "#0B0B0B", panel: "#101010", card: "#1B1B1B", raised: "#262626", control: "#303030", line: "#2C2C2C", text: "#FFFFFF", text2: "#A8A8A8", text3: "#707070", solid: "#FFFFFF", inkSolid: "#0B0B0B", scrim: "#A6000000", dotOff: "#262626", good: "#FFFFFF", splitA: "#00FFFFFF", splitB: "#00FFFFFF" },
    light: { accent: "", inkAccent: "", veil: "", base: "#DADADA", bar: "#F0F0F0", panel: "#E8E8E8", card: "#FFFFFF", raised: "#F2F2F2", control: "#DEDEDE", line: "#D0D0D0", text: "#0B0B0B", text2: "#5A5A5A", text3: "#8C8C8C", solid: "#111111", inkSolid: "#FFFFFF", scrim: "#66000000", dotOff: "#D9D9D9", good: "#111111", splitA: "#00FFFFFF", splitB: "#00FFFFFF" },
    accent: "#D71921", inkAccent: "#FFFFFF",
    fonts: { ui: "Geist", mono: "Geist Mono", dot: "Doto", head: "Matrix Sans Print", num: "Geist" },     // num: цифры, которые стиль рисует сам (components.Digits)
    weight: [400, 600],    // толщина обычного и выделенного текста
    size: { xs: 11, s: 12, m: 14, l: 17, xl: 24, xxl: 40 },
    radius: { s: 10, m: 16, l: 24, xl: 32 },
    space: { xs: 4, s: 8, m: 12, l: 18, xl: 28 },
    line: 1, focusLine: 2,
    round: 1,              // 1: круглые кнопки и капсулы, 0: прямоугольные
    dots: { size: 0.8, off: 0.42, round: 1 },
    press: { depth: 1, tilt: 1, lift: 1, squash: 0, slow: 1, ripple: 1, shove: 0 },     // ripple: точечная волна от пальца, 0 нет. squash: сплющивается под пальцем, shove: на сколько точек расступаются соседи, slow: жёсткость возврата
    motion: { space: [260, 0.74], snap: [520, 0.78], gentle: [120, 0.95], fast: 120, normal: 220, slow: 420, stagger: 26 },
    hardware: true,
    surface: "",            // отделка поверхностей: clay. Рисует ui/Coat.qml
    icons: { stroke: 1.7, accent: true },
    sounds: "dot",          // набор звуков: dot, glass, water, ceramic, mech, clay
    caps: false,           // заголовки прописными
    hypr: { gapsIn: 4, gapsOut: 10, rounding: 16, border: 1, active: "#FFFFFF", inactive: "#2A2A2A", activeOpacity: 1, inactiveOpacity: 0.94, shadow: false, blur: true, desks: "slide" },
    bar: { look: "caps", width: 40, gap: 8, round: 100, clock: "dots" },
    scene: "",             // живой фон темы: slice, eclipse, balls, clay. Пусто: у тёмной затмение, у светлой шары
    components: {},        // свои файлы вместо общих: Toggle, Slider, Digits, Bar
    walls: [],             // свои живые фоны стиля, они стоят первыми на вкладке «Обои»
    tabs: ["walls", "colors", "shape", "motion", "sounds"]      // вкладки страницы стиля в настройках
};

// Родные краски фона «Срез»: стиля, для которого он нарисован, больше нет
var slice = { dots: { round: 0.6 }, accent: "#FF2E55",
    dark: { base: "#05040B", text: "#ECE9FF", solid: "#ECE9FF", card: "#141126", splitA: "#3F78FF", splitB: "#FF2E55" },
    light: { base: "#CBC9DA", text: "#100C22", solid: "#17122E", card: "#F0EFF8", splitA: "#2A57D8", splitB: "#D81C45" } };

// Цвета терминала по порядку: красный, зелёный, жёлтый, синий, пурпурный, голубой
var term = { dark: ["#E5534B", "#8CC28A", "#E0B25A", "#7FA8DC", "#B493D6", "#79BFC4"], light: ["#B3261E", "#2F7D32", "#8A6100", "#1F5FA8", "#7A3E9D", "#0F7278"] };

// Сливает стиль с умолчаниями. bad получает список неправильных полей.
function merge(def, got, path, bad) {
    if (def !== null && typeof def === "object" && !Array.isArray(def)) {
        var out = {}, k;
        for (k in def) out[k] = got && k in got ? merge(def[k], got[k], path ? path + "." + k : k, bad) : def[k];
        if (path === "components" && got) for (k in got) out[k] = got[k];
        else if (got && typeof got === "object") for (k in got) if (!(k in def)) bad.push({ k: (path ? path + "." : "") + k, why: "такого поля нет" });
        if (got !== undefined && (typeof got !== "object" || got === null)) { bad.push({ k: path, why: "нужна группа полей" }); return def; }
        return out;
    }
    if (Array.isArray(def) && (!def.length || typeof def[0] === "string")) {      // список имён любой длины
        if (got === undefined) return def;
        if (Array.isArray(got) && got.every(function (x) { return typeof x === "string"; })) return got;
        bad.push({ k: path, why: "нужен список имён" }); return def;
    }
    if (Array.isArray(def)) {
        if (Array.isArray(got) && got.length === def.length && got.every(function (x) { return typeof x === "number" && isFinite(x) && x > 0; })) return got;
        bad.push({ k: path, why: "нужно чисел: " + def.length }); return def;
    }
    if (typeof got !== typeof def) { bad.push({ k: path, why: "нужен тип " + { string: "строка", number: "число", boolean: "true или false" }[typeof def] }); return def; }
    if (typeof def === "string" && def[0] === "#" && !/^#([0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/.test(got)) { bad.push({ k: path, why: "нужен цвет вида #RRGGBB" }); return def; }
    if (typeof def === "number" && !isFinite(got)) { bad.push({ k: path, why: "нужно число" }); return def; }
    return got;
}
