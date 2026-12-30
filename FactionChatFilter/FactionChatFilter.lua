local addonName = ...
if type(addonName) ~= "string" or addonName == "" then
    addonName = "FactionChatFilter"
end

local customFont = "Interface\\AddOns\\" .. addonName .. "\\Fonts\\arial.ttf"

local defaults = {
    cityOnly = true,
    antiSpamEnabled = true,
    useLithuanian = true,
    showMinimap = true,
    minimapAngle = 225,
    totalBlocked = 0,
    debugMode = false,
}

local SPAM_BLOCK_WINDOW = 2.0
local SPAM_RESET_WINDOW = 5.0
local spamCache = {}
local lastSpamCleanup = 0

local sessionBlocked = 0

local localeStrings = {
    en = {
        authorLine = "|cffffcc00Created by:|r |cffff9900Nerfmeharder|r",
        commandsLine = "Commands: /fcf, /fcf stats, /fcf debug",
        statsLine = "Blocked messages: |cff33ff99%d|r (session)  |  |cffffcc00%d|r (total)",
        btnReset = "Reset counter",
        btnResetTip = "Resets both session and total blocked message counters to 0.",
        cbCityOnly = "Only in neutral cities (Dalaran, Shattrath City)",
        cbCityOnlyTip = "When checked, opposite faction /s, /y, /e are hidden only in Dalaran and Shattrath City. When unchecked, faction filtering is OFF.",
        cbAntiSpam = "Anti-spam (hide duplicate within 2s, allow after 5s)",
        cbAntiSpamTip = "Shows only the first identical message from the same player within 2 seconds; allows it again after 5 seconds.",
        cbMinimap = "Show minimap button",
        cbMinimapTip = "Show or hide the draggable minimap button.",
        cbLithuanian = "Lithuanian language",
        cbLithuanianTip = "Switches addon UI and messages to Lithuanian.",
        loginMsg = "|cffffff00[System]|r You are using |cff33ff99FactionChatFilter|r, created by |cffff9900Nerfmeharder|r.",
        cityEnterMsg = "|cffffff00[System]|r In this city (%s), you will not see opposite faction player messages.",
        cityExitMsg = "|cffffff00[System]|r You left %s. Opposite faction player messages will now be visible.",
        statsChat = "|cff33ff99[FactionChatFilter]|r Blocked messages: %d (session), %d (total).",
        resetChat = "|cff33ff99[FactionChatFilter]|r Blocked message counter reset.",
        debugOn = "|cff33ff99[FactionChatFilter]|r Debug logging ENABLED.",
        debugOff = "|cff33ff99[FactionChatFilter]|r Debug logging DISABLED.",
        helpHeader = "|cff33ff99[FactionChatFilter]|r Commands:",
        helpStats = "  /fcf stats - show blocked message count",
        helpOptions = "  /fcf - open settings",
        helpDebug = "  /fcf debug - toggle chat event debug log",
        mmBlocked = "Blocked: %d session / %d total",
        mmLeft = "Left-Click: Open settings",
        mmDrag = "Drag: Move button around minimap",
    },
    lt = {
        authorLine = "|cffffcc00Addoną sukūrė:|r |cffff9900Nerfmeharder|r",
        commandsLine = "Komandos: /fcf, /fcf stats, /fcf debug",
        statsLine = "Užblokuota žinučių: |cff33ff99%d|r (sesija)  |  |cffffcc00%d|r (viso)",
        btnReset = "Nunulinti skaitliuką",
        btnResetTip = "Nunulina sesijos ir bendrą užblokuotų žinučių skaitliuką.",
        cbCityOnly = "Tik neutraliuose miestuose (Dalaran, Shattrath City)",
        cbCityOnlyTip = "Kai pažymėta, kitos frakcijos /s, /y, /e slepiamos tik Dalaran ir Shattrath City. Kai nepažymėta - frakcijos filtras IŠJUNGTAS.",
        cbAntiSpam = "Anti-spam (slepti dublikatus per 2s, vėl rodyti po 5s)",
        cbAntiSpamTip = "Rodo tik 1-ą vienodą to paties žaidėjo žinutę per 2 sek.; po 5 sek. vėl leidžia rodyti.",
        cbMinimap = "Rodyti mygtuką prie minimap",
        cbMinimapTip = "Parodo arba paslepia tempiamą mygtuką prie minimap.",
        cbLithuanian = "Lietuvių kalba",
        cbLithuanianTip = "Perjungia addono tekstus į lietuvių kalbą.",
        loginMsg = "|cffffff00[System]|r Naudojate |cff33ff99FactionChatFilter|r addoną, kurį sukūrė |cffff9900Nerfmeharder|r.",
        cityEnterMsg = "|cffffff00[System]|r Šiame mieste (%s) jūs nematysite kitos frakcijos žaidėjų žinučių.",
        cityExitMsg = "|cffffff00[System]|r Išėjote iš %s. Kitos frakcijos žaidėjų žinutės dabar bus matomos.",
        statsChat = "|cff33ff99[FactionChatFilter]|r Užblokuota žinučių: %d (sesija), %d (viso).",
        resetChat = "|cff33ff99[FactionChatFilter]|r Užblokuotų žinučių skaitliukas nunulintas.",
        debugOn = "|cff33ff99[FactionChatFilter]|r Debug žurnalas ĮJUNGTAS.",
        debugOff = "|cff33ff99[FactionChatFilter]|r Debug žurnalas IŠJUNGTAS.",
        helpHeader = "|cff33ff99[FactionChatFilter]|r Komandos:",
        helpStats = "  /fcf stats - parodyti užblokuotų žinučių skaičių",
        helpOptions = "  /fcf - atidaryti nustatymus",
        helpDebug = "  /fcf debug - įjungti/išjungti įvykių tikrinimą",
        mmBlocked = "Užblokuota: %d sesija / %d viso",
        mmLeft = "Kairys mygtukas: Atidaryti nustatymus",
        mmDrag = "Temti: Perkelti mygtuką aplink minimap",
    },
}

local function GetStrings()
    if FactionChatFilterDB and FactionChatFilterDB.useLithuanian then
        return localeStrings.lt
    end
    return localeStrings.en
end

local neutralCities = {
    ["Dalaran"] = true,
    ["Shattrath City"] = true,
    ["Shattrath"] = true,
}

local allianceLanguages = {
    ["Common"] = true,
    ["Darnassian"] = true,
    ["Dwarvish"] = true,
    ["Gnomish"] = true,
    ["Draenei"] = true,
}

local hordeLanguages = {
    ["Orcish"] = true,
    ["Taurahe"] = true,
    ["Zandali"] = true,
    ["Gutterspeak"] = true,
    ["Thalassian"] = true,
}

local playerFaction = UnitFactionGroup("player")
local wasInNeutralCity = false
local lastCityName = nil

-- Forward declarations
local optionsPanel
local CheckCityAnnouncement
local UpdateMinimapButton

local activeCustomFont = nil

local function ResolveFontPath()
    if activeCustomFont then
        return activeCustomFont
    end
    local probe = CreateFrame("Frame"):CreateFontString(nil, "ARTWORK")
    probe:SetFont(STANDARD_TEXT_FONT, 12, "")
    if pcall(probe.SetFont, probe, customFont, 12, "") then
        activeCustomFont = customFont
        return activeCustomFont
    end
    activeCustomFont = STANDARD_TEXT_FONT
    return activeCustomFont
end

local function ApplyFontSafe(fontString, size, flags)
    if not fontString or not fontString.SetFont then return end
    local path = ResolveFontPath()
    local ok = pcall(fontString.SetFont, fontString, path, size, flags or "")
    if not ok then
        fontString:SetFont(STANDARD_TEXT_FONT, size, flags or "")
    end
end

local function IncrementBlockedCounter()
    sessionBlocked = sessionBlocked + 1
    if FactionChatFilterDB then
        FactionChatFilterDB.totalBlocked = (FactionChatFilterDB.totalBlocked or 0) + 1
    end
    if optionsPanel and optionsPanel:IsShown() and optionsPanel.refresh then
        optionsPanel.refresh()
    end
end

local function NormalizeMessage(msg)
    if not msg then return "" end
    local cleaned = string.lower(strtrim(msg))
    cleaned = string.gsub(cleaned, "%s+", " ")
    return cleaned
end

local function CleanupSpamCache(now)
    if now - lastSpamCleanup < 30 then return end
    lastSpamCleanup = now
    for key, entry in pairs(spamCache) do
        if (now - entry.lastSeen) > (SPAM_RESET_WINDOW * 2) then
            spamCache[key] = nil
        end
    end
end

local function IsDuplicateSpam(event, author, msg)
    if not FactionChatFilterDB or FactionChatFilterDB.antiSpamEnabled ~= true then
        return false
    end
    if not author or author == "" or author == UnitName("player") then
        return false
    end

    local normMsg = NormalizeMessage(msg)
    if normMsg == "" then
        return false
    end

    local now = GetTime()
    CleanupSpamCache(now)

    local key = event .. "|" .. string.lower(author) .. "|" .. normMsg
    local entry = spamCache[key]

    if not entry then
        spamCache[key] = { lastSeen = now, lastShown = now }
        return false
    end

    local elapsedSinceSeen = now - entry.lastSeen
    entry.lastSeen = now

    if elapsedSinceSeen <= SPAM_BLOCK_WINDOW then
        return true
    end

    if elapsedSinceSeen >= SPAM_RESET_WINDOW then
        entry.lastShown = now
        return false
    end

    return false
end

local function IsInNeutralCity()
    local zone = GetRealZoneText() or ""
    if neutralCities[zone] then
        return true, zone
    end
    return false, zone
end

local function IsFilterActiveHere()
    if not FactionChatFilterDB or FactionChatFilterDB.cityOnly ~= true then
        return false
    end
    local inCity = IsInNeutralCity()
    return inCity
end

local function IsOppositeLanguage(language)
    if not language or language == "" then
        return false
    end
    if playerFaction == "Horde" and allianceLanguages[language] then
        return true
    elseif playerFaction == "Alliance" and hordeLanguages[language] then
        return true
    end
    return false
end

local function FactionFilter(self, event, msg, author, language, ...)
    local active = IsFilterActiveHere()
    if FactionChatFilterDB and FactionChatFilterDB.debugMode then
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "|cff888888[FCF Debug]|r ev=%s active=%s lang=%s author=%s",
            tostring(event), tostring(active), tostring(language), tostring(author)
        ))
    end

    if active and author ~= UnitName("player") then
        if event == "CHAT_MSG_SAY" or event == "CHAT_MSG_YELL" then
            if IsOppositeLanguage(language) then
                IncrementBlockedCounter()
                return true
            end
        elseif event == "CHAT_MSG_EMOTE" then
            if msg and (
                string.find(msg, "makes some strange gestures") or
                string.find(msg, "cannot understand")
            ) then
                IncrementBlockedCounter()
                return true
            end
        end
    end

    if IsDuplicateSpam(event, author, msg) then
        IncrementBlockedCounter()
        return true
    end

    return false
end

local filteredEvents = {
    "CHAT_MSG_SAY",
    "CHAT_MSG_YELL",
    "CHAT_MSG_EMOTE",
    "CHAT_MSG_CHANNEL",
    "CHAT_MSG_PARTY",
    "CHAT_MSG_PARTY_LEADER",
    "CHAT_MSG_RAID",
    "CHAT_MSG_RAID_LEADER",
    "CHAT_MSG_GUILD",
}

for _, ev in ipairs(filteredEvents) do
    ChatFrame_AddMessageEventFilter(ev, FactionFilter)
end

-- Draggable Minimap Button
local minimapBtn = CreateFrame("Button", "FactionChatFilterMinimapButton", Minimap)
minimapBtn:SetWidth(31)
minimapBtn:SetHeight(31)
minimapBtn:SetFrameStrata("MEDIUM")
minimapBtn:SetFrameLevel(8)
minimapBtn:RegisterForClicks("LeftButtonUp", "RightButtonUp")
minimapBtn:RegisterForDrag("LeftButton")
minimapBtn:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

local mmBorder = minimapBtn:CreateTexture(nil, "OVERLAY")
mmBorder:SetWidth(53)
mmBorder:SetHeight(53)
mmBorder:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
mmBorder:SetPoint("TOPLEFT", 0, 0)

local mmIcon = minimapBtn:CreateTexture(nil, "BACKGROUND")
mmIcon:SetWidth(20)
mmIcon:SetHeight(20)
mmIcon:SetTexture("Interface\\Icons\\INV_Misc_Note_02")
mmIcon:SetPoint("CENTER", 0, 1)

local function UpdateMinimapPosition()
    local angle = math.rad(FactionChatFilterDB and FactionChatFilterDB.minimapAngle or 225)
    local x = math.cos(angle) * 80
    local y = math.sin(angle) * 80
    minimapBtn:ClearAllPoints()
    minimapBtn:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

UpdateMinimapButton = function()
    if not FactionChatFilterDB then return end
    if FactionChatFilterDB.showMinimap then
        minimapBtn:Show()
    else
        minimapBtn:Hide()
    end

    if FactionChatFilterDB.cityOnly == true or FactionChatFilterDB.antiSpamEnabled == true then
        mmIcon:SetVertexColor(0.2, 1.0, 0.2)
    else
        mmIcon:SetVertexColor(1.0, 0.2, 0.2)
    end

    UpdateMinimapPosition()
end

minimapBtn:SetScript("OnDragStart", function(self)
    self:SetScript("OnUpdate", function()
        local mx, my = Minimap:GetCenter()
        local cx, cy = GetCursorPosition()
        local scale = Minimap:GetEffectiveScale()
        cx, cy = cx / scale, cy / scale
        local angle = math.deg(math.atan2(cy - my, cx - mx))
        FactionChatFilterDB.minimapAngle = angle
        UpdateMinimapPosition()
    end)
end)

minimapBtn:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
end)

minimapBtn:SetScript("OnClick", function(self, button)
    InterfaceOptionsFrame_OpenToCategory(optionsPanel)
end)

minimapBtn:SetScript("OnEnter", function(self)
    local s = GetStrings()
    local total = (FactionChatFilterDB and FactionChatFilterDB.totalBlocked) or 0
    GameTooltip:SetOwner(self, "ANCHOR_LEFT")
    GameTooltip:AddLine("FactionChatFilter")
    GameTooltip:AddLine(string.format(s.mmBlocked, sessionBlocked, total), 0.9, 0.9, 0.9)
    GameTooltip:AddLine(" ")
    GameTooltip:AddLine(s.mmLeft, 0.8, 0.8, 0.8)
    GameTooltip:AddLine(s.mmDrag, 0.8, 0.8, 0.8)
    GameTooltip:Show()
end)

minimapBtn:SetScript("OnLeave", function(self)
    GameTooltip:Hide()
end)

-- Interface -> AddOns options panel
optionsPanel = CreateFrame("Frame", "FactionChatFilterOptionsPanel", UIParent)
optionsPanel.name = "FactionChatFilter"

local title = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 16, -16)
title:SetText("FactionChatFilter")
ApplyFontSafe(title, 16, "")

local authorText = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
authorText:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -8)
ApplyFontSafe(authorText, 12, "")

local commandsText = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
commandsText:SetPoint("TOPLEFT", authorText, "BOTTOMLEFT", 0, -4)
ApplyFontSafe(commandsText, 10, "")

local statsText = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
statsText:SetPoint("TOPLEFT", commandsText, "BOTTOMLEFT", 0, -10)
ApplyFontSafe(statsText, 12, "")

