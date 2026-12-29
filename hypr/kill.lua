-- Закрыть зависшее окно щелчком (Super+Esc). Вместо «hyprctl kill»: тот убивает весь процесс под мышью, а настройки, панель, док
-- и обои у tacto один процесс, и промах уносил всю оболочку. Здесь окно убивается то же, а tacto не трогаем: её настройки
-- просто закрываются, щелчок мимо окон ничего не делает. Работает и без оболочки: она только рисует подпись.
local X, on, turn = {}, false, 0
local function run(d) pcall(hl.dispatch, d) end
local function shells() -- процессы tacto: чьи слои на экране
    local p = {}; for _, l in ipairs(hl.get_layers() or {}) do if (l.namespace or ""):match("^tacto%-") then p[l.pid] = true end end
    return p
end
-- Окно под мышью: что нарисовано выше, то и берём
function X.at(c)
    local best, top
    for _, w in ipairs(hl.get_windows() or {}) do
        if w.mapped and w.visible and not w.hidden and c.x >= w.at.x and c.y >= w.at.y and c.x < w.at.x + w.size.x and c.y < w.at.y + w.size.y then
            local special = w.workspace and tostring(w.workspace.name):match("^special") and 4 or 0
            local r = (w.pinned and 8 or 0) + special + ((w.fullscreen or 0) > 0 and 2 or w.floating and (w.allowed_over_fullscreen and 3 or 1) or 0)
            if not best or r > top or r == top and w.focus_history_id < best.focus_history_id then best, top = w, r end
        end
    end
    return best
end
function X.stop()
    if not on then return end
    on = false; turn = turn + 1; run(hl.dsp.submap("reset")); run(hl.dsp.event("tacto-kill-off"))
end
local function shot()
    if not on then return end
    local c = hl.get_cursor_pos(); local w = c and X.at(c); X.stop()
    if not w then return end
    local s = "address:" .. w.address
    if shells()[w.pid] then run(hl.dsp.window.close({ window = s })) else run(hl.dsp.window.kill({ window = s })) end
end
function X.start()
    if on then X.stop(); return end
    on = true; turn = turn + 1; local mine = turn
    run(hl.dsp.submap("tacto-kill")); run(hl.dsp.event("tacto-kill-on"))
    hl.timer(function() if on and turn == mine then X.stop() end end, { timeout = 10000, type = "oneshot" })   -- забыли: мышь и клавиши вернутся сами
end
hl.define_submap("tacto-kill", function()
    local any = { ignore_mods = true }
    hl.bind("mouse:272", shot, any); hl.bind("mouse:273", X.stop, any); hl.bind("Escape", X.stop, any)
end)
-- Сочетание человека остаётся на своих клавишах, меняется только действие
function X.adopt(K) for _, b in ipairs(K.all) do if b.cmd and b.cmd:match("^%s*hyprctl%s+kill%s*$") and K.alone(b) then K.wrap(b, X.start) end end end
return X
