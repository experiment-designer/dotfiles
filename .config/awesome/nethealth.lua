-- Network capsule logic. No awesome APIs, so `lua5.3 nethealth.lua` runs the check at the bottom.
local M = {}

-- Tuning. A ping round is 10 packets, so loss moves in 10% steps.
M.slow = { rtt = 100, jitter = 50, loss = 10 }  -- amber at or above any of: ms, ms, %
M.bad = { rtt = 300, loss = 30 }                -- red at or above any of: ms, %

-- Bytes per second as a fixed 4 characters, so the bar does not shift: "  0K", "850K", "1.2M", " 12M".
function M.rate(bytes_per_second)
    local k = bytes_per_second / 1024
    if k < 999.5 then return string.format("%3.0fK", k) end
    local m = k / 1024
    if m < 9.95 then return string.format("%.1fM", m) end
    if m < 999.5 then return string.format("%3.0fM", m) end
    return string.format("%.1fG", m / 1024)
end

-- /proc/net/route text → interface and gateway IP of the first default route.
-- The gateway is nil on a point-to-point link. The hex is little-endian.
-- ponytail: main routing table only, so a policy-routed VPN still reports the physical link.
function M.default_route(routes)
    local iface, hex = routes:match("\n(%S+)\t00000000\t(%x+)")
    if not iface or hex == "00000000" then return iface end
    local d, c, b, a = hex:match("(%x%x)(%x%x)(%x%x)(%x%x)")
    return iface, string.format("%d.%d.%d.%d",
        tonumber(a, 16), tonumber(b, 16), tonumber(c, 16), tonumber(d, 16))
end

-- `ping -q` output → { loss = %, rtt = average ms, jitter = mdev ms }.
-- rtt and jitter are nil when nothing came back; no summary at all counts as 100% loss.
function M.parse_ping(output)
    local rtt, jitter = output:match("= [%d.]+/([%d.]+)/[%d.]+/([%d.]+) ms")
    return {
        loss = tonumber(output:match("([%d.]+)%% packet loss")) or 100,
        rtt = tonumber(rtt),
        jitter = tonumber(jitter),
    }
end

-- "ok" | "slow" | "bad" | "down"
function M.health(ping)
    if not ping.rtt then return "down" end
    if ping.loss >= M.bad.loss or ping.rtt >= M.bad.rtt then return "bad" end
    if ping.loss >= M.slow.loss or ping.rtt >= M.slow.rtt or ping.jitter >= M.slow.jitter then
        return "slow"
    end
    return "ok"
end

if not ... then
    local function eq(got, want) assert(got == want, tostring(got) .. " ~= " .. tostring(want)) end
    eq(M.rate(0), "  0K")
    eq(M.rate(870400), "850K")
    eq(M.rate(1023 * 1024), "1.0M")
    eq(M.rate(1.2 * 1024 ^ 2), "1.2M")
    eq(M.rate(12 * 1024 ^ 2), " 12M")
    eq(M.rate(1024 ^ 3), "1.0G")

    local header = "Iface\tDestination\tGateway \tFlags\n"
    local iface, gateway = M.default_route(header
        .. "docker0\t000011AC\t00000000\t0001\nwlan0\t00000000\t01B2A8C0\t0003\n")
    eq(iface, "wlan0"); eq(gateway, "192.168.178.1")
    iface, gateway = M.default_route(header .. "wg0\t00000000\t00000000\t0001\n")
    eq(iface, "wg0"); eq(gateway, nil)
    eq(M.default_route(header), nil)

    local function ping(loss, stats)
        return M.parse_ping("10 packets transmitted, 9 received, " .. loss .. "% packet loss, time 1ms\n"
            .. (stats and "rtt min/avg/max/mdev = " .. stats .. " ms\n" or ""))
    end
    local lossy = ping("40", "5.160/8.082/9.901/2.086")
    eq(lossy.loss, 40); eq(lossy.rtt, 8.082); eq(lossy.jitter, 2.086)
    eq(M.health(lossy), "bad")
    eq(M.health(ping("0", "5.1/8.0/9.9/2.0")), "ok")
    eq(M.health(ping("10", "5.1/8.0/9.9/2.0")), "slow")
    eq(M.health(ping("0", "90/150/200/20")), "slow")
    eq(M.health(ping("0", "5/40/200/60")), "slow")
    eq(M.health(ping("0", "250/350/400/20")), "bad")
    eq(M.health(ping("100")), "down")
    eq(M.health(M.parse_ping("")), "down")
    eq(M.health(ping("33.3333", "5/8/9/2")), "bad")
    print("nethealth ok")
end

return M
