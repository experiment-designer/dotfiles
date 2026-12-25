-- Red VM sessions: terminals that hold a live `ssh red-<tenant>`.
--   host(c)          the host a window is connected to, or nil.
--   initials(clients)  the tenants' initials, one letter per Red VM these windows are connected to, "" for none.
--                    rc.lua writes them in red on the tag.
--   pass_keys(keys)  while such a window has focus, awesome lets go of Mod+Return, j, k, h and l. The terminal
--                    gets them, and Herdr on the VM does what awesome would: a new pane, the next and the
--                    previous pane, narrower and wider (~/dotfiles/red/herdr.toml). `keys` is every global key.
--   toggle_keys()    switches that off and on, for a Red terminal that shares its tag with other windows.
-- The signal "red::sessions" says the set of sessions changed.
local awful = require("awful")
local gears = require("gears")
local naughty = require("naughty")

local M = {}
local hosts, seen = {}, ""   -- X window id -> host; the last scan's output
local all_keys, kept_keys    -- awesome's global keys; the same without the five it lets go of
local passing, enabled = false, true
local passed = { Return = true, j = true, k = true, h = true, l = true }

-- Alacritty gives each window's shell its WINDOWID, which the ssh process inherits.
local scan = [[
for p in $(pgrep -x ssh); do
    host=$(tr '\0' '\n' < /proc/$p/cmdline | grep -m1 -x 'red-.*') || continue
    id=$(tr '\0' '\n' < /proc/$p/environ | sed -n 's/^WINDOWID=//p')
    [ -n "$id" ] && echo "$id $host"
done 2>/dev/null | sort]]

function M.host(c)
    return hosts[c.window]
end

-- ponytail: one letter, so tenants that share an initial look the same (the tag's tooltip has the whole name).
function M.initials(clients)
    local letters, added = {}, {}
    for _, c in ipairs(clients) do
        local initial = (M.host(c) or ""):match("^red%-(%l)")
        if initial and not added[initial] then
            added[initial] = true
            table.insert(letters, initial)
        end
    end
    table.sort(letters)
    return table.concat(letters)
end

local function mod_alone(key)  -- Mod and nothing else, apart from the lock keys awful.key adds
    for _, modifier in ipairs(key.modifiers) do
        if modifier ~= "Mod4" and modifier ~= "Lock" and modifier ~= "Mod2" then return false end
    end
    return true
end

local function update()
    local c = client.focus
    local now = enabled and c ~= nil and hosts[c.window] ~= nil
    if all_keys and now ~= passing then
        passing = now
        root.keys(now and kept_keys or all_keys)
    end
end

function M.pass_keys(keys)
    all_keys, kept_keys = keys, {}
    for _, key in ipairs(keys) do
        if not (passed[key.key] and mod_alone(key)) then table.insert(kept_keys, key) end
    end
    client.connect_signal("focus", update)
    client.connect_signal("unfocus", update)
    update()
end

function M.toggle_keys()
    enabled = not enabled
    update()
    naughty.notify {
        title = "Red terminals",
        text = enabled and "Mod+Return, j, k, h, l go to Herdr inside them" or "every key stays with awesome",
        timeout = 3,
    }
end

-- ponytail: polled, so the dot and the keys lag a connect or disconnect by up to 5 s; a shell hook could signal instead.
gears.timer {
    timeout = 5,
    autostart = true,
    call_now = true,
    callback = function()
        awful.spawn.easy_async_with_shell(scan, function(out)
            if out == seen then return end
            seen, hosts = out, {}
            for id, host in out:gmatch("(%d+) (%S+)") do
                hosts[tonumber(id)] = host
            end
            update()
            awesome.emit_signal("red::sessions")
        end)
    end,
}

return M
