-- Original companion code. No Happy Camper implementation is copied here.
local _, addon = ...

function addon.TimeLeft(seconds)
    seconds = math.max(0, math.ceil(seconds or 0))
    if seconds < 60 then return seconds .. "s" end
    return math.ceil(seconds / 60) .. "m"
end

local colors = {
    missing = { "ff6868", 1, .4, .4 },
    expiring = { "ffbe55", 1, .74, .33 },
    resting = { "66ccff", .4, .8, 1 },
    healthy = { "77dd88", .47, .87, .53 },
    unknown = { "aaaaaa", .67, .67, .67 },
    snoozed = { "aaaaaa", .67, .67, .67 },
}

-- Pure status selection: management state and object cooldowns never replace
-- the buff-detection text. Times are in GetTime() units, not server time.
function addon.Evaluate(input)
    local now = input.now or 0
    local key, text, attention
    if not input.available then
        key, text = "unknown", "Camp: unavailable"
    elseif input.snoozeUntil and input.snoozeUntil > now then
        key, text = "snoozed", "Camp: snoozed"
    elseif input.restEnd and input.restEnd > now then
        key, text = "resting", "Resting: " .. addon.TimeLeft(input.restEnd - now)
    elseif not input.known then
        key, text = "unknown", "Camp: checking"
    elseif input.stale and (not input.active or (input.expires and input.expires <= now)) then
        -- A refresh might have happened while aura data was restricted. Don't
        -- turn a stale/expired snapshot into a definite missing-buff claim.
        key, text = "unknown", "Camp: check buffs"
    elseif not input.active or (input.expires and input.expires <= now) then
        key, text, attention = "missing", input.near and "Camp nearby: sit" or "Camp buffs missing", true
    elseif input.expires and input.expires - now <= (input.warningSeconds or 300) then
        key, text, attention = "expiring", "Camp ends: " .. addon.TimeLeft(input.expires - now), true
        if input.near then text = text .. " - fire nearby" end
    else
        key = "healthy"
        text = input.expires and ("Camp: " .. addon.TimeLeft(input.expires - now)) or "Camp buffs active"
    end
    local color = colors[key]
    return {
        key = key, text = text, attention = attention == true,
        coloredText = "|cff" .. color[1] .. text .. "|r",
        r = color[2], g = color[3], b = color[4],
    }
end
