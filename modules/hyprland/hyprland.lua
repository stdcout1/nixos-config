local mainMod = "SUPER"

hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = "auto",
})

hl.config({
    general = {
        border_size = 2,
        col = {
            active_border = "rgb(333333)",
            inactive_border = "rgb(222222)",
        },
        gaps_in = 1,
        gaps_out = 1,
        layout = "master",
    },
    input = {
        kb_layout = "us",
        kb_variant = "",
        kb_model = "",
        kb_options = "",
        kb_rules = "",
        follow_mouse = 1,
        touchpad = {
            natural_scroll = true,
        },
        sensitivity = 0,
    },
    cursor = {
        no_warps = true,
        inactive_timeout = 10,
    },
    decoration = {
        rounding = 0,
        dim_inactive = true,
        dim_strength = 0.2,
    },
    animations = {
        enabled = true,
    },
    master = {
        new_on_top = true,
    },
    misc = {
        disable_hyprland_logo = true,
        disable_splash_rendering = true,
    },
    binds = {
        allow_workspace_cycles = true,
    },
})

hl.animation({ leaf = "workspaces", enabled = true, speed = 3, bezier = "default" })
hl.animation({ leaf = "windows", enabled = true, speed = 3, bezier = "default", style = "slide" })
hl.animation({ leaf = "border", enabled = true, speed = 3, bezier = "default" })
hl.animation({ leaf = "fade", enabled = true, speed = 3, bezier = "default" })

hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace",
})

hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("foot"))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("fuzzel"))
hl.bind(mainMod .. " + L", hl.dsp.exec_cmd("hyprlock"))
hl.bind(mainMod .. " + S", hl.dsp.exec_cmd([[fd -e pdf -e djvu -e epub . ~ | fuzzel -d --width 80 --prompt "Open with Zathura:" | xargs -r -d '\n' -I {} zathura "{}"]]))
hl.bind(mainMod .. " + O", hl.dsp.workspace.toggle_special())

hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen({ mode = "maximized", action = "set" }))
hl.bind(mainMod .. " + SHIFT + F", hl.dsp.window.fullscreen({ mode = "fullscreen", action = "set" }))
hl.bind(mainMod .. " + SHIFT + M", hl.dsp.exit())

hl.bind(mainMod .. " + CTRL + left", hl.dsp.focus({ monitor = "l" }))
hl.bind(mainMod .. " + CTRL + right", hl.dsp.focus({ monitor = "r" }))
hl.bind(mainMod .. " + CTRL + up", hl.dsp.focus({ monitor = "u" }))
hl.bind(mainMod .. " + CTRL + down", hl.dsp.focus({ monitor = "d" }))
hl.bind(mainMod .. " + SHIFT + CTRL + left", hl.dsp.window.move({ monitor = "l" }))
hl.bind(mainMod .. " + SHIFT + CTRL + right", hl.dsp.window.move({ monitor = "r" }))
hl.bind(mainMod .. " + SHIFT + CTRL + up", hl.dsp.window.move({ monitor = "u" }))
hl.bind(mainMod .. " + SHIFT + CTRL + down", hl.dsp.window.move({ monitor = "d" }))

hl.bind(mainMod .. " + SPACE", hl.dsp.group.toggle())
hl.bind(mainMod .. " + comma", hl.dsp.window.move({ into_group = "left" }))
hl.bind(mainMod .. " + period", hl.dsp.window.move({ out_of_group = true }))
hl.bind(mainMod .. " + TAB", hl.dsp.group.next())
hl.bind(mainMod .. " + SHIFT + TAB", hl.dsp.group.prev())

hl.bind(mainMod .. " + R", hl.dsp.layout("orientationcycle left top right bottom"))
hl.bind(mainMod .. " + C", hl.dsp.window.center())
hl.bind(mainMod .. " + minus", hl.dsp.layout("splitratio -0.1"), { repeating = true })
hl.bind(mainMod .. " + equal", hl.dsp.layout("splitratio +0.1"), { repeating = true })
hl.bind(mainMod .. " + SHIFT + minus", hl.dsp.layout("swapwithmaster"))
hl.bind(mainMod .. " + SHIFT + equal", hl.dsp.layout("swapwithmaster"))

hl.bind("print", hl.dsp.exec_cmd("screenshot copysave output"))
hl.bind(mainMod .. " + print", hl.dsp.exec_cmd("screenshot copysave active"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.exec_cmd("screenshot copysave screen"))

hl.bind("XF86AudioRaiseVolume", hl.dsp.exec_cmd("wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), { repeating = true })
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), { repeating = true })
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"))
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set -10%"), { repeating = true })
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set +10%"), { repeating = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl --player playerctld play-pause"), { repeating = true })
hl.bind("XF86AudioNext", hl.dsp.window.cycle_next(), { repeating = true })
hl.bind("XF86AudioPrev", hl.dsp.window.cycle_next({ next = false }), { repeating = true })

hl.bind(mainMod .. " + SHIFT + P", hl.dsp.dpms({ action = "off" }))

hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "down" }))
hl.bind(mainMod .. " + home", hl.dsp.layout("focusmaster"))
hl.bind(mainMod .. " + SHIFT + left", hl.dsp.window.move({ direction = "left" }))
hl.bind(mainMod .. " + SHIFT + right", hl.dsp.window.move({ direction = "right" }))
hl.bind(mainMod .. " + SHIFT + up", hl.dsp.window.move({ direction = "up" }))
hl.bind(mainMod .. " + SHIFT + down", hl.dsp.window.move({ direction = "down" }))
hl.bind(mainMod .. " + U", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + I", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + SHIFT + U", hl.dsp.window.move({ workspace = "e-1", follow = false }))
hl.bind(mainMod .. " + SHIFT + I", hl.dsp.window.move({ workspace = "e+1", follow = false }))
hl.bind(mainMod .. " + CTRL + U", hl.dsp.workspace.move({ monitor = "-1" }))
hl.bind(mainMod .. " + CTRL + I", hl.dsp.workspace.move({ monitor = "+1" }))

for i = 1, 9 do
    local workspace = tostring(i + 1)
    hl.bind(mainMod .. " + " .. i, hl.dsp.focus({ workspace = workspace }))
    hl.bind(mainMod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = workspace }))
    hl.bind(mainMod .. " + CTRL + " .. i, hl.dsp.window.move({ workspace = workspace }))
end
hl.bind(mainMod .. " + 0", hl.dsp.focus({ workspace = "11" }))
hl.bind(mainMod .. " + SHIFT + 0", hl.dsp.window.move({ workspace = "11" }))

hl.bind(mainMod .. " + CTRL + TAB", hl.dsp.focus({ workspace = "previous" }))
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })
