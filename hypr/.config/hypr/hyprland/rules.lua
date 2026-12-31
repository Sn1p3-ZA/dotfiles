-- https://wiki.hypr.land/Configuring/Basics/Window-Rules/

hl.window_rule({
    name = "suppress-maximize-events",
    match = { class = ".*" },
    suppress_event = "maximize",
})

hl.window_rule({
    name = "fix-xwayland-drags",
    match = {
        class = "^$",
        title = "^$",
        xwayland = true,
        float = true,
        fullscreen = false,
        pin = false,
    },
    no_focus = true,
})

hl.window_rule({
    name = "artcraft-launcher",
    match = { class = "^(ai\\.storyteller\\.artcraft-launcher)$" },
    float = true,
    center = true,
    size = "1100 760",
})

hl.window_rule({
    name = "shell-settings",
    match = { class = "^(org\\.quickshell)$", title = "^(Settings)$" },
    float = true,
    center = true,
    size = "900 640",
})

hl.window_rule({
    name = "screenshot-editor",
    match = { class = "^(com\\.gabm\\.satty)$" },
    float = true,
    center = true,
})

-- Open and save dialogs, and "Are you sure" windows
hl.window_rule({
    name = "file-dialogs",
    match = { class = "^(xdg-desktop-portal-gtk)$" },
    float = true,
    center = true,
    size = "1000 680",
})

hl.window_rule({
    name = "file-dialogs-in-apps",
    match = { title = "^(Open|Save|Select|Choose)( a| an)?( File| Files| Folder| Image| As)(…|\\.\\.\\.)?$" },
    float = true,
    center = true,
})

hl.window_rule({
    name = "modal-windows",
    match = { modal = true },
    float = true,
    center = true,
})

-- Small video in the corner, on every workspace
hl.window_rule({
    name = "picture-in-picture",
    match = { title = "^[Pp]icture.in.[Pp]icture$" },
    float = true,
    pin = true,
    keep_aspect_ratio = true,
    no_initial_focus = true,
    size = { "monitor_w * 0.25", "monitor_h * 0.25" },
    move = { "monitor_w * 0.75 - 20", "monitor_h * 0.75 - 20" },
})

-- Everything Steam opens besides its main window: friends, settings, pop-ups
hl.window_rule({
    name = "steam-extra-windows",
    match = { class = "^(steam)$", title = "negative:^(Steam|Steam Big Picture Mode|)$" },
    float = true,
})

hl.workspace_rule({ workspace = "special:scratchpad", gaps_out = 80 })

-- Quickshell tags games. Tearing also needs gaming mode, which allows it.
hl.window_rule({
    name = "games",
    match = { tag = "game" },
    immediate = true,
})
