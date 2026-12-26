-- Листание рабочих столов. Один путь для клавиш, колеса, панели, островка и обзора: порядок столов и края решаются только здесь.
-- Подключает live.lua, оболочка зовёт tacto_spaces.step(1) и настраивает через tacto_spaces.set({ ... }).
-- Работает и без оболочки: тогда нет только звука и дуги на краю.
local S = { count = 8, loop = false, skip = false, wrap = false, wheel = 1, vert = false, bounce = true, style = nil }

function S.set(o) for k, v in pairs(o) do S[k] = v end end

-- Имя стола в том виде, в каком его знает панель: номер или название. У названных столов номера нет совсем
local function key(w) return w.id and w.id > 0 and tostring(w.id) or w.name end
local function to(k) return k:match("^%d+$") and tonumber(k) or "name:" .. k end

-- Порядок как на панели: номера подряд, потом названные столы, если на них что-то есть. Столы соседнего экрана пропускаем
function S.list()
    local here, num, named, top = hl.get_active_monitor(), {}, {}, S.count
    local at = hl.get_active_workspace(); local cur = at and key(at) or ""
    for _, w in ipairs(hl.get_workspaces()) do
        if w.id and w.id > 0 then num[w.id] = w; top = math.max(top, w.id)
        elseif not w.special and (w.windows > 0 or key(w) == cur) then named[#named + 1] = w end
    end
    local out, i = {}, 0
    local function put(k, w)
        local far = w and w.monitor and here and w.monitor.name ~= here.name
        if k ~= cur and (far or S.skip and (not w or w.windows == 0)) then return end
        out[#out + 1] = k; if k == cur then i = #out end
    end
    for n = 1, top do if n <= S.count or num[n] then put(tostring(n), num[n]) end end
    for _, w in ipairs(named) do put(key(w), w) end
    return out, i
end

-- Сосед в сторону d, на краю nil
function S.near(d)
    local l, i = S.list(); if i == 0 then return l[1] end
    local n = i + d; if S.loop and #l > 1 then n = (n - 1) % #l + 1 end
    return l[n], l[i]
end

-- Упёрлись: окна коротко уходят в сторону и возвращаются. Размер у них не меняется, программы ничего не перерисовывают
local bent
function S.edge(d, side)      -- side: упёрлись вбок, хотя столы едут вверх и вниз (конец ленты окон)
    local vert = S.vert and not side
    hl.dispatch(hl.dsp.event("tacto-edge," .. d .. (side and ",side" or "")))
    if not S.bounce or bent then return end
    local g = hl.get_config("general.gaps_out"); if type(g) ~= "table" then return end
    local a, b = vert and "top" or "left", vert and "bottom" or "right"
    local n = math.min(14, d > 0 and g[a] or g[b]); if n < 2 then return end
    local was, now = {}, {}
    for _, s in ipairs({ "top", "right", "bottom", "left" }) do was[s] = g[s]; now[s] = g[s] end
    now[a] = g[a] - n * d; now[b] = g[b] + n * d; bent = true
    hl.config({ general = { gaps_out = now } })
    hl.timer(function()
        bent = false
        local c = hl.get_config("general.gaps_out")        -- за это время отступы могла сменить оболочка, тогда её слово главное
        if type(c) == "table" and c[a] == now[a] and c[b] == now[b] then hl.config({ general = { gaps_out = was } }) end
    end, { timeout = 90, type = "oneshot" })
end

-- Названные столы Hyprland ставит не там, где панель, и везёт экран не в ту сторону. Поправляем на один переход
local turned
local function aim(from, k, d)
    if S.quiet or not S.style or not S.style.side then return end
    local odd = from and (from:match("^%d+$") == nil or k:match("^%d+$") == nil)
    if odd then
        local s = {}; for n, v in pairs(S.style) do if n ~= "side" then s[n] = v end end
        s.style = "slide " .. (S.vert and (d > 0 and "bottom" or "top") or (d > 0 and "right" or "left")); hl.animation(s); turned = true
    elseif turned then S.dress(S.style); end
end
-- Вид перехода: таблица для hl.animation, side значит, что экран едет, а не растворяется
function S.dress(o)
    S.style = o; turned = false; if S.quiet then return end
    local s = {}; for k, v in pairs(o) do if k ~= "side" then s[k] = v end end; hl.animation(s)
end

-- Обзор окон накрыл экран: ездить под ним незачем. Закрылся: всё как было
function S.hush(on)
    if not S.style or S.quiet == on then return end
    S.quiet = on; if on then hl.animation({ leaf = "workspaces", enabled = false, speed = 1, bezier = "default" }) else S.dress(S.style) end
end

function S.step(d)
    local k, from = S.near(d)
    if not k or k == from then S.edge(d); return end
    aim(from, k, d); hl.dispatch(hl.dsp.focus({ workspace = to(k) }))
end
-- Перейти и унести окно с собой
function S.carry(d)
    local k, from = S.near(d)
    if not k or k == from then S.edge(d); return end
    aim(from, k, d); hl.dispatch(hl.dsp.window.move({ workspace = to(k) }))
end

-- Колесо: down значит, что крутнули на себя. Лишние щелчки отсекает сам Hyprland: binds.scroll_event_delay, его ставит оболочка
function S.roll(down) S.step((down and 1 or -1) * S.wheel) end
function S.rollCarry(down) S.carry((down and 1 or -1) * S.wheel) end

-- Лента: окна стола стоят в ряд и листаются вбок. Раскладку делает сам Hyprland (scrolling), здесь только шаг и края.
-- На столе с обычной раскладкой те же клавиши переводят фокус и меняют окна местами
function S.taped() local w = hl.get_active_workspace(); return w ~= nil and w.tiled_layout == "scrolling" end
-- Есть ли столбец с той стороны. Окна одного столбца стоят на одном x
local function beyond(d)
    local w, a = hl.get_active_workspace(), hl.get_active_window(); if not w or not a or a.floating then return true end
    for _, t in ipairs(w:get_windows()) do if not t.floating and (t.at.x - a.at.x) * d > 2 then return true end end
    return false
end
function S.slide(d, carry)
    local dir = d > 0 and "r" or "l"
    if not S.taped() then hl.dispatch(carry and hl.dsp.window.swap({ direction = dir }) or hl.dsp.focus({ direction = dir })); return end
    if not S.wrap and not beyond(d) then S.edge(d, true); return end
    hl.dispatch(hl.dsp.layout((carry and "swapcol " or "focus ") .. dir))
end
function S.slideRoll(down) S.slide((down and 1 or -1) * S.wheel) end
-- Ширина столбца: по кругу треть, половина, две трети, весь экран
function S.widen(d) if S.taped() then hl.dispatch(hl.dsp.layout("colresize " .. (d > 0 and "+" or "-") .. "conf")) end end
-- Новая ширина сразу всем столбцам этого стола
function S.even(k) if S.taped() then hl.dispatch(hl.dsp.layout("colresize all " .. k)) end end

-- Сочетания «на соседний стол» из файлов пользователя переводим на общий путь. Клавиши остаются теми же
function S.adopt(K)
    for _, b in ipairs(K.all) do
        if b.near and b.keys then
            local carry, d, wheel = b.near.move, b.near.d, K.same(b.keys):match("mouse_(%a+)$")
            local f = function() (carry and S.carry or S.step)(d) end
            if wheel then local down = wheel == "down"; d = down and 1 or -1; f = function() (carry and S.rollCarry or S.roll)(down) end end
            K.swap(b, f, carry and (d > 0 and "Окно на следующий стол" or "Окно на предыдущий стол") or (d > 0 and "Следующий стол" or "Предыдущий стол"))
        end
    end
end
return S
