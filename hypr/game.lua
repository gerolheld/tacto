-- Игровой стол: стол с именем gaming, последний в ряду. Игра попадает на него ещё до показа, правилом Hyprland, поэтому не мигает.
-- Закрыли последнюю игру: экран возвращается туда, откуда её запускали. Подключает live.lua, настраивает оболочка: tacto_game.set({ ... }).
-- Правила стола записаны под своим именем «n[s:gaming]», поэтому чужое правило для name:gaming (экран, например) остаётся жить
local G = { on = false, show = false, full = true, tear = false, apps = {}, nots = {}, NAME = "gaming", from = {} }
local TAG, KNOWN = "tacto-game", "steam_app_.*|gamescope|minecraft.*"

local function key(w) return w.id and w.id > 0 and tostring(w.id) or w.name end
local function sel(w) return "address:" .. w.address:gsub("^address:", "") end
local function esc(s) return (s:gsub("%p", function(c) return c == "_" and c or "\\" .. c end)) end
local function any(t) local o = {}; for _, c in ipairs(t) do o[#o + 1] = esc(c) end return #o > 0 and "^(" .. table.concat(o, "|") .. ")$" or "^(tacto-nothing)$" end
function G.is(w)
    local t = w and w.tags; if type(t) == "string" then return t:find(TAG, 1, true) ~= nil end
    for _, s in pairs(type(t) == "table" and t or {}) do if tostring(s):gsub("%*$", "") == TAG then return true end end
    return false
end
-- Точно игра, а не её лаунчер: у .exe это не угадать
local function sure(w)
    local c = (w.class or ""):lower(); if c:match("^steam_app_") or c == "gamescope" or c:match("^minecraft") or w.content_type == "game" then return true end
    for _, a in ipairs(G.apps) do if a == w.class then return true end end
    return false
end

-- Порядок важен: сначала помечаем игры, потом снимаем метку с тех, кого играми не считать, потом отправляем помеченных
local made
local function rules()
    local on = G.on; if not on and not made then return end; made = true
    hl.window_rule({ name = "tacto-game-1", enabled = on, match = { class = "(?i)^(" .. KNOWN .. "|.*\\.exe)$" }, tag = "+" .. TAG })
    hl.window_rule({ name = "tacto-game-2", enabled = on, match = { content = "game" }, tag = "+" .. TAG })
    hl.window_rule({ name = "tacto-game-3", enabled = on, match = { class = any(G.apps) }, tag = "+" .. TAG })
    hl.window_rule({ name = "tacto-game-4", enabled = on, match = { class = any(G.nots) }, tag = "-" .. TAG })
    hl.window_rule({ name = "tacto-game-5", enabled = on, match = { tag = TAG }, workspace = "name:" .. G.NAME .. " silent" })      -- везёт экран fly: сам Hyprland поехал бы не в ту сторону
    hl.window_rule({ name = "tacto-game-6", enabled = on, match = { workspace = "name:" .. G.NAME }, no_blur = true, no_anim = true, opacity = "1 override 1 override", idle_inhibit = "focus" })
    hl.window_rule({ name = "tacto-game-7", enabled = on and G.tear, match = { tag = TAG }, immediate = true })
    hl.workspace_rule({ workspace = "n[s:" .. G.NAME .. "]", enabled = on, gaps_in = 0, gaps_out = 0, border_size = 0, no_rounding = true, no_shadow = true, decorate = false })
    -- Разрывы кадра Hyprland разрешает одной общей настройкой. Сняли переключатель: вернуть, как было у человека
    if on and G.tear then if G.had == nil then G.had = hl.get_config("general.allow_tearing") == true end; hl.config({ general = { allow_tearing = true } })
    elseif G.had ~= nil then hl.config({ general = { allow_tearing = G.had } }); G.had = nil end
end
function G.set(o) for k, v in pairs(o) do G[k] = v end; local ok, e = pcall(rules); if not ok then G.err = tostring(e) end; G.seed() end

-- С какого стола пришли, для каждого экрана своё
function G.seed() for _, m in ipairs(hl.get_monitors()) do local w = hl.get_active_workspace(m.name); if w and key(w) ~= G.NAME then G.from[m.name] = key(w) end end end
local function games() for _, w in ipairs(hl.get_windows()) do if G.is(w) and w.workspace and key(w.workspace) == G.NAME then return true end end return false end
local function fly(k) if tacto_spaces then tacto_spaces.fly(k) else hl.dispatch(hl.dsp.focus({ workspace = k:match("^%d+$") and tonumber(k) or "name:" .. k })) end end
function G.back()
    for _, m in ipairs(hl.get_monitors()) do
        local w = hl.get_active_workspace(m.name)
        if w and key(w) == G.NAME then
            local now = hl.get_active_workspace(); local away = now and key(now) ~= G.NAME and key(now)
            fly(G.from[m.name] or "1"); if away then fly(away) end      -- человек уже на другом экране: фокус остаётся там
            return true
        end
    end
end
-- Клавиша «Игровой стол»: туда и обратно
function G.toggle() local w = hl.get_active_workspace(); if w and key(w) == G.NAME then G.back() else fly(G.NAME) end end

-- Модуль могли загрузить ещё раз (перечитали конфиг): прежний тогда молчит
local function live() return tacto_game == G and G.on end
local wave, big = 0, {}
if hl.on then
    pcall(hl.on, "workspace.active", function(w) if tacto_game == G and w and not w.special and w.monitor and key(w) ~= G.NAME then G.from[w.monitor.name] = key(w) end end)
    -- Игра открылась: везём к ней экран. Окно, которое Hyprland поставил плиткой: растянуть на весь экран, сама она об этом не знает. Плавающее не трогаем
    pcall(hl.on, "window.open", function(w)
        if not live() or not G.is(w) then return end; wave = wave + 1; big[w.address] = os.time()
        if w.workspace and key(w.workspace) == G.NAME then fly(G.NAME); hl.dispatch(hl.dsp.focus({ window = sel(w) })) end
        if G.full and not w.floating and (w.fullscreen or 0) < 2 and sure(w) then hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 2, client = 0, action = "set", window = sel(w) })) end
    end)
    -- Лаунчер закрывается раньше, чем открылась игра: после короткоживущего окна ждём её подольше, чтобы экран не прыгал туда и обратно
    pcall(hl.on, "window.close", function(w)
        if not live() or not G.is(w) then return end; wave = wave + 1; local my, since = wave, os.time() - (big[w.address] or 0); big[w.address] = nil
        hl.timer(function() if my == wave and live() and not games() then G.back() end end, { timeout = since < 40 and not ((w.fullscreen or 0) >= 2 and since > 10) and 2500 or 350, type = "oneshot" })
    end)
end
return G
