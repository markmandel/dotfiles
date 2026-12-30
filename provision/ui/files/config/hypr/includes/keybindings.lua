--[[
Copyright 2026 Mark Mandel All Rights Reserved.

Licensed under the Apache License, Version 2.0 (the "License");
you may not use this file except in compliance with the License.
You may obtain a copy of the License at

     http://www.apache.org/licenses/LICENSE-2.0

Unless required by applicable law or agreed to in writing, software
distributed under the License is distributed on an "AS IS" BASIS,
WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
See the License for the specific language governing permissions and
limitations under the License.
]]

local host = require("includes.hostname")

---------------------
--- KEYBINDINGS   ---
---------------------

-- See https://wiki.hyprland.org/Configuring/Keywords/

local programs = require("includes.programs")
local copywindow = require("includes.copywindow")
local scrolling = require("includes.scrolling")
local mainMod = "SUPER"

---- FUNCTIONS ------

-- Send a Hyprland-branded low-urgency desktop notification.
local function notify(message)
    os.execute(
        string.format(
            [[notify-send --urgency low --expire-time 2000 --icon ~/.local/share/icons/rose-pine-icons/16x16/actions/draw-cuboid.svg --app-name "Hyprland" %q]],
            message
        )
    )
end

-- The workspace the user is looking at: the open special workspace if there is one,
-- otherwise the regular active workspace underneath it.
local function current_workspace()
    return hl.get_active_special_workspace() or hl.get_active_workspace()
end

-- Copy the active window to a workspace, or say why it can't be.
local function copy_window(workspace_id)
    local ok, reason = copywindow.copy_to(workspace_id)
    if not ok and reason then
        notify(reason)
    end
end

-- bind to specific layout. Each entry is a dispatcher or a function to call.
local function layout_bind(bind_table)
    return function ()
        local workspace = current_workspace()
        if not workspace then
            return
        end
        local action = bind_table[workspace.tiled_layout]
        if type(action) == "function" then
            action()
        elseif action then
            hl.dispatch(action)
        end
    end
end

-- General bindings
hl.bind(mainMod .. " + SHIFT + Return", hl.dsp.exec_cmd(programs.terminal))
-- Removes the window from this workspace if copied elsewhere, otherwise closes it
hl.bind(mainMod .. " + X", copywindow.kill_copy)
hl.bind(mainMod .. " + M", hl.dsp.exit())
hl.bind(mainMod .. " + T", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + Z", hl.dsp.window.fullscreen({ mode = 1 }))
hl.bind("CTRL + ALT + L", hl.dsp.exec_cmd("loginctl lock-session"))

-- Menus
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd("vicinae toggle"))
hl.bind(mainMod .. " + CTRL + J", hl.dsp.exec_cmd("vicinae deeplink vicinae://launch/core/search-emojis"))

