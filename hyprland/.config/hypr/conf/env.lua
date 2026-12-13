-- Environment variables
-- See https://wiki.hypr.land/Configuring/Advanced-and-Cool/Environment-variables/

-- Cursor env vars are now in conf/cursor.lua

-- Make user-local binaries (pywal16, batteryNotify, themeSwitcher, ...)
-- available to every process Hyprland launches, including when Hyprland is
-- started by a display manager that does not inherit the login shell PATH.
local home = os.getenv("HOME") or ""
local current_path = os.getenv("PATH") or "/usr/local/bin:/usr/bin:/bin"
hl.env("PATH", home .. "/.local/bin:" .. current_path)
