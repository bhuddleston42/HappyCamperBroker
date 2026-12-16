-- Independent adapter for Happy Camper 1.0.0's exposed namespace.
-- Uses its data and UI entry points; never replaces or hooks its functions.
local _, addon = ...
local broker, ready, ticker
local snapshot = { available = false, buffs = {} }
local defaults = { warningSeconds = 300, quietUI = true }
local icon = "Interface\\AddOns\\HappyCamper\\Media\\Emblem"

local function Public(value, expected)
    if issecretvalue and issecretvalue(value) then return nil end
    if type(value) == expected then return value end
end

local function Number(value)
    value = Public(value, "number")
    if value and value == value and value ~= math.huge and value ~= -math.huge then return value end
end

local function HC()
    local ns = _G.HappyCamper_NS
    if type(ns) == "table" and type(ns.db) == "table" and type(ns.state) == "table" then return ns end
end

local function Message(text)
    if DEFAULT_CHAT_FRAME then DEFAULT_CHAT_FRAME:AddMessage("|cff66ccffHappy Camper:|r " .. text) end
end

local function InCombat()
    return InCombatLockdown and InCombatLockdown()
end

local function SafeCall(object, method, ...)
    if type(object) ~= "table" or type(object[method]) ~= "function" then return false end
    local ok, result = pcall(object[method], object, ...)
    if not ok then
        addon.lastError = "Happy Camper's " .. method .. " interface failed; check /hc directly."
    end
    return ok, result
end

local function QuietUI(ns)
    if not HappyCamperLDBDB.quietUI or InCombat() then return end
    -- Use Happy Camper's existing options. Minimap preferences are untouched.
    local backup = HappyCamperLDBDB.previousUI
    if not backup then
        backup = {}
        for _, key in ipairs({ "widgetStartHidden", "circleAutoOpen", "guideSeen", "mode" }) do
            backup[key] = { value = ns.db[key] }
        end
        HappyCamperLDBDB.previousUI = backup
    end
    ns.db.widgetStartHidden = true
    ns.db.circleAutoOpen = false
    ns.db.guideSeen = true
    if ns.db.mode == nil then ns.db.mode = "enhanced" end
    if ns.Widget then
        ns.Widget.hidden = true
        SafeCall(ns.Widget, "Update")
    end
end

local function ReadSnapshot()
    local ns, now = HC(), GetTime()
    if not ns then return { available = false, buffs = {}, now = now } end
    local state = ns.state
    local result = {
        available = true, now = now, buffs = {}, known = true,
        near = state.nearCamp == true,
        stale = state.aurasDirty == true or InCombat() == true,
        restEnd = Number(state.restEnd),
        warningSeconds = HappyCamperLDBDB.warningSeconds,
        snoozeUntil = addon.snoozeUntil,
    }
    for _, buff in ipairs(state.buffs or {}) do
        if issecretvalue and issecretvalue(buff.expirationTime) then
            error("Camp aura expiration is restricted")
        end
        local expiry = Number(buff.expirationTime)
        result.buffs[#result.buffs + 1] = {
            name = Public(buff.name, "string") or "Camp Benefits",
            expires = expiry and expiry > 0 and expiry or nil,
        }
        result.active = true
        if expiry and expiry > 0 and (not result.expires or expiry < result.expires) then
            result.expires = expiry
        end
    end
    local char = ns.charDB or {}
    local readyAt = Number(char.objectReadyAt)
    result.objectCooldown = readyAt and math.max(0, readyAt - GetServerTime()) or nil
    if not result.stale and ns.Supplies then
        local ok, food = SafeCall(ns.Supplies, "WellFed")
        if ok then
            result.foodKnown = true
            result.foodActive = type(food) == "table"
            result.foodExpires = type(food) == "table" and Number(food.expirationTime) or nil
        end
    else
        result.foodKnown = snapshot.foodKnown
        result.foodActive = snapshot.foodActive
        result.foodExpires = snapshot.foodExpires
    end
    return result
end

local function Update()
    if not broker then return end
    local ok, result = pcall(ReadSnapshot)
    if ok then
        snapshot = result
    else
        -- Data structures or secret-value restrictions can change with patches.
        -- An unknown status is safer than a fabricated missing-buff warning.
        snapshot = { available = true, known = false, buffs = {}, now = GetTime() }
        addon.lastError = "Status could not be read; check /hc directly."
    end
    local status = addon.Evaluate(snapshot)
    broker.text = status.coloredText
    broker.iconR, broker.iconG, broker.iconB = status.r, status.g, status.b
    broker.attention = status.attention
    addon.status, addon.snapshot = status, snapshot
end

local function Tooltip(tooltip)
    Update()
    local data, status = snapshot, addon.status
    tooltip:AddLine("Happy Camper", 1, 1, 1)
    tooltip:AddLine(status.text, status.r, status.g, status.b)
    for _, buff in ipairs(data.buffs or {}) do
        local remaining = buff.expires and addon.TimeLeft(buff.expires - GetTime()) or "active"
        tooltip:AddDoubleLine(buff.name, remaining, .8, .8, .8, 1, 1, 1)
    end
    if data.near then tooltip:AddLine("A campfire is nearby.", .4, .8, 1) end
    if data.stale then tooltip:AddLine("Last readable buff snapshot; updates after restrictions clear.", .7, .7, .7, true) end
    if data.foodKnown then
        local food = "Missing"
        if data.foodActive and (not data.foodExpires or data.foodExpires > GetTime()) then
            food = data.foodExpires and addon.TimeLeft(data.foodExpires - GetTime()) or "Active"
        end
        tooltip:AddDoubleLine("Well Fed", food, .8, .8, .8, 1, 1, 1)
    end
    if data.objectCooldown then
        tooltip:AddDoubleLine("Camp object", data.objectCooldown > 0 and addon.TimeLeft(data.objectCooldown) or "Ready", .8, .8, .8, 1, 1, 1)
    end
    if addon.lastError then tooltip:AddLine(addon.lastError, 1, .5, .3, true) end
    tooltip:AddLine(" ")
    tooltip:AddLine("Left-click: show/hide supplies", .7, .9, 1)
    tooltip:AddLine("Shift-left-click: show/hide camp window", .7, .9, 1)
    tooltip:AddLine("Right-click: Happy Camper options", .7, .9, 1)
    tooltip:AddLine("/hcldb snooze 30: pause reminders for 30 minutes", .6, .6, .6)
end

local function Click(_, button)
    local ns = HC()
    if not ns then return Message("Happy Camper has not finished loading.") end
    if InCombat() then return Message("Open or close camping controls after combat.") end
    if button == "RightButton" then
        SafeCall(ns.Options, "Toggle")
    elseif button == "LeftButton" and IsShiftKeyDown() then
        SafeCall(ns.Hub, "Toggle", "camp")
    elseif button == "LeftButton" then
        -- Open the full supplies kit, and hide the entire kit on the next click
        -- (not just its expanded slots, which would leave a floating launcher).
        ns.db.widgetOpen = true
        SafeCall(ns.Widget, "Toggle")
    end
    Update()
end

local function Init()
    if ready then return end
    local ns = HC()
    if not ns then return end
    HappyCamperLDBDB = HappyCamperLDBDB or {}
    for key, value in pairs(defaults) do
        if HappyCamperLDBDB[key] == nil then HappyCamperLDBDB[key] = value end
    end
    if not Number(HappyCamperLDBDB.warningSeconds) then HappyCamperLDBDB.warningSeconds = 300 end
    local ldb = LibStub("LibDataBroker-1.1")
    broker = ldb:NewDataObject("Happy Camper", {
        type = "data source", label = "Happy Camper", text = "Camp: checking",
        icon = icon, OnClick = Click, OnTooltipShow = Tooltip,
    })
    ready = true
    addon.brokerReady,addon.RefreshBroker=true,Update
    if addon.StartProfiles then addon.StartProfiles() end
    QuietUI(ns)
    if InCombat() then addon.pendingQuiet = true end
    Update()
    ticker = C_Timer.NewTicker(1, Update)
end

