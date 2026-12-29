-- Список сочетаний tacto для снимка tools/binds.txt: клавиши, подпись, действие. Зовёт tools/defaults.sh, Hyprland не нужен.
local function show(v)
    if type(v) == "table" then local t = {}; for k, x in pairs(v) do t[#t + 1] = tostring(k) .. "=" .. show(x) end; table.sort(t); return "{" .. table.concat(t, ",") .. "}" end
    return type(v) == "function" and "function" or tostring(v)
end
local function dsp(path)
    return setmetatable({}, { __index = function(_, k) return dsp(path == "" and k or path .. "." .. k) end,
        __call = function(_, ...) local a = {}; for _, v in ipairs({ ... }) do a[#a + 1] = show(v) end; return path .. "(" .. table.concat(a, ", ") .. ")" end })
end
local none; none = setmetatable({}, { __index = function() return none end, __call = function() return none end })
hl = setmetatable({ dsp = dsp("") }, { __index = function() return none end })
dofile("hypr/live.lua")
local out = {}
for _, b in ipairs(tacto_keys.all) do out[#out + 1] = table.concat({ b.id, b.keys and tacto_keys.same(b.keys) or "-", b.flags.description or "", type(b.was or b.act) == "string" and (b.was or b.act) or "function" }, "\t") end
-- Привычная раскладка поверх прежней: строки со стрелкой. Прежние строки остаются, по ним живёт «Прежняя раскладка»
for _, b in ipairs(tacto_keys.all) do if b.home ~= b.keys then out[#out + 1] = table.concat({ "→" .. b.id, b.home and tacto_keys.same(b.home) or "-", b.flags.description or "", type(b.was or b.act) == "string" and (b.was or b.act) or "function" }, "\t") end end
table.sort(out); print(table.concat(out, "\n"))