local resetBtn = CreateFrame("Button", "FactionChatFilterResetBtn", optionsPanel, "UIPanelButtonTemplate")
resetBtn:SetWidth(165)
resetBtn:SetHeight(22)
resetBtn:SetPoint("TOPLEFT", statsText, "BOTTOMLEFT", 0, -8)
ApplyFontSafe(resetBtn:GetFontString(), 11, "")
resetBtn:SetScript("OnClick", function()
    sessionBlocked = 0
    if FactionChatFilterDB then
        FactionChatFilterDB.totalBlocked = 0
    end
    if optionsPanel.refresh then
        optionsPanel.refresh()
    end
    local s = GetStrings()
    DEFAULT_CHAT_FRAME:AddMessage(s.resetChat)
end)
resetBtn:SetScript("OnEnter", function(self)
    local s = GetStrings()
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(s.btnResetTip, 1, 1, 1, true)
    GameTooltip:Show()
end)
resetBtn:SetScript("OnLeave", function(self)
    GameTooltip:Hide()
end)

local function CreateCheckbox(nameSuffix, yOffset, key, onClickExtra)
    local cb = CreateFrame("CheckButton", "FactionChatFilterCB_" .. nameSuffix, optionsPanel, "InterfaceOptionsCheckButtonTemplate")
    cb:SetPoint("TOPLEFT", 16, yOffset)

    local label = getglobal(cb:GetName() .. "Text")
    ApplyFontSafe(label, 12, "")

    cb:SetScript("OnClick", function(self)
        local checked = self:GetChecked() and true or false
        FactionChatFilterDB[key] = checked
        PlaySound(checked and "igMainMenuOptionCheckBoxOn" or "igMainMenuOptionCheckBoxOff")
        if onClickExtra then
            onClickExtra()
        end
    end)

    return cb
end

local cbCityOnly, cbAntiSpam, cbMinimap, cbLithuanian

local function ApplyLocaleToPanel()
    local s = GetStrings()
    local total = (FactionChatFilterDB and FactionChatFilterDB.totalBlocked) or 0
    authorText:SetText(s.authorLine)
    commandsText:SetText(s.commandsLine)
    statsText:SetText(string.format(s.statsLine, sessionBlocked, total))
    resetBtn:SetText(s.btnReset)

    ApplyFontSafe(title, 16, "")
    ApplyFontSafe(authorText, 12, "")
    ApplyFontSafe(commandsText, 10, "")
    ApplyFontSafe(statsText, 12, "")
    ApplyFontSafe(resetBtn:GetFontString(), 11, "")

    local labels = {
        { cbCityOnly, s.cbCityOnly, s.cbCityOnlyTip },
        { cbAntiSpam, s.cbAntiSpam, s.cbAntiSpamTip },
        { cbMinimap, s.cbMinimap, s.cbMinimapTip },
        { cbLithuanian, s.cbLithuanian, s.cbLithuanianTip },
    }

    for _, item in ipairs(labels) do
        local cb, text, tip = item[1], item[2], item[3]
        local fs = getglobal(cb:GetName() .. "Text")
        fs:SetText(text)
        ApplyFontSafe(fs, 12, "")
        cb.tooltipText = tip
    end
end

cbCityOnly = CreateCheckbox("cityOnly", -138, "cityOnly", function()
    CheckCityAnnouncement(true)
    UpdateMinimapButton()
end)
cbAntiSpam = CreateCheckbox("antiSpamEnabled", -174, "antiSpamEnabled", function()
    UpdateMinimapButton()
end)
cbMinimap = CreateCheckbox("showMinimap", -210, "showMinimap", function()
    UpdateMinimapButton()
end)
cbLithuanian = CreateCheckbox("useLithuanian", -246, "useLithuanian", function()
    optionsPanel.refresh()
end)

optionsPanel.refresh = function()
    if not FactionChatFilterDB then return end
    cbCityOnly:SetChecked(FactionChatFilterDB.cityOnly == true)
    cbAntiSpam:SetChecked(FactionChatFilterDB.antiSpamEnabled == true)
    cbMinimap:SetChecked(FactionChatFilterDB.showMinimap == true)
    cbLithuanian:SetChecked(FactionChatFilterDB.useLithuanian == true)
    ApplyLocaleToPanel()
    UpdateMinimapButton()
end

optionsPanel:SetScript("OnShow", function()
    activeCustomFont = nil
    optionsPanel.refresh()
end)

InterfaceOptions_AddCategory(optionsPanel)