-- Layout Manipulation
hl.bind(mainMod .. " + Space", function ()
    local layouts = { "master", "lua:columns", "scrolling" }
    local workspace = current_workspace()
    local next_layout = "lua:columns"

    if not workspace then
        return
    end

    for i = 1, #layouts do
        if layouts[i] == workspace.tiled_layout then
            local next_layout_idx = (i % #layouts) + 1
            next_layout = layouts[next_layout_idx]
            break
        end
    end

    hl.workspace_rule({ workspace = workspace.name, layout = next_layout })
    -- if columns, reset the column state for that workspace
    if next_layout == "lua:columns" then
        local timer = hl.timer(function ()
                hl.dispatch(hl.dsp.layout("reset"))
            end, { timeout = 500, type = "oneshot" })
        timer:set_enabled(true)
    end

    notify("Layout: " .. next_layout)
end)

hl.bind(
    mainMod .. " + minus",
    layout_bind({
        scrolling = function () scrolling.colresize_all(-1) end
    })
)
hl.bind(
    mainMod .. " + equal",
    layout_bind({
        scrolling = function () scrolling.colresize_all(1) end
    })
)
hl.bind(
    mainMod .. " + SHIFT + equal",
    layout_bind({
        -- master has no reset, so set mfact back to its default (0.55)
        master = hl.dsp.layout("mfact exact 0.55"),
        ["lua:columns"] = hl.dsp.layout("reset"),
        scrolling = hl.dsp.layout("fit all")
    })
)

-- Primary/Secondary layout toggle
hl.bind(mainMod .. " + SHIFT + Space", function ()
    local workspace = current_workspace()
    if not workspace then return end
    hl.workspace_rule({ workspace = workspace.name, layout = "master" })
    notify("Layout: master")
end)
hl.bind("CTRL + SHIFT + " .. mainMod .. " + Space", function ()
    local workspace = current_workspace()
    if not workspace then return end
    notify("Layout: " .. (workspace.tiled_layout or "unknown"))
end)

hl.bind(
    mainMod .. " + H",
    layout_bind({
        master = hl.dsp.window.resize({ x = -50, y = 0, relative = true }),
        scrolling = hl.dsp.window.resize({ x = -50, y = 0, relative = true }),
        ["lua:columns"] = hl.dsp.layout("resize-")
    }),
    { repeating = true }
)
hl.bind(
    mainMod .. " + L",
    layout_bind({
        master = hl.dsp.window.resize({ x = 50, y = 0, relative = true }),
        scrolling = hl.dsp.window.resize({ x = 50, y = 0, relative = true }),
        ["lua:columns"] = hl.dsp.layout("resize+")
    }),
    { repeating = true }
)

-- Move focus
hl.bind(mainMod .. " + tab", hl.dsp.window.cycle_next())
hl.bind(mainMod .. " + SHIFT + tab", hl.dsp.window.cycle_next({ next = false }))
hl.bind(mainMod .. " + J", hl.dsp.window.cycle_next())
hl.bind(mainMod .. " + K", hl.dsp.window.cycle_next({ next = false }))
hl.bind(mainMod .. " + left", hl.dsp.focus({ direction = "l" }))
hl.bind(mainMod .. " + right", hl.dsp.focus({ direction = "r" }))
hl.bind(mainMod .. " + up", hl.dsp.focus({ direction = "u" }))
hl.bind(mainMod .. " + down", hl.dsp.focus({ direction = "d" }))

-- Move window around workspace
hl.bind(mainMod .. " + SHIFT + J", hl.dsp.window.swap({ direction = "l" }))
hl.bind(mainMod .. " + SHIFT + K", hl.dsp.window.swap({ direction = "r" }))
hl.bind(
    mainMod .. " + Return",
    layout_bind({
        master = hl.dsp.layout("swapwithmaster"),
        ["lua:columns"] = hl.dsp.layout("swapwithmaster")
    })
)

-- Groups (tabbed windows sharing one tile)
-- Toggle: group the active window, or split its group back into separate tiles
hl.bind(mainMod .. " + G", hl.dsp.group.toggle())
-- Pop the active window out of its group
hl.bind(mainMod .. " + CTRL + G", function ()
    local window = hl.get_active_window()
    if window and window.group then
        hl.dispatch(hl.dsp.window.move({ out_of_group = true }))
    end
end)
-- Rotate through the windows in the group
hl.bind(mainMod .. " + CTRL + tab", hl.dsp.group.next())
hl.bind(mainMod .. " + CTRL + SHIFT + tab", hl.dsp.group.prev())
-- Move the active window into the group in that direction, creating one if needed
hl.bind(mainMod .. " + CTRL + left", hl.dsp.window.move({ into_or_create_group = "l" }))
hl.bind(mainMod .. " + CTRL + right", hl.dsp.window.move({ into_or_create_group = "r" }))
hl.bind(mainMod .. " + CTRL + up", hl.dsp.window.move({ into_or_create_group = "u" }))
hl.bind(mainMod .. " + CTRL + down", hl.dsp.window.move({ into_or_create_group = "d" }))

-- Switch workspaces with mainMod + [0-9] and numpad
-- Move active window to a workspace with mainMod + SHIFT + [0-9] and numpad
-- Copy active window to a workspace with mainMod + SHIFT + CTRL + [0-9] and numpad
local numpad_keys = {
    "KP_End", "KP_Down", "KP_Next", "KP_Left", "KP_Begin", "KP_Right", "KP_Home", "KP_Up", "KP_Prior", "KP_Insert"
}
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    local numpad = numpad_keys[i]
    hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i, on_current_monitor = true }))
    hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i, follow = false }))
    hl.bind(mainMod .. " + " .. numpad, hl.dsp.focus({ workspace = i, on_current_monitor = true }))
    hl.bind(mainMod .. " + SHIFT + " .. numpad, hl.dsp.window.move({ workspace = i, follow = false }))
    hl.bind(mainMod .. " + SHIFT + CTRL + " .. key, function () copy_window(i) end)
    hl.bind(mainMod .. " + SHIFT + CTRL + " .. numpad, function () copy_window(i) end)
end

-- move window _down_ from a special workspace
hl.bind(mainMod .. " + SHIFT + D", function()
    -- Get the active workspace underneath the special workspace
    local ws = hl.get_active_workspace()
    hl.notification.create({ text=ws.id, timeout=5000 })
    -- Move the focused window out of special and into that workspace ID
    hl.dispatch(hl.dsp.window.move({ workspace = ws.id, follow = false }))
end)

