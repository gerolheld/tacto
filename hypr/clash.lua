-- Какие сочетания пользователя займёт tacto. Зовёт установщик: Hyprland --verify-config --config <файл, который делает dofile сюда>.
-- Ничего не назначает и не запускает: вместо hl подставлены заглушки, которые только записывают.
-- Нужны TACTO_CLASH_OUT (куда писать), TACTO_CLASH_CONF (папка hypr пользователя), TACTO_CLASH_SRC (папка hypr проверяемой tacto).
-- TACTO_CLASH_MAP: keys.lua с тем, что человек сам поменял в настройках. Нужен при обновлении.
local out, conf, src, mapped = os.getenv("TACTO_CLASH_OUT"), os.getenv("TACTO_CLASH_CONF"), os.getenv("TACTO_CLASH_SRC"), os.getenv("TACTO_CLASH_MAP")
local real = hl
local K = dofile((debug.getinfo(1, "S").source:match("^@(.*/)") or (src .. "/")) .. "keys.lua")
local same, layout = K.same, nil

-- Любая вложенность, любой вызов. Действие превращается в текст, по нему видно, то же самое это или другое
local function show(v)
    if type(v) == "table" then
        local t = {}; for k, x in pairs(v) do t[#t + 1] = tostring(k) .. "=" .. show(x) end; table.sort(t); return "{" .. table.concat(t, ",") .. "}"
    end
    return type(v) == "function" and "function" or tostring(v)
end
local function dsp(path)
    return setmetatable({}, { __index = function(_, k) return dsp(path == "" and k or path .. "." .. k) end,
        __call = function(_, ...) local a = {}; for _, v in ipairs({ ... }) do a[#a + 1] = show(v) end; return path .. "(" .. table.concat(a, ", ") .. ")" end })
end
local none; none = setmetatable({}, { __index = function() return none end, __call = function() return none end })

local function record(into)
    local mock = { dsp = dsp("") }
    function mock.bind(k, act, flags) if type(k) == "string" then into[same(k)] = { keys = k, act = type(act) == "string" and act or "function", what = type(flags) == "table" and flags.description or "" } end; return none end
    function mock.config(t) local i = type(t) == "table" and t.input; if type(i) == "table" and type(i.kb_layout) == "string" then layout = i.kb_layout end; return none end
    function mock.unbind(k) if type(k) == "string" then into[same(k)] = nil end end
    return setmetatable(mock, { __index = function(_, k) if k:match("^get_") or k == "version" then return real[k] end; return none end })
end

-- Сочетания пользователя. Наша строка в его файле пропускается, если tacto уже стоит
local his, ours = {}, {}
package.path = conf .. "/?.lua;" .. conf .. "/?/init.lua;" .. package.path
local f = io.open(conf .. "/hyprland.lua"); local text = f:read("a"); f:close()
text = text:gsub("[^\n]*%-%- tacto/hypr[^\n]*", "")
hl = record(his)
local chunk, why = load(text, "@" .. conf .. "/hyprland.lua"); local ok = chunk ~= nil
if chunk then ok, why = pcall(chunk) end
if mapped and mapped ~= "" then
    local good, map = pcall(dofile, mapped)
    if good and type(map) == "table" then for _, k in pairs(map) do if type(k) == "string" then his[same(k)] = his[same(k)] or { keys = k, act = "keys.map", what = "tacto" } end end end
end
local first = layout
hl = record(ours)
tacto_clash = true        -- листание столов из файлов человека tacto не отбирает, а ведёт своим путём на тех же клавишах: это не спор
local ok2, why2 = pcall(dofile, src .. "/live.lua")
hl = real

local w = io.open(out, "w")
if not ok then w:write("!\t", (tostring(why):gsub("%s+", " ")), "\n") end
if not ok2 then w:write("!!\t", (tostring(why2):gsub("%s+", " ")), "\n") end
if first then w:write("~\t", first, "\n") end
local list = {}      -- moved: прежнее действие человека никуда не делось, оно переехало по привычной раскладке
for k, o in pairs(ours) do local h = his[k]; if h and h.act ~= o.act and not (tacto_keys and tacto_keys.moved[k]) and not (o.what == "Показать Caps Lock и Num Lock") then list[#list + 1] = table.concat({ K.norm(o.keys), h.keys, o.what, (h.what ~= "" and h.what or h.act):gsub("%s+", " "):sub(1, 90) }, "\t") end end
table.sort(list); for _, l in ipairs(list) do w:write(l, "\n") end
w:write("=\n"); w:close()
