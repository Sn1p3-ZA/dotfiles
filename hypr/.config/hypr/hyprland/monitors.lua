-- https://wiki.hypr.land/Configuring/Basics/Monitors/

-- Any monitor: its preferred mode, next to the others. Settings > Displays changes one,
-- and Quickshell writes that to displays.lua, which wins over this.
hl.monitor({
    output = "",
    mode = "preferred",
    position = "auto",
    scale = "auto",
})
