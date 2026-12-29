-- Горячие клавиши, которые можно менять из окна настроек. Подключает live.lua, оболочка зовёт tacto_keys.
-- Сами сочетания лежат в файлах Hyprland, здесь только их список вместе с действиями. Что поменял пользователь,
-- приходит из ~/.config/tacto/keys.lua: слева исходное сочетание, справа новое или false (без клавиш).
-- Привычная раскладка: K.move и K.fresh говорят, где действию стоять теперь. Имя действия (id) остаётся прежним, поэтому
-- правки человека держатся за него и после переезда. «Прежняя раскладка» это та же таблица без переездов.
local K = { all = {}, moved = {}, old = false, tap = true }
local names = { SUPER = "super", WIN = "super", LOGO = "super", MOD4 = "super", META = "super", CTRL = "ctrl", CONTROL = "ctrl", ALT = "alt", MOD1 = "alt", SHIFT = "shift" }

-- Одно написание на сочетание: "SHIFT + SUPER + Q" и "super+shift+q" это одно и то же
local function norm(k)
    local has, key = {}, ""
    for part in k:gmatch("[^+]+") do
        local p = part:match("^%s*(.-)%s*$"); local m = names[p:upper()]
        if m then has[m] = true else key = p:lower() end
    end
    return (has.super and "super+" or "") .. (has.ctrl and "ctrl+" or "") .. (has.alt and "alt+" or "") .. (has.shift and "shift+" or "") .. key
end
K.norm = norm

-- Клавишу можно записать и кодом, и знаком. Для Hyprland это разные сочетания, а нажимается одно и то же
local byCode, codeOf = { [9] = "escape", [20] = "minus", [21] = "equal", [22] = "backspace", [23] = "tab", [34] = "bracketleft", [35] = "bracketright", [36] = "return", [47] = "semicolon", [48] = "apostrophe", [49] = "grave",
    [51] = "backslash", [59] = "comma", [60] = "period", [61] = "slash", [65] = "space", [95] = "f11", [96] = "f12", [107] = "print", [110] = "home", [111] = "up", [112] = "prior", [113] = "left", [114] = "right", [115] = "end", [116] = "down", [117] = "next", [119] = "delete" }, {}
for _, r in ipairs({ { "1234567890", 10 }, { "qwertyuiop", 24 }, { "asdfghjkl", 38 }, { "zxcvbnm", 52 } }) do for i = 1, #r[1] do byCode[r[2] + i - 1] = r[1]:sub(i, i) end end
for i = 1, 10 do byCode[66 + i] = "f" .. i end
for c, n in pairs(byCode) do codeOf[n] = c end
local function same(k) return (norm(k):gsub("code:(%d+)$", function(c) return byCode[tonumber(c)] or ("code:" .. c) end)) end
K.same = same
local function forget(k)
    local n = same(k)
    for i = #K.all, 1, -1 do local b = K.all[i]; if b.keys and same(b.keys) == n then table.remove(K.all, i) end end