SLASH_HAPPYCAMPERLDB1 = "/hcldb"
SlashCmdList.HAPPYCAMPERLDB = function(message)
    if not ready then return Message("Happy Camper has not finished loading.") end
    local command, arg = (message or ""):match("^%s*(%S*)%s*(.-)%s*$")
    command = command:lower()
    if command == "snooze" then
        local minutes = tonumber(arg ~= "" and arg or "30")
        if not minutes or minutes < 0 or minutes > 1440 then return Message("Use /hcldb snooze 0 through 1440 (minutes).") end
        addon.snoozeUntil = GetTime() + minutes * 60
    elseif command == "warn" then
        local minutes = tonumber(arg)
        if not minutes or minutes < 0 or minutes > 60 then return Message("Use /hcldb warn 0 through 60 (minutes).") end
        HappyCamperLDBDB.warningSeconds = minutes * 60
    elseif command == "restore" then
        if InCombat() then return Message("Restore settings after combat.") end
        local ns = HC()
        if ns then
            for key, entry in pairs(HappyCamperLDBDB.previousUI or {}) do ns.db[key] = entry.value end
            HappyCamperLDBDB.quietUI = false
            if ns.Widget then ns.Widget.hidden = nil; SafeCall(ns.Widget, "Update") end
            SafeCall(ns.Options, "Sync")
        end
        Message("Restored Happy Camper's previous UI settings. Broker status remains available.")
    elseif command == "quiet" then
        if InCombat() then return Message("Change panel settings after combat.") end
        HappyCamperLDBDB.quietUI = true
        QuietUI(HC())
        Message("Supplies start hidden; windows open only when requested.")
    elseif command == "" or command == "status" then
        Update()
        Message(addon.status.text)
        return
    else
        return Message("/hcldb status | warn <minutes> | snooze <minutes> | quiet | restore")
    end
    Update()
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LOGIN")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_LOGIN" then
        -- Happy Camper finishes its login scan first, regardless of handler order.
        C_Timer.After(0, Init)
    elseif addon.pendingQuiet then
        local ns = HC()
        if ns then QuietUI(ns) end
        addon.pendingQuiet = nil
        Update()
    else
        Update()
    end
end)

-- BEGIN STEWARD SHORT COMMANDS 20261203
do
    local specs = {{target="HAPPYCAMPERLDB",aliases={"/hb","/hcl"},label="Happy Camper broker",fallback="/hcldb"}}
    local function occupied(alias)
        local upper=alias:upper()
        for _,name in ipairs({"hash_SlashCmdList","hash_EmoteTokenList","hash_ChatTypeInfoList"}) do
            local cache=_G[name]
            if type(cache)=="table" and cache[upper]~=nil then return true end
        end
        -- Pending addon aliases and native secure/emote aliases may not yet
        -- have been imported into the client's dispatch caches.
        for name,value in pairs(_G) do
            if type(name)=="string" and (name:match("^SLASH_") or name:match("^EMOTE%d+_CMD%d+$"))
                and type(value)=="string" and not (issecretvalue and issecretvalue(value))
                and value:lower()==alias then return true end
        end
        return false
    end
    local done=false
    local function register()
        if done then return end
        done=true
        for _,spec in ipairs(specs) do
            local handler=SlashCmdList[spec.target]
            if type(handler)~="function" and type(hash_SlashCmdList)=="table" then
                handler=hash_SlashCmdList[spec.fallback:upper()]
            end
            -- An intentionally inactive companion must stay inactive.
            if type(handler)=="function" then
                local key="STEWARD_SHORT_"..spec.target
                local index,first=1,nil
                for _,alias in ipairs(spec.aliases) do
                    if not occupied(alias) then
                        _G["SLASH_"..key..index]=alias
                        first=first or alias;index=index+1
                    end
                end
                if first then
                    -- Globals precede the handler: native SlashCmdList may
                    -- import aliases immediately through its metatable.
                    SlashCmdList[key]=handler
                    if spec.chosen then spec.chosen(first) end
                elseif #spec.fallback>4 then
                    print(spec.label..": short commands are in use; use "..spec.fallback..".")
                end
            end
        end
    end
    local frame=CreateFrame("Frame")
    frame:RegisterEvent("PLAYER_LOGIN")
    frame:SetScript("OnEvent",function(self)
        self:UnregisterEvent("PLAYER_LOGIN")
        C_Timer.After(0,register)
    end)
    if IsLoggedIn and IsLoggedIn() then C_Timer.After(0,register) end
end
-- END STEWARD SHORT COMMANDS 20261203
