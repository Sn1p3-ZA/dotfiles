#!/usr/bin/env lua
-- lua shortcuts.lua ~/.config/hypr
-- Prints the shortcuts written in keybinds.lua as JSON lines, before the user's changes.
-- It runs that file with a Hyprland that does nothing.
local folder = arg[1]
package.path = folder .. "/?.lua"

local nothing
nothing = setmetatable({}, {
    __index = function() return nothing end,
    __call = function() return nothing end,
})
hl = nothing

local function quote(text)
    return '"' .. text:gsub('[%c"\\]', function(c) return ("\\u%04x"):format(c:byte()) end) .. '"'
end

function LIST_SHORTCUT(keys, description, fixed)
    print(('{"keys":%s,"description":%s,"fixed":%s}'):format(quote(keys), quote(description or ""), tostring(fixed == true)))
end

dofile(folder .. "/hyprland/keybinds.lua")
