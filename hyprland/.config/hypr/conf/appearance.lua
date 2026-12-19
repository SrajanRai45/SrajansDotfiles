-- Look and Feel configuration
-- Refer to https://wiki.hypr.land/Configuring/Basics/Variables/
-- Animations are now in conf/animations.lua

-- Window border colors come from pywal (~/.cache/wal/colors.lua),
-- falling back to the previous static colors if pywal hasn't run yet.
local wal = {}
do
	local home = os.getenv("HOME") or ""
	local ok, colors = pcall(dofile, home .. "/.cache/wal/colors.lua")
	if ok and type(colors) == "table" then
		wal = colors
	end
end

local active_border = { colors = { wal.color1 or "#db4b4b", wal.color4 or "#bb9af7" }, angle = 45 }
local inactive_border = wal.color0 and ("rgba(" .. wal.color0:gsub("#", "") .. "aa)") or "rgba(595959aa)"

hl.config({
	general = {
		gaps_in = 2,
		gaps_out = 5,

		border_size = 2,

		col = {
			active_border = active_border,
			inactive_border = inactive_border,
		},

		-- Set to true to enable resizing windows by clicking and dragging on borders and gaps
		resize_on_border = false,

		-- Please see https://wiki.hypr.land/Configuring/Advanced-and-Cool/Tearing/ before you turn this on
		allow_tearing = false,

		layout = "dwindle",
	},

	decoration = {
		rounding = 10,
		rounding_power = 2,

		-- Change transparency of focused and unfocused windows
		active_opacity = 0.90,
		inactive_opacity = 0.90,

		shadow = {
			enabled = true,
			range = 4,
			render_power = 3,
			color = 0xee1a1a1a,
		},

		blur = {
			enabled = true,
			size = 3,
			passes = 1,
			vibrancy = 0.1696,
		},
	},

	animations = {
		enabled = true,
	},
})

-- Smart gaps / No gaps when only
-- uncomment all if you wish to use that.
-- hl.workspace_rule({ workspace = "w[tv1]", gaps_out = 0, gaps_in = 0 })
-- hl.workspace_rule({ workspace = "f[1]",   gaps_out = 0, gaps_in = 0 })
-- hl.window_rule({
--     name  = "no-gaps-wtv1",
--     match = { float = false, workspace = "w[tv1]" },
--     border_size = 0,
--     rounding    = 0,
-- })
-- hl.window_rule({
--     name  = "no-gaps-f1",
--     match = { float = false, workspace = "f[1]" },
--     border_size = 0,
--     rounding    = 0,
-- })

--making xwayland 1X default scaling bug -- pixelated steam and spotify -- bug fix
hl.config({
	xwayland = {
		force_zero_scaling = true,
	},
})

-- See https://wiki.hypr.land/Configuring/Layouts/Dwindle-Layout/ for more
hl.config({
	dwindle = {
		preserve_split = true, -- You probably want this
	},
})

-- See https://wiki.hypr.land/Configuring/Layouts/Master-Layout/ for more
hl.config({
	master = {
		new_status = "master",
	},
})

-- See https://wiki.hypr.land/Configuring/Layouts/Scrolling-Layout/ for more
hl.config({
	scrolling = {
		fullscreen_on_one_column = true,
	},
})

-- Misc
-- See https://wiki.hypr.land/Configuring/Basics/Variables/
hl.config({
	misc = {
		force_default_wallpaper = -1, -- Set to 0 or 1 to disable the anime mascot wallpapers
		disable_hyprland_logo = false, -- If true disables the random hyprland logo / anime girl background. :(
	},
})