-- City check with 1.5s debounce to prevent double enter/exit messages
local cityTimerFrame = CreateFrame("Frame")
local pendingCheckAt = 0
local DELAY_SECONDS = 1.5

local function RunCityCheckNow()
    if not FactionChatFilterDB or FactionChatFilterDB.cityOnly ~= true then
        wasInNeutralCity = false
        lastCityName = nil
        return
    end

    local inCity, zoneName = IsInNeutralCity()
    local s = GetStrings()

    if inCity then
        if not wasInNeutralCity or lastCityName ~= zoneName then
            wasInNeutralCity = true
            lastCityName = zoneName
            DEFAULT_CHAT_FRAME:AddMessage(string.format(s.cityEnterMsg, zoneName))
        end
    else
        if wasInNeutralCity then
            local leftCity = lastCityName or (GetZoneText() or "the city")
            wasInNeutralCity = false
            lastCityName = nil
            DEFAULT_CHAT_FRAME:AddMessage(string.format(s.cityExitMsg, leftCity))
        end
    end
end

cityTimerFrame:SetScript("OnUpdate", function(self, elapsed)
    if pendingCheckAt > 0 and GetTime() >= pendingCheckAt then
        pendingCheckAt = 0
        RunCityCheckNow()
    end
end)

CheckCityAnnouncement = function(force)
    if force then
        pendingCheckAt = 0
        wasInNeutralCity = false
        lastCityName = nil
        RunCityCheckNow()
        return
    end
    pendingCheckAt = GetTime() + DELAY_SECONDS
end

-- Events
local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
frame:RegisterEvent("ZONE_CHANGED")
frame:RegisterEvent("ZONE_CHANGED_INDOORS")

frame:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" and name == addonName then
        if not FactionChatFilterDB then
            FactionChatFilterDB = {}
        end
        for k, v in pairs(defaults) do
            if FactionChatFilterDB[k] == nil then
                FactionChatFilterDB[k] = v
            end
        end
        FactionChatFilterDB.enabled = nil
        FactionChatFilterDB.filterEmotes = nil
        FactionChatFilterDB.strictUnknownLang = nil
        FactionChatFilterDB.loginMessage = nil
        playerFaction = UnitFactionGroup("player")
        optionsPanel.refresh()
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        playerFaction = UnitFactionGroup("player")
        UpdateMinimapButton()
        local s = GetStrings()
        DEFAULT_CHAT_FRAME:AddMessage(s.loginMsg)
        if FactionChatFilterDB and FactionChatFilterDB.cityOnly == true then
            local inCity, zoneName = IsInNeutralCity()
            if inCity then
                wasInNeutralCity = true
                lastCityName = zoneName
                DEFAULT_CHAT_FRAME:AddMessage(string.format(s.cityEnterMsg, zoneName))
            end
        end
        self:UnregisterEvent("PLAYER_LOGIN")
    else
        CheckCityAnnouncement(false)
    end
end)

-- Slash commands (/fcf)
SLASH_FACTIONCHATFILTER1 = "/fcf"
SlashCmdList["FACTIONCHATFILTER"] = function(input)
    local cmd = string.lower(strtrim(input or ""))
    local s = GetStrings()

    if cmd == "stats" then
        local total = (FactionChatFilterDB and FactionChatFilterDB.totalBlocked) or 0
        DEFAULT_CHAT_FRAME:AddMessage(string.format(s.statsChat, sessionBlocked, total))
    elseif cmd == "debug" then
        FactionChatFilterDB.debugMode = not FactionChatFilterDB.debugMode
        DEFAULT_CHAT_FRAME:AddMessage(FactionChatFilterDB.debugMode and s.debugOn or s.debugOff)
    elseif cmd == "" or cmd == "options" or cmd == "config" then
        InterfaceOptionsFrame_OpenToCategory(optionsPanel)
    else
        DEFAULT_CHAT_FRAME:AddMessage(s.helpHeader)
        DEFAULT_CHAT_FRAME:AddMessage(s.helpOptions)
        DEFAULT_CHAT_FRAME:AddMessage(s.helpStats)
        DEFAULT_CHAT_FRAME:AddMessage(s.helpDebug)
    end
end