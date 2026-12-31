-- Песочница разработки: вложенный Hyprland. Живой конфиг не подключает и не трогает.
hl.monitor({ output = "", mode = "1280x720@100", position = "auto", scale = "1" })
hl.config({
    input = { kb_layout = "us,ru" },
    general = { gaps_in = 3, gaps_out = 8, border_size = 1 },
    decoration = { rounding = 14 },
    misc = { enable_anr_dialog = false, disable_hyprland_logo = true, disable_splash_rendering = true },
    ecosystem = { no_update_news = true, no_donation_nag = true },
})

-- Виртуальный экран размером с настоящий монитор. Рисует, даже когда окно песочницы скрыто или монитор погашен.
-- Создаётся командой: tools/nested-run.sh hyprctl output create headless tacto-test
hl.monitor({ output = "tacto-test", mode = "1920x1080@100", position = "auto", scale = "1" })

-- Сочетания для просмотра. Super забирает живой сеанс, поэтому здесь те же буквы, но с Alt.
for k, n in pairs({ R = "launcher", A = "quick", X = "dash", I = "settings", V = "clipboard", period = "emoji", C = "power", B = "dock", N = "island", S = "shotArea", Tab = "overview", G = "game" }) do
    hl.bind("ALT + " .. k, hl.dsp.global("tacto:" .. n))
end
for d = 1, 9 do
    hl.bind("ALT + code:" .. (9 + d), function() tacto_spaces.visit(d) end)
    hl.bind("ALT + SHIFT + code:" .. (9 + d), function() hl.dispatch(tacto_spaces.send(d)) end)
end
tacto_spaces = dofile((debug.getinfo(1, "S").source:match("^@(.*/)") or "hypr/") .. "spaces.lua")
tacto_mini = dofile((debug.getinfo(1, "S").source:match("^@(.*/)") or "hypr/") .. "mini.lua")
tacto_game = dofile((debug.getinfo(1, "S").source:match("^@(.*/)") or "hypr/") .. "game.lua")
hl.bind("ALT + O", function() tacto_mini.toggle() end)
hl.bind("ALT + D", hl.dsp.window.fullscreen({ mode = 1 }))
hl.bind("ALT + mouse_down", function() tacto_spaces.roll(true) end)
hl.bind("ALT + mouse_up", function() tacto_spaces.roll(false) end)
hl.bind("ALT + CONTROL + Right", function() tacto_spaces.step(1) end)
hl.bind("ALT + CONTROL + Left", function() tacto_spaces.step(-1) end)
hl.bind("ALT + Return", hl.dsp.exec_cmd("kitty --config NONE bash --norc"))
hl.bind("ALT + Q", hl.dsp.window.close())
hl.bind("ALT + F", hl.dsp.window.fullscreen())
hl.bind("ALT + mouse:272", hl.dsp.window.drag())

-- Настройки окон и столов, которые пишет оболочка песочницы: как в живом сеансе
local own = (os.getenv("TACTO_CONFIG_DIR") or "") .. "/hypr.lua"
local f = io.open(own); if f then f:close(); dofile(own) end