end
-- Снять с клавиш всё, как бы это ни было записано. Hyprland сравнивает запись, а не клавиши: "SHIFT + SUPER + W" и
-- "SUPER + SHIFT + W" для него разные, и без перебора сработали бы обе команды
local words = { super = { "SUPER", "WIN", "LOGO", "MOD4", "META" }, ctrl = { "CTRL", "CONTROL" }, alt = { "ALT", "MOD1" }, shift = { "SHIFT" } }
local function wipe(k)
    local mods, key = {}, nil
    for part in same(k):gmatch("[^+]+") do if words[part] then mods[#mods + 1] = part else key = part end end
    if not key then hl.unbind(k); return end
    local function go(left, head)
        if #left == 0 then hl.unbind(head .. key); if codeOf[key] then hl.unbind(head .. "code:" .. codeOf[key]) end return end
        for i = 1, #left do
            local rest = {}; for j = 1, #left do if j ~= i then rest[#rest + 1] = left[j] end end
            for _, w in ipairs(words[left[i]]) do go(rest, head .. w .. " + ") end
        end
    end
    go(mods, "")
end
-- Есть ли такое сочетание в прочитанных файлах
function K.has(k)
    local n = same(k); for _, b in ipairs(K.all) do if b.keys and same(b.keys) == n then return true end end
    return false
end
local function add(id, k, act, flags, cmd, near, own)
    local same = 1; for _, b in ipairs(K.all) do if b.first == id then same = same + 1 end end
    K.all[#K.all + 1] = { id = same > 1 and id .. "#" .. same or id, first = id, keys = k, now = k, act = act, flags = flags or {}, cmd = cmd, near = near, own = own }
end

-- Прочитать файл с сочетаниями ещё раз, ничего не назначая: так узнаём действия, которые Hyprland уже назначил
-- Заодно запоминаем, какие из них ведут на соседний стол («m+1», «e-1» и другие), а какие закрывают или уносят окно в фокусе: их возьмёт spaces.lua
function K.read(path)
    local cmds, near, own = setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" }), setmetatable({}, { __mode = "k" })
    local function mark(d, o, move) local s = type(o) == "table" and type(o.workspace) == "string" and o.follow ~= false and o.workspace:match("^[mer]?([+-])1$"); if s then near[d] = { d = s == "+" and 1 or -1, move = move } end return d end
    local function mine_(d, o, what) if type(o) ~= "table" or not o.window then own[d] = what end return d end
    local window = setmetatable({ move = function(o, ...) local d = mark(hl.dsp.window.move(o, ...), o, true); return type(o) == "table" and o.workspace and mine_(d, o, "move") or d end,
        close = function(o, ...) return mine_(hl.dsp.window.close(o, ...), o, "close") end, kill = function(o, ...) return mine_(hl.dsp.window.kill(o, ...), o, "close") end }, { __index = hl.dsp.window })
    local dsp = setmetatable({ window = window, focus = function(o, ...) return mark(hl.dsp.focus(o, ...), o, false) end,
        exec_cmd = function(c, ...) local d = hl.dsp.exec_cmd(c, ...); cmds[d] = c; return d end }, { __index = hl.dsp })
    local mine = setmetatable({ dsp = dsp, unbind = forget, bind = function(k, act, flags) add(norm(k), k, act, flags, cmds[act], near[act], own[act]) end }, { __index = hl })
    local f = loadfile(path, "t", setmetatable({ hl = mine }, { __index = _G }))
    return f ~= nil and pcall(f)
end
-- Назначить своё вместо того, что стояло на этих клавишах
function K.put(k, act, flags)
    forget(k); wipe(k); hl.bind(k, act, flags); add(norm(k), k, act, flags)
end
-- Одно ли действие стоит на этих клавишах
function K.alone(b) local n, c = same(b.keys), 0; for _, o in ipairs(K.all) do if o.keys and same(o.keys) == n then c = c + 1 end end return c == 1 end
local function kind(act) return tostring(act):match("^HL%.Dispatcher%((.*)%)$") or type(act) end
-- То же действие, но с проверкой перед ним: в списке сочетаний оно выглядит как раньше
function K.wrap(b, f)
    b.kind = b.kind or kind(b.act); b.was = b.was or b.act
    if b.keys then K.swap(b, f, b.flags.description) else b.act = f end
end
-- Те же клавиши и то же место в списке, но действие другое
function K.swap(b, act, what)
    local f = {}; for k, v in pairs(b.flags) do f[k] = v end; f.description = what
    wipe(b.keys); hl.bind(b.keys, act, f); b.act, b.flags, b.now = act, f, b.keys
end
-- Действие, у которого пока нет клавиш
function K.spare(id, act, flags) add(id, false, act, flags) end

-- Переезд: действие id теперь на клавишах k, false значит «без клавиш». is: каким должно быть действие, если оно из файла человека
function K.move(id, k, is)
    for _, b in ipairs(K.all) do
        if (b.id == id or b.id == "tacto:" .. id) and (not is or (b.kind or kind(b.was or b.act)):find(is, 1, true) or type(b.was or b.act) == "string" and (b.was or b.act):find(is, 1, true)) then
            b.habit = k; if is and b.keys then K.moved[same(b.keys)] = true end; return b
        end
    end
end
-- Новое действие. always: клавиша раньше была свободна, поэтому остаётся за ним и в прежней раскладке
function K.fresh(id, k, act, flags, always) K.spare(id, act, flags); local b = K.all[#K.all]; b.habit = k; b.always = always end

-- Куда действию встать само, без правок человека. Клавишу, которую занял он сам, переезд не отбирает: действие остаётся на
-- прежней, а кто ехал на неё, тоже остаётся
local function settle(map)
    local taken, go = {}, {}
    for k, v in pairs(K.keep or {}) do if v then taken[k] = true end end
    for _, b in ipairs(K.all) do
        local w = map[b.id]
        if w then taken[same(w)] = true
        elseif w == nil and b.habit ~= nil and (not K.old or b.always) then go[#go + 1] = b
        elseif w == nil and b.keys then taken[same(b.keys)] = true end
        b.home = b.keys
    end
    local again = true
    while again do
        again = false
        for i = #go, 1, -1 do local b = go[i]
            if b.habit and taken[same(b.habit)] then table.remove(go, i); if b.keys then taken[same(b.keys)] = true end; again = true end
        end
    end
    for _, b in ipairs(go) do b.home = b.habit end
end

function K.apply(map)
    K.old = map["@layout"] == "old"; K.tap = map["@tap"] ~= false
    settle(map)
    local hit = {}
    for _, b in ipairs(K.all) do
        b.want = map[b.id]; if b.want == nil then b.want = b.home end
        if b.now and b.want ~= b.now then hit[norm(b.now)] = b.now end
    end
    for _, k in pairs(hit) do hl.unbind(k) end
    -- Снятие убирает всё, что было на клавишах, поэтому соседей по ним возвращаем
    for _, b in ipairs(K.all) do
        if b.want and (b.want ~= b.now or hit[norm(b.now)]) then
            local ok, made = pcall(hl.bind, b.want, b.act, b.flags)
            if not (ok and made) then b.want = b.home; if b.want then hl.bind(b.want, b.act, b.flags) end end   -- такой клавиши нет
        end
        b.now = b.want
    end
end
function K.load(path)
    local ok, map = pcall(dofile, path)
    K.apply(ok and type(map) == "table" and map or {})
end
-- Для оболочки: имя, исходное (с учётом раскладки) сочетание, вид действия, служебное ли, команда, подпись
function K.dump()
    local out = {}
    for _, b in ipairs(K.all) do
        out[#out + 1] = table.concat({ b.id, b.home or "", b.kind or kind(b.act), b.flags.non_consuming and "1" or "", (b.cmd or ""):gsub("%s", " "), b.flags.description or "" }, "\t")
    end
    return table.concat(out, "\n")
end
return K
