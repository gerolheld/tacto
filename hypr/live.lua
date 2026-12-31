-- tacto в живом сеансе. Подключается последней строкой ~/.config/hypr/hyprland.lua, её дописывает install.sh.
-- Файлы пользователя не меняются: занятые сочетания здесь снимаются и назначаются заново. Какие оставить прежними,
-- говорит ~/.config/tacto/binds-keep.lua, его пишет установщик по ответам пользователя.
local home = os.getenv("HOME")
local shell = home .. "/.config/quickshell/tacto"
local conf = os.getenv("TACTO_CONFIG_DIR") or (home .. "/.config/tacto")
local M = "SUPER"
local function key(n) return hl.dsp.global("tacto:" .. n) end

-- Список сочетаний для окна настроек. Не загрузится: сочетания работают как в файлах, только менять их нельзя
local here = debug and debug.getinfo(1, "S").source:match("^@(.*/)") or (shell .. "/hypr/")
local ok, K = pcall(dofile, here .. "keys.lua")
if ok then K.read(home .. "/.config/hypr/config/binds.lua") else K = nil end
-- Листание столов: одно на клавиши, колесо и панель
local okS, S = pcall(dofile, here .. "spaces.lua"); if not okS then S = nil else tacto_spaces = S; if K and not tacto_clash then S.adopt(K) end end
-- { ["super+v"] = true }: это сочетание остаётся за пользователем, наше действие ждёт в настройках без клавиш
local kept, keep = pcall(dofile, conf .. "/binds-keep.lua"); if not kept or type(keep) ~= "table" then keep = {} end
if K then local s = {}; for k, v in pairs(keep) do if v and type(k) == "string" then s[K.same(k)] = true end end; keep = s; K.keep = keep end
local okW, W = pcall(dofile, here .. "mini.lua"); if okW then tacto_mini = W else W = nil end
local okG, G = pcall(dofile, here .. "game.lua"); if okG then tacto_game = G else G = nil end
local okX, X = pcall(dofile, here .. "kill.lua"); if okX then tacto_kill = X; if K and not tacto_clash then X.adopt(K) end end
local function put(k, what, act, flags)
    flags = flags or {}; flags.description = what
    if K and keep[K.same(k)] then K.spare("tacto:" .. K.norm(k), act, flags); return end
    if K then K.put(k, act, flags) else hl.unbind(k); hl.bind(k, act, flags) end
end
local function digit(d) return "code:" .. (d == 0 and 19 or (9 + d)) end

put(M .. " + Z", "Окно настроек", key("settings"))
put(M .. " + X", "Дашборд", key("dash"))
put(M .. " + R", "Лаунчер", key("launcher"))
put(M .. " + A", "Уведомления и быстрые настройки", key("quick"))
put(M .. " + V", "Буфер обмена", key("clipboard"))
put(M .. " + period", "Эмодзи", key("emoji"))
put(M .. " + L", "Заблокировать экран", key("lock"))
put(M .. " + ALT + C", "Меню питания", key("power"))
put("Print", "Снимок области", key("shotArea"))
put(M .. " + Print", "Снимок экрана", key("shotScreen"))
put(M .. " + SHIFT + W", "Сменить обои", key("wallpaper"))
put("XF86AudioPlay", "Пауза плеера", key("playPause"), { locked = true })
put("XF86AudioPause", "Пауза плеера", key("playPause"), { locked = true })
put("XF86AudioNext", "Следующий трек", key("playNext"), { locked = true })
put("XF86AudioPrev", "Предыдущий трек", key("playPrev"), { locked = true })
put("XF86MonBrightnessUp", "Ярче", key("brightUp"), { locked = true, repeating = true })
put("XF86MonBrightnessDown", "Темнее", key("brightDown"), { locked = true, repeating = true })

