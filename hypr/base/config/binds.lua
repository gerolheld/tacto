-- Горячие клавиши. Проще менять их в настройках tacto: Super+Z, раздел «Горячие клавиши». Этот файл tacto только читает.
-- Сочетания самой оболочки (Super+R, Super+V, Super+A, Super+цифра и другие) лежат не здесь, а в ~/.config/quickshell/tacto/hypr/live.lua
local M = "SUPER"

-- Программы
hl.bind(M .. " + Return", hl.dsp.exec_cmd("kitty"), { description = "Терминал" })
hl.bind(M .. " + E", hl.dsp.exec_cmd("xdg-open \"$HOME\""), { description = "Файлы" })
hl.bind(M .. " + W", hl.dsp.exec_cmd("b=$(xdg-settings get default-web-browser); [ -n \"$b\" ] && gtk-launch \"$b\" || xdg-open https://"), { description = "Браузер" })

-- Окна
hl.bind(M .. " + Q", hl.dsp.window.close())
hl.bind(M .. " + Escape", hl.dsp.exec_cmd("hyprctl kill"))
hl.bind(M .. " + F", hl.dsp.window.fullscreen())
hl.bind(M .. " + D", hl.dsp.window.fullscreen({ mode = 1 }))
hl.bind(M .. " + ALT + Space", hl.dsp.window.float({ action = "toggle" }))
hl.bind(M .. " + J", hl.dsp.layout("togglesplit"))
hl.bind(M .. " + Tab", hl.dsp.window.cycle_next())
hl.bind("ALT + Tab", hl.dsp.window.cycle_next())
for key, dir in pairs({ Left = "left", Right = "right", Up = "up", Down = "down" }) do
    hl.bind(M .. " + " .. key, hl.dsp.focus({ direction = dir }))
    hl.bind(M .. " + SHIFT + " .. key, hl.dsp.window.move({ direction = dir }))
end
hl.bind(M .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(M .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Рабочие столы
hl.bind(M .. " + CONTROL + Right", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(M .. " + CONTROL + Left", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(M .. " + CONTROL + Down", hl.dsp.focus({ workspace = "emptym" }))
hl.bind(M .. " + CONTROL + SHIFT + Right", hl.dsp.window.move({ workspace = "m+1" }))
hl.bind(M .. " + CONTROL + SHIFT + Left", hl.dsp.window.move({ workspace = "m-1" }))
hl.bind(M .. " + mouse_up", hl.dsp.focus({ workspace = "m+1" }))
hl.bind(M .. " + mouse_down", hl.dsp.focus({ workspace = "m-1" }))
hl.bind(M .. " + S", hl.dsp.workspace.toggle_special("magic"))
hl.bind(M .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special:magic" }))

-- Звук и прочее
hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { locked = true, repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), { locked = true })
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), { locked = true })
hl.bind(M .. " + Space", hl.dsp.exec_cmd("hyprctl switchxkblayout all next"))
hl.bind(M .. " + P", hl.dsp.exec_cmd("hyprpicker -a -n"))
