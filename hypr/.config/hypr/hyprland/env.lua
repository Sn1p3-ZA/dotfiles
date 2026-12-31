-- https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

-- update-system, desktop-doctor and the like, also in a terminal
local bin = os.getenv("HOME") .. "/.local/bin"
local path = os.getenv("PATH") or "/usr/local/bin:/usr/bin"
if not (":" .. path .. ":"):find(":" .. bin .. ":", 1, true) then
    hl.env("PATH", bin .. ":" .. path)
end

hl.env("XCURSOR_THEME", "X-Bibata-Modern-Ice")
hl.env("XCURSOR_SIZE", "24")
hl.env("GTK_CURSOR_THEME", "X-Bibata-Modern-Ice")
hl.env("HYPRCURSOR_THEME", "Bibata-Modern-Ice")
hl.env("HYPRCURSOR_SIZE", "24")