-- Previous workspace
hl.bind(mainMod .. " + grave", hl.dsp.focus({ workspace = "previous", on_current_monitor=true }))
hl.bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = "previous", follow = false }))

-- Move focus to other monitor
hl.bind(mainMod .. " + W", hl.dsp.focus({ monitor = "-1" }))
hl.bind(mainMod .. " + E", hl.dsp.focus({ monitor = "+1" }))

-- Move active windows between monitors
hl.bind(mainMod .. " + SHIFT + W", hl.dsp.window.move({ monitor = "-1" }))
hl.bind(mainMod .. " + SHIFT + E", hl.dsp.window.move({ monitor = "+1" }))

-- Expo (overview)
local function overview()
    hl.exec_cmd("quickshell -c ~/scripts/quickshell/overview")
end
-- Super+Q opens the overview. Once it is open, the bind does nothing and, being
-- non-consuming, lets the key through to the overview, which moves to the next window.
hl.bind(mainMod .. " + Q", function ()
    if #hl.get_layers({ namespace = "quickshell-overview" }) > 0 then
        return
    end
    overview()
end, { non_consuming = true })
hl.gesture({
    fingers = 3,
    direction = "up",
    action = overview
})

-- Special workspaces
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("special"))
hl.bind(mainMod .. " + SHIFT + S", hl.dsp.window.move({ workspace = "special", follow = false }))

-- Restore the scratchpad if it gets shut down.
hl.bind(mainMod .. " + F12", function ()
    local windows = hl.get_windows()
    for _, w in ipairs(windows) do
        if w.class == "com.markmandel.scratchpad" then return end
    end
    hl.dispatch(hl.dsp.exec_cmd(programs.terminalScratch))
end)
hl.bind(mainMod .. " + F12", hl.dsp.workspace.toggle_special("terminal"))
-- Move the active window into the terminal scratchpad
hl.bind(mainMod .. " + SHIFT + F12", hl.dsp.window.move({ workspace = "special:terminal", follow = false }))

-- KeePassXC scratchpad
hl.bind(mainMod .. " + CTRL + K", function ()
    local windows = hl.get_windows()
    for _, w in ipairs(windows) do
        if w.class == "org.keepassxc.KeePassXC" then return end
    end
    hl.dispatch(hl.dsp.exec_cmd("keepassxc"))
end)
hl.bind(mainMod .. " + CTRL + K", hl.dsp.workspace.toggle_special("keepass"))

-- Scroll through existing workspaces with mainMod + scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Laptop multimedia keys for volume and LCD brightness
hl.bind("XF86AudioRaiseVolume", hl
    .dsp
    .exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ 0 && wpctl set-volume -l 1 @DEFAULT_AUDIO_SINK@ 5%+"), {
    locked = true,
    repeating = true
})
hl.bind("XF86AudioLowerVolume", hl.dsp.exec_cmd("wpctl set-volume @DEFAULT_AUDIO_SINK@ 5%-"), {
    locked = true,
    repeating = true
})
hl.bind("XF86AudioMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), {
    locked = true,
    repeating = true
})
hl.bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), {
    locked = true,
    repeating = true
})
hl.bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl s 10%+"), {
    locked = true,
    repeating = true
})
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl s 10%-"), {
    locked = true,
    repeating = true
})

-- Requires playerctl
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Dunst Notifications
hl.bind(mainMod .. " + End", hl.dsp.exec_cmd("dunstctl close"))
hl.bind(mainMod .. " + CTRL + End", hl.dsp.exec_cmd("dunstctl close-all"))
hl.bind(mainMod .. " + Home", hl.dsp.exec_cmd("dunstctl history-pop"))

-- Screenshots
hl.bind("Print", hl.dsp.exec_cmd([[grim -g "$(slurp)" - | swappy -f -]]))
hl.bind(mainMod .. " + Print", hl.dsp.exec_cmd("grim /tmp/screenshot.png && gimp /tmp/screenshot.png"))

-- Clipboard
hl.bind("CTRL + SHIFT + A", hl.dsp.exec_cmd("vicinae deeplink vicinae://launch/clipboard/history"))

-- lan-mouse keyboard shortcuts
hl.bind("CTRL + ALT + Up", hl.dsp.exec_cmd("wlrctl pointer move 0 -10000"))
hl.bind("CTRL + ALT + Down", hl.dsp.exec_cmd("wlrctl pointer move 0 10000"))

-----------------
---  DISCORD  ---
-----------------
host.on_host("discord", function ()
    hl.bind(mainMod .. " + D", hl.dsp.exec_cmd("~/workspace/discord-notification-center/target/release/discord-notification-center toggle"))
end)