-- Caps Lock и Num Lock: клавиша работает как обычно, оболочка только узнаёт о ней. Раньше их добавляла сама Caelestia
for _, k in ipairs({ "Caps_Lock", "Num_Lock", "code:66" }) do
    put(k, "Показать Caps Lock и Num Lock", key("locks"), { locked = true, release = true, non_consuming = true })
end

-- Новые, раньше были свободны
put(M .. " + B", "Показать док", key("dock"))
put(M .. " + I", "Раскрыть островок", key("island"))
put(M .. " + G", "Обзор окон", key("overview"))
-- Лента окон: включить, листать вбок, переставить, ширина
put(M .. " + Y", "Лента окон", key("tape"))
if S then
    put(M .. " + ALT + mouse_down", "Лента: следующее окно", function() S.slideRoll(true) end)
    put(M .. " + ALT + mouse_up", "Лента: предыдущее окно", function() S.slideRoll(false) end)
    put(M .. " + mouse_right", "Лента: окно справа", function() S.slide(1) end)
    put(M .. " + mouse_left", "Лента: окно слева", function() S.slide(-1) end)
    put(M .. " + ALT + Right", "Лента: переставить вправо", function() S.slide(1, true) end)
    put(M .. " + ALT + Left", "Лента: переставить влево", function() S.slide(-1, true) end)
    put(M .. " + ALT + Up", "Лента: окно шире", function() S.widen(1) end)
    put(M .. " + ALT + Down", "Лента: окно уже", function() S.widen(-1) end)
end
-- Четыре пальца вверх по тачпаду. Если жест уже занят в своих файлах, Hyprland оставит оба, поэтому pcall
pcall(function() hl.gesture({ fingers = 4, direction = "up", action = function() hl.dispatch(key("overview")) end }) end)

-- Если в своих файлах столы уже ходят по Alt и Ctrl с цифрой, ниже эти же сочетания получат и остальные столы
local more = {}
for _, m in ipairs({ " + ALT + ", " + CONTROL + ", " + SHIFT + CONTROL + ", " + SHIFT + ALT + " }) do more[m] = not K or K.has(M .. m .. digit(1)) end

-- Унести окно в фокусе, но только если его видно: последнему назначенному действию добавляем эту проверку
local function sighted(d, stay) local b = K and S and K.all[#K.all]; if b then K.wrap(b, function() S.mind("move", S.send(d, stay)) end) end end
-- Цифры: рабочие столы. Цифра за последним столом ведёт на игровой, это решает spaces.lua
local function smart(d) local b = K and S and K.all[#K.all]; if b then K.wrap(b, function() S.visit(d) end) end end
for d = 1, 10 do
    local k = digit(d % 10)
    put(M .. " + " .. k, "Стол " .. d, hl.dsp.focus({ workspace = d })); smart(d)
    put(M .. " + SHIFT + " .. k, "Перенести окно на стол " .. d, hl.dsp.window.move({ workspace = d })); sighted(d)
end

-- Файлы пользователя могут знать только первые столы. Остальным те же сочетания: перейти, унести окно с собой, отправить окно.
-- Занятое не трогаем
for d = 4, 10 do
    local function also(m, what, act, move) local k = M .. m .. digit(d % 10); if more[m] and not (K and K.has(k)) then put(k, what .. d, act); if move then sighted(d, move == "stay") else smart(d) end end end
    also(" + ALT + ", "Стол ", hl.dsp.focus({ workspace = d }))
    also(" + CONTROL + ", "Стол ", hl.dsp.focus({ workspace = d }))
    also(" + SHIFT + CONTROL + ", "Перенести окно на стол ", hl.dsp.window.move({ workspace = d }), true)
    also(" + SHIFT + ALT + ", "Отправить окно на стол ", hl.dsp.window.move({ workspace = d, follow = false }), "stay")
end

-- Лупа: Super и клавиша «=» без Shift, обратно Super и «-», если эти клавиши свободны
local function zoom(d) return function() hl.config({ cursor = { zoom_factor = math.max(1.0, math.min(3.0, hl.get_config("cursor:zoom_factor") + d)) } }) end end
put(M .. " + code:21", "Лупа ближе", zoom(0.3), { repeating = true })
if K and not K.has(M .. " + minus") then put(M .. " + code:20", "Лупа дальше", zoom(-0.3), { repeating = true }) end

-- Пока без клавиш: назначить можно в настройках
if K then K.spare("tacto:perf", key("perf"), { description = "Режим производительности" }) end
if K and G then K.spare("tacto:gamedesk", function() G.toggle() end, { description = "Игровой стол" }) end

-- Привычная раскладка (0.13): как принято в конфигах Hyprland (end-4, Omarchy, JaKooLit), а не как в Windows. Прежние действия
-- переезжают, новые встают рядом. Строки put выше не менять: по ним живёт «Прежняя раскладка» и за них держатся правки людей
if K then
    K.move("super+g", M .. " + Tab")
    K.move("super+z", M .. " + I")
    K.move("super+i", M .. " + N")
    K.move("super+alt+c", "CONTROL + ALT + Delete")
    K.move("super+tab", not K.has("ALT + Tab") and "ALT + Tab", "cycle_next")
    K.move("super+shift+s", M .. " + ALT + S", "move")
    K.fresh("tacto:game", M .. " + G", key("game"), { description = "Игровой оверлей" })
    K.fresh("tacto:area", M .. " + SHIFT + S", key("shotArea"), { description = "Снимок области" })
    K.fresh("tacto:record", M .. " + ALT + R", key("record"), { description = "Запись экрана" }, true)
    if W then
        K.fresh("tacto:mini", M .. " + O", function() W.toggle() end, { description = "Окно поверх всего" }, true)
        K.spare("tacto:desktop", function() W.desktop() end, { description = "Показать рабочий стол" })      -- клавиш нет: в других конфигах Super+D это «развернуть»
    end

    -- Одно нажатие Super открывает лаунчер. После сочетания, колеса и перетаскивания Hyprland это сочетание сам не зовёт,
    -- долгое удержание отсекаем, а про игру на весь экран решает оболочка
    local since, at_
    if hl.on then pcall(hl.on, "input.keyboard.key", function(code, at, down) if code == 133 or code == 134 then if down == 1 then since = at else at_ = at end end end) end
    for _, k in ipairs({ "Super_L", "Super_R" }) do if not keep[K.same(M .. " + " .. k)] and not K.has(M .. " + " .. k) then
        hl.unbind(M .. " + " .. k)
        hl.bind(M .. " + " .. k, function() if K.old or not K.tap or since and at_ and at_ - since > 500 then return end hl.dispatch(hl.dsp.event("tacto-tap")) end, { release = true, non_consuming = true, description = "Лаунчер одним нажатием Super" })
    end end
end

-- Сочетания, которые пользователь поменял в настройках
tacto_keys = K
if K then K.load(conf .. "/keys.lua") end

-- Если оболочка упадёт на замке, новая копия сможет его подхватить и принять пароль
hl.config({ misc = { allow_session_lock_restore = true } })

-- Погашенный экран включают мышь и клавиши, даже если оболочка в этот миг не отвечает
hl.config({ misc = { mouse_move_enables_dpms = true, key_press_enables_dpms = true } })

-- Настройки окон, которые пишет оболочка
local f = io.open(conf .. "/hypr.lua"); if f then f:close(); dofile(conf .. "/hypr.lua") end
hl.layer_rule({ match = { namespace = "tacto-.*" }, no_anim = true })
local start = "'" .. (shell .. "/tools/start.sh"):gsub("'", "'\\''") .. "'"
hl.on("hyprland.start", function () hl.exec_cmd(start) end)

-- Установщик проверяет, что Hyprland дошёл досюда
local probe = os.getenv("TACTO_PROBE"); if probe then local p = io.open(probe, "w"); if p then p:close() end end
