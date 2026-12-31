-- Маленькое окно поверх всего и «показать рабочий стол». Подключает live.lua, оболочка зовёт tacto_mini.
-- Закреплённое (pin) окно Hyprland рисует и над полным экраном, и на каждом столе. Прежнее место записано меткой
-- на самом окне: переживает hyprctl reload и перезапуск оболочки.
local W = { size = 0.26, corner = "br", gap = 18, hush = false }
local TAG, MEM, HUSH = "tacto-mini", "tacto-was_", "tacto-hush"
-- С этой меткой окно не попадает в показ экрана и снимки: зрители видят на его месте чёрный прямоугольник, человек само окно.
-- Уведомлению поверх игры то же самое даёт имя его слоя
pcall(function() hl.window_rule({ name = "tacto-hush", match = { tag = HUSH }, no_screen_share = true }) end)
pcall(function() hl.layer_rule({ name = "tacto-secret", match = { namespace = "tacto-secret" }, no_screen_share = true }) end)

function W.set(o) for k, v in pairs(o) do W[k] = v end end
local function sel(w) return "address:" .. w.address:gsub("^address:", "") end
local function run(what, o) hl.dispatch(hl.dsp.window[what](o)) end
local function tags(w)
    local out = {}; local t = w.tags; if type(t) == "string" then for s in t:gmatch("[^,%s]+") do out[#out + 1] = s end elseif type(t) == "table" then for _, s in pairs(t) do out[#out + 1] = tostring(s) end end
    return out
end
-- Динамические метки Hyprland показывает со звёздочкой на конце
local function memo(w) for _, t in ipairs(tags(w)) do local m = t:gsub("%*$", ""); if m:sub(1, #MEM) == MEM then return m end end end
local function has(w, tag) for _, t in ipairs(tags(w)) do if t:gsub("%*$", "") == tag then return true end end return false end
function W.is(w) return has(w, TAG) end
local function wsname(w) local s = w.workspace; return s and (s.id and s.id > 0 and tostring(s.id) or s.name) or "" end
local function to(k) return k:match("^%d+$") and tonumber(k) or (k:match("^special") and k or "name:" .. k) end
local function hex(s) return (s:gsub(".", function(c) return string.format("%02x", c:byte()) end)) end
local function unhex(s) return (s:gsub("%x%x", function(h) return string.char(tonumber(h, 16)) end)) end
local function area(m)      -- место экрана без панели и дока, в точках оболочки
    local r, s = m.reserved, m.scale or 1; r = type(r) == "table" and r or {}
    local l, t, rr, b = r.left or r[1] or 0, r.top or r[2] or 0, r.right or r[3] or 0, r.bottom or r[4] or 0
    local mw, mh = m.width / s, m.height / s; if (m.transform or 0) % 2 == 1 then mw, mh = mh, mw end
    return m.x + l, m.y + t, mw - l - rr, mh - t - b
end

-- Свободный угол: сначала выбранный, потом соседние. Все заняты: ступенькой от первого
local function spot(w, m, ww, hh)
    local x, y, mw, mh = area(m); local g, busy = W.gap, {}
    for _, o in ipairs(hl.get_windows()) do if o.address ~= w.address and o.pinned and o.monitor and o.monitor.name == m.name then busy[#busy + 1] = { o.at.x, o.at.y, o.size.x, o.size.y } end end
    local right, low = W.corner:sub(2, 2) == "r", W.corner:sub(1, 1) == "b"
    local function at(lo, ri) return ri and x + mw - ww - g or x + g, lo and y + mh - hh - g or y + g end
    for _, c in ipairs({ { low, right }, { not low, right }, { low, not right }, { not low, not right } }) do
        local cx, cy = at(c[1], c[2]); local free = true
        for _, b in ipairs(busy) do if cx < b[1] + b[3] and b[1] < cx + ww and cy < b[2] + b[4] and b[2] < cy + hh then free = false end end
        if free then return cx, cy end
    end
    local cx, cy = at(low, right); local n = #busy * 34; return right and cx - n or cx + n, low and cy - n or cy + n
end

local function shrink(w)
    local m = hl.get_active_monitor() or w.monitor; if not m then return end
    local s, full = sel(w), w.fullscreen or 0
    if full > 0 then run("fullscreen_state", { internal = 0, client = 0, action = "set", window = s }); w = hl.get_window(s) or w end
    local x, y, a, b, name = w.at.x, w.at.y, w.size.x, w.size.y, wsname(w)
    local _, _, mw, mh = area(m); local ratio = math.max(0.45, math.min(1.3, b / math.max(1, a)))
    local ww = math.max(280, math.floor(mw * W.size)); local hh = math.floor(math.min(ww * ratio, mh * 0.6)); if hh < ww * ratio - 1 then ww = math.floor(hh / ratio) end
    run("tag", { tag = "+" .. MEM .. table.concat({ w.floating and 1 or 0, math.floor(x), math.floor(y), math.floor(a), math.floor(b), full, hex(name) }, "_"), window = s })
    run("tag", { tag = "+" .. TAG, window = s }); if W.hush then run("tag", { tag = "+" .. HUSH, window = s }) end
    if not w.floating then run("float", { action = "enable", window = s }) end
    -- Окно с другого стола или экрана: сначала сюда. Закрепить можно и поверх игры, из полного экрана она не выходит
    if w.monitor and w.monitor.name ~= m.name then run("move", { monitor = m.name, follow = false, window = s }) end
    run("pin", { action = "enable", window = s })
    run("resize", { x = ww, y = hh, window = s }); local px, py = spot(w, m, ww, hh)
    run("move", { x = math.floor(px), y = math.floor(py), window = s }); run("alter_zorder", { mode = "top", window = s })
end

local function grow(w, still)
    local s, m = sel(w), memo(w); local fl, x, y, a, b, full, name = (m or ""):match("^" .. MEM:gsub("%-", "%%-") .. "(%d)_(%-?%d+)_(%-?%d+)_(%d+)_(%d+)_(%d)_(%x*)$")
    if w.pinned then run("pin", { action = "disable", window = s }) end
    run("tag", { tag = "-" .. TAG, window = s }); if has(w, HUSH) then run("tag", { tag = "-" .. HUSH, window = s }) end if m then run("tag", { tag = "-" .. m, window = s }) end
    if not fl then run("float", { action = "disable", window = s }); return end
    name = unhex(name); if name ~= "" and name ~= wsname(w) then run("move", { workspace = to(name), follow = not still, window = s }) end
    if fl == "1" then run("resize", { x = tonumber(a), y = tonumber(b), window = s }); run("move", { x = tonumber(x), y = tonumber(y), window = s })
    else
        run("float", { action = "disable", window = s })
        -- Раскладка могла поставить окно с другой стороны: меняемся с тем, кто стоит на прежнем месте
        local n = hl.get_window(s); local cx, cy = x + a / 2, y + b / 2
        local function on(o) return cx >= o.at.x and cx < o.at.x + o.size.x and cy >= o.at.y and cy < o.at.y + o.size.y end
        if n and not on(n) then for _, o in ipairs(hl.get_windows()) do
            if o.address ~= n.address and not o.floating and o.mapped and wsname(o) == wsname(n) and on(o) then run("swap", { target = sel(o), window = s }); break end end end
    end
    if tonumber(full) > 0 and not still then run("fullscreen", { mode = full == "1" and 1 or 0, window = s }) end
end

-- Без адреса: окно в фокусе. still: не уводить человека вслед за окном, так просит оверлей из игры
function W.toggle(addr, still)
    local w = addr and hl.get_window("address:" .. addr) or not addr and hl.get_active_window(); if not w then return end
    if not addr and tacto_spaces and tacto_spaces.blind() then return end
    if W.is(w) then grow(w, still) else shrink(w) end
end

-- Спрятать закреплённое окно от показа экрана или вернуть. Обычные окна не трогаем: метку с них было бы некому снять
function W.veil(addr)
    local w = hl.get_window("address:" .. addr); if not w or not W.is(w) then return end
    run("tag", { tag = (has(w, HUSH) and "-" or "+") .. HUSH, window = sel(w) })
end

-- Рабочий стол: уходим на ближайший пустой, повторное нажатие возвращает. Окна никуда не девались, раскладка цела
local back
local function key(w) return w.id and w.id > 0 and tostring(w.id) or w.name end
local function bare(k) for _, o in ipairs(hl.get_windows()) do if o.mapped and not o.pinned and wsname(o) == k then return false end end return true end
function W.desktop()
    local sp = hl.get_active_special_workspace(); if sp then hl.dispatch(hl.dsp.workspace.toggle_special((sp.name:gsub("^special:?", "")))) end
    local w = hl.get_active_workspace(); if not w then return end
    local cur = key(w); local was = back; back = nil
    if bare(cur) then if was and was.to == cur then hl.dispatch(hl.dsp.focus({ workspace = to(was.from) })) end return end
    local l, i = { "1", "2", "3", "4", "5", "6", "7", "8" }, 1
    if tacto_spaces then l, i = tacto_spaces.list() end
    local far = {}; for _, x in ipairs(hl.get_workspaces()) do if x.monitor and w.monitor and x.monitor.name ~= w.monitor.name then far[key(x)] = true end end
    local best; for n, k in ipairs(l) do if not far[k] and bare(k) and (not best or math.abs(n - i) < math.abs(best - i)) then best = n end end
    if best then back = { from = cur, to = l[best] }; hl.dispatch(hl.dsp.focus({ workspace = to(l[best]) }))
    else hl.dispatch(hl.dsp.focus({ workspace = "emptym" })); local n = hl.get_active_workspace(); if n then back = { from = cur, to = key(n) } end end
end
return W
