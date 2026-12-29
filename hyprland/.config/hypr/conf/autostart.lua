-- Autostart configuration
-- See https://wiki.hypr.land/Configuring/Basics/Autostart/

-- Autostart necessary processes (like notifications daemons, status bars, etc.)
-- Or execute your favorite apps at launch like this:
--
-- hl.on("hyprland.start", function ()
--   hl.exec_cmd(terminal)
--   hl.exec_cmd("nm-applet")
--   hl.exec_cmd("waybar & hyprpaper & firefox")
-- end)

-- Per-window CapsLock manager (requires ydotool + ydotoold)
hl.on("hyprland.start", function()
	hl.exec_cmd("~/.config/hypr/scripts/capslock-per-window.sh &")
end)

hl.on("hyprland.start", function()
	hl.exec_cmd("hyprctl setcursor Breeze 24")
end)

--hl.on("hyprland.start", function()
--  hl.exec_cmd("hypridle")
--end)

hl.on("hyprland.start", function()
	hl.exec_cmd("awww-daemon &")
end)

hl.on("hyprland.start", function()
	hl.exec_cmd("qs -p ~/.config/quickshell")
end)

hl.on("hyprland.start", function()
	hl.exec_cmd("systemctl --user start hyprpolkitagent.service")
end)

hl.on("hyprland.start", function()
	hl.exec_cmd("systemctl --user start orbit.service")
end)

hl.on("hyprland.start", function()
	hl.exec_cmd("systemctl --user start voxtype.service")
end)

hl.on("hyprland.start", function()
	hl.exec_cmd("wl-paste --type text --watch cliphist store")
end)

hl.on("hyprland.start", function()
	hl.exec_cmd("wl-paste --type image --watch cliphist store")
end)

hl.on("hyprland.start", function()
	hl.exec_cmd("wal -R && hyprctl reload")
end)

hl.on("hyprland.start", function()
	hl.exec_cmd("batteryNotify")
end)

hl.on("hyprland.start", function()
	hl.exec_cmd(
		"dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP HYPRLAND_INSTANCE_SIGNATURE && systemctl --user restart xdg-desktop-portal-hyprland xdg-desktop-portal"
	)
end)

--[[hl.on("hyprland.start", function()
	hl.exec_cmd("swaync")
end)]]
--
