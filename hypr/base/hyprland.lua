-- Базовый конфиг Hyprland, который положил установщик tacto. Он твой: меняй что угодно, обновления его не трогают.
-- The base Hyprland config installed by tacto. It is yours to edit, updates never touch it.
-- https://wiki.hypr.land/Configuring/
-- Отступы, рамки, скругления и размытие задаёт tacto: Super+Z, раздел «Окна».

require("config.binds")          -- горячие клавиши, их проще менять в настройках tacto

hl.monitor({ output = "", mode = "preferred", position = "auto", scale = "auto" })

hl.env("XCURSOR_SIZE", "24")
hl.env("HYPRCURSOR_SIZE", "24")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
--nvidia hl.env("LIBVA_DRIVER_NAME", "nvidia")
--nvidia hl.env("__GLX_VENDOR_LIBRARY_NAME", "nvidia")

hl.on("hyprland.start", function ()
    -- Без этого программы из меню и порталы не знают, где экран
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE")
    -- Свои программы при входе добавляй сюда: hl.exec_cmd("программа")
end)

hl.config({
    input = {
        kb_layout = "@LAYOUT@",
        kb_variant = "@VARIANT@",
        kb_options = "@OPTIONS@",
        touchpad = { natural_scroll = true },
    },
    general = { layout = "dwindle", resize_on_border = true },
    dwindle = { preserve_split = true },
    misc = { force_default_wallpaper = 0, disable_hyprland_logo = true, disable_splash_rendering = true },
})

hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })

hl.curve("out",  { type = "bezier", points = { { 0.23, 1 }, { 0.32, 1 } } })
hl.curve("soft", { type = "spring", mass = 1, stiffness = 238, damping = 24 })
hl.animation({ leaf = "windows",    enabled = true, speed = 4.5, spring = "soft" })
hl.animation({ leaf = "windowsIn",  enabled = true, speed = 4,   spring = "soft", style = "popin 88%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2,   bezier = "out",  style = "popin 92%" })
hl.animation({ leaf = "border",     enabled = true, speed = 5,   bezier = "out" })
hl.animation({ leaf = "fade",       enabled = true, speed = 3,   bezier = "out" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 4,   bezier = "out",  style = "slidefade 12%" })

hl.window_rule({ name = "suppress-maximize-events", match = { class = ".*" }, suppress_event = "maximize" })
hl.window_rule({ name = "fix-xwayland-drags", match = { class = "^$", title = "^$", xwayland = true, float = true, fullscreen = false, pin = false }, no_focus = true })
