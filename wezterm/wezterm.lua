local wezterm = require("wezterm")
local act = wezterm.action

local config = wezterm.config_builder()

-- Save tabs/splits/cwds (and scrollback) so they survive a restart. Cmd+Shift+S saves, Cmd+Shift+L restores.
local resurrect = wezterm.plugin.require("https://github.com/MLFlexer/resurrect.wezterm")

-- Like resurrect's own save, but also records each pane's pi session file, which the pi extension
-- ~/.pi/agent/extensions/wezterm-session.ts publishes as the `pi_session` user var.
-- Saved pane-tree nodes are matched to live panes by their (left, top) position within the tab.
local function save_workspace()
	local state = resurrect.workspace_state.get_workspace_state()
	local mux_windows = {}
	for _, w in ipairs(wezterm.mux.all_windows()) do
		if w:get_workspace() == state.workspace then
			table.insert(mux_windows, w)
		end
	end
	for i, window_state in ipairs(state.window_states) do
		for j, tab_info in ipairs(mux_windows[i]:tabs_with_info()) do
			local sessions = {}
			for _, p in ipairs(tab_info.tab:panes_with_info()) do
				sessions[p.left .. "," .. p.top] = p.pane:get_user_vars().pi_session
			end
			local function tag(node)
				if node then
					local session = sessions[node.left .. "," .. node.top]
					if session and session ~= "" then
						node.pi_session = session
					end
					tag(node.right)
					tag(node.bottom)
				end
			end
			tag(window_state.tabs[j].pane_tree)
		end
	end
	resurrect.state_manager.save_state(state)
end

-- Resume the exact pi session; other panes get resurrect's default (scrollback or re-run command).
local function on_pane_restore(pane_tree)
	if pane_tree.pi_session then
		pane_tree.pane:send_text(wezterm.shell_join_args({ "pi", "--session", pane_tree.pi_session }) .. "\r")
	else
		resurrect.tab_state.default_on_pane_restore(pane_tree)
	end
end

-- Save every 5 minutes. The guard keeps config reloads from starting extra timers.
if not wezterm.GLOBAL.pi_resurrect_timer then
	wezterm.GLOBAL.pi_resurrect_timer = true
	local function periodic_save()
		wezterm.time.call_after(300, function()
			save_workspace()
			periodic_save()
		end)
	end
	periodic_save()
end

-- Show the active tab's custom name in the wider window title bar too.
wezterm.on("format-window-title", function(tab, pane, tabs)
	local title = tab.tab_title
	if title == "" then
		title = pane.title
	end
	if #tabs > 1 then
		return string.format("[%d/%d] %s", tab.tab_index + 1, #tabs, title)
	end
	return title
end)

config.color_scheme = "rose-pine-moon"
config.window_background_opacity = 0.8
config.macos_window_background_blur = 50

-- Left Option sends Alt/Meta (needed for tmux Option bindings); right Option still types special characters.
config.send_composed_key_when_left_alt_is_pressed = false

-- Terminator-style splits (Terminator uses Ctrl+Shift+E/O). Default key bindings are kept.
config.keys = {
	{ key = "e", mods = "CMD", action = act.SplitHorizontal({ domain = "CurrentPaneDomain" }) }, -- side by side
	{ key = "o", mods = "CMD", action = act.SplitVertical({ domain = "CurrentPaneDomain" }) }, -- stacked
	{ key = "w", mods = "CMD|SHIFT", action = act.CloseCurrentPane({ confirm = false }) }, -- close pane
	-- Move the current tab; mirrors Ctrl+(Shift+)Tab for switching tabs.
	{ key = "Tab", mods = "CTRL|ALT", action = act.MoveTabRelative(1) },
	{ key = "Tab", mods = "CTRL|ALT|SHIFT", action = act.MoveTabRelative(-1) },
	{
		key = "s",
		mods = "CMD|SHIFT",
		action = wezterm.action_callback(save_workspace),
	},
	{
		key = "l",
		mods = "CMD|SHIFT",
		action = wezterm.action_callback(function(win, pane)
			resurrect.fuzzy_loader.fuzzy_load(win, pane, function(id)
				id = string.match(id, "([^/]+)$"):match("(.+)%..+$")
				resurrect.workspace_state.restore_workspace(resurrect.state_manager.load_state(id, "workspace"), {
					window = win:mux_window(),
					relative = true,
					restore_text = true,
					on_pane_restore = on_pane_restore,
				})
			end, { ignore_windows = true, ignore_tabs = true })
		end),
	},
	{
		key = "r",
		mods = "CMD|SHIFT",
		action = act.PromptInputLine({
			description = "Rename tab (leave empty for automatic title)",
			action = wezterm.action_callback(function(window, _, title)
				if title ~= nil then
					window:active_tab():set_title(title)
				end
			end),
		}),
	},
}

return config
