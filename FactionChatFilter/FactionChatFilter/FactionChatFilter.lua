local addonName = ...
if type(addonName) ~= "string" or addonName == "" then
    addonName = "FactionChatFilter"
end

local SCHEMA_VERSION = 2
local customFont = "Interface\\AddOns\\" .. addonName .. "\\Fonts\\arial.ttf"
local DISCORD_URL = "https://discord.com/users/238617407386681344"

local defaults = {
    schemaVersion = SCHEMA_VERSION,
    cityOnly = true,
    antiSpamEnabled = true,
    pauseSpamInCombatOrInstance = true,
    useLithuanian = true,
    showMinimap = true,
    minimapAngle = 225,
    totalBlocked = 0,
    debugMode = false,
}

local legacyKeys = {
    "enabled",
    "filterEmotes",
    "strictUnknownLang",
    "loginMessage",
}

local SPAM_BLOCK_WINDOW = 2.0
local SPAM_RESET_WINDOW = 5.0
local spamCache = {}
local lastSpamCleanup = 0
local sessionBlocked = 0

-- ============================================================================
-- Localization
-- ============================================================================
local localeStrings = {
    en = {
        authorLine = "|cffffcc00Created by:|r |cffff9900Nerfmeharder|r",
        commandsLine = "Commands: /fcf, /fcf stats, /fcf debug",
        statsLine = "Blocked messages: |cff33ff99%d|r (session)  |  |cffffcc00%d|r (total)",
        btnReset = "Reset counter",
        btnResetTip = "Resets session and total counters to 0 and clears spam cache.",
        btnLang = "Lithuanian",
        btnLangTip = "Switch UI and chat messages to Lithuanian.",
        langSwitched = "|cff33ff99[FactionChatFilter]|r Language switched to Lithuanian.",
        btnDiscord = "Discord: vytautas1992",
        btnDiscordTip = "Open a box with the Discord link so you can copy it (Ctrl+C).",
        discordPopupText = "Discord profile link for vytautas1992 (Ctrl+C to copy):",
        discordChatMsg = "|cff5865F2[FactionChatFilter]|r Discord: vytautas1992 — %s",
        cbCityOnly = "Faction filter in Dalaran & Shattrath only",
        cbCityOnlyTip = "Hides opposite-faction /s, /y, and emotes in neutral cities. Uncheck to turn this filter off.",
        cbAntiSpam = "Anti-spam (2s block, 5s cooldown)",
        cbAntiSpamTip = "Blocks repeated messages from the same player within 2s and allows them again after 5s. Guild, party, and raid tabs are untouched.",
        cbPauseSpam = "Pause anti-spam in combat & instances",
        cbPauseSpamTip = "Pauses anti-spam during combat, BGs, arenas, dungeons, and raids so callouts aren't missed.",
        cbMinimap = "Show minimap button",
        cbMinimapTip = "Show or hide the button next to the minimap.",
        loginMsg = "|cffffff00[System]|r FactionChatFilter is active — created by |cffff9900Nerfmeharder|r.",
        cityEnterMsg = "|cffffff00[System]|r In %s, opposite-faction /s, /y, and emotes are hidden.",
        cityExitMsg = "|cffffff00[System]|r You left %s. Opposite-faction messages are visible again.",
        statsChat = "|cff33ff99[FactionChatFilter]|r Blocked: %d (session), %d (total).",
        resetChat = "|cff33ff99[FactionChatFilter]|r Counter reset and spam cache cleared.",
        debugOn = "|cff33ff99[FactionChatFilter]|r Debug logging enabled.",
        debugOff = "|cff33ff99[FactionChatFilter]|r Debug logging disabled.",
        helpHeader = "|cff33ff99[FactionChatFilter]|r Commands:",
        helpOptions = "  /fcf - open settings",
        helpStats = "  /fcf stats - show blocked message count",
        helpDebug = "  /fcf debug - toggle chat event debug log",
        mmBlocked = "Blocked: %d session / %d total",
        mmLeft = "Left-Click: Open settings",
        mmDrag = "Drag: Move button around minimap",
    },
    lt = {
        authorLine = "|cffffcc00Sukūrė:|r |cffff9900Nerfmeharder|r",
        commandsLine = "Komandos: /fcf, /fcf stats, /fcf debug",
        statsLine = "Užblokuota žinučių: |cff33ff99%d|r (sesijoje)  |  |cffffcc00%d|r (iš viso)",
        btnReset = "Išvalyti skaitliuką",
        btnResetTip = "Atstato sesijos ir bendrą skaitliuką į 0 bei išvalo spam atmintį.",
        btnLang = "English",
        btnLangTip = "Perjungia lango ir pranešimų kalbą į anglų.",
        langSwitched = "|cff33ff99[FactionChatFilter]|r Kalba pakeista į anglų.",
        btnDiscord = "Discord: vytautas1992",
        btnDiscordTip = "Atidaro langą su Discord nuoroda, kad galėtum nukopijuoti (Ctrl+C).",
        discordPopupText = "Discord nuoroda (vytautas1992) — Ctrl+C nukopijuoti:",
        discordChatMsg = "|cff5865F2[FactionChatFilter]|r Discord: vytautas1992 — %s",
        cbCityOnly = "Frakcijų filtras tik Dalaran ir Shattrath",
        cbCityOnlyTip = "Kai įjungta, šiuose miestuose nematysite kitos frakcijos /s, /y ir emocijų. Kai išjungta — šis filtras neveikia.",
        cbAntiSpam = "Anti-spam (2 sek. blokas, 5 sek. pauzė)",
        cbAntiSpamTip = "Blokuoja pasikartojančias to paties žaidėjo žinutes per 2 sek.; vėl leidžia po 5 sek. Gildijos, grupės ir reido skirtukų neliečia.",
        cbPauseSpam = "Pristabdyti anti-spam kovoje ir instansuose",
        cbPauseSpamTip = "Automatiškai išjungia anti-spam kovoje, BG, arenoje, požemiuose ir reiduose, kad nepraleistum šaukinių.",
        cbMinimap = "Rodyti minimap mygtuką",
        cbMinimapTip = "Parodo arba paslepia mygtuką prie minimap.",
        loginMsg = "|cffffff00[System]|r FactionChatFilter aktyvus — sukūrė |cffff9900Nerfmeharder|r.",
        cityEnterMsg = "|cffffff00[System]|r Mieste %s kitos frakcijos /s, /y ir emocijos slepiamos.",
        cityExitMsg = "|cffffff00[System]|r Išėjote iš %s. Kitos frakcijos žinutės vėl matomos.",
        statsChat = "|cff33ff99[FactionChatFilter]|r Užblokuota: %d (sesijoje), %d (iš viso).",
        resetChat = "|cff33ff99[FactionChatFilter]|r Skaitliukas atstatytas, spam atmintis išvalyta.",
        debugOn = "|cff33ff99[FactionChatFilter]|r Debug žurnalas įjungtas.",
        debugOff = "|cff33ff99[FactionChatFilter]|r Debug žurnalas išjungtas.",
        helpHeader = "|cff33ff99[FactionChatFilter]|r Komandos:",
        helpOptions = "  /fcf - atidaryti nustatymus",
        helpStats = "  /fcf stats - parodyti užblokuotų žinučių skaičių",
        helpDebug = "  /fcf debug - įjungti arba išjungti įvykių tikrinimą",
        mmBlocked = "Užblokuota: %d sesijoje / %d iš viso",
        mmLeft = "Kairys paspaudimas: Atidaryti nustatymus",
        mmDrag = "Tempimas: Perkelti mygtuką aplink minimap",
    },
}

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
local isLoggedIn = false
local resolvedFontPath = nil

-- Forward declarations
local optionsPanel
local CheckCityAnnouncement
local UpdateMinimapButton

local function GetStrings()
    if FactionChatFilterDB and FactionChatFilterDB.useLithuanian then
        return localeStrings.lt
    end
    return localeStrings.en
end

-- ============================================================================
-- Schema & SavedVariables Migration
-- ============================================================================
local function EnsureValidDB()
    if type(FactionChatFilterDB) ~= "table" then
        FactionChatFilterDB = {}
    end

    local boolKeys = {
        "cityOnly",
        "antiSpamEnabled",
        "pauseSpamInCombatOrInstance",
        "useLithuanian",
        "showMinimap",
        "debugMode",
    }

    for _, key in ipairs(boolKeys) do
        if type(FactionChatFilterDB[key]) ~= "boolean" then
            FactionChatFilterDB[key] = defaults[key]
        end
    end

    if type(FactionChatFilterDB.minimapAngle) ~= "number" then
        FactionChatFilterDB.minimapAngle = defaults.minimapAngle
    end

    if type(FactionChatFilterDB.totalBlocked) ~= "number" or FactionChatFilterDB.totalBlocked < 0 then
        FactionChatFilterDB.totalBlocked = defaults.totalBlocked
    end

    for _, key in ipairs(legacyKeys) do
        FactionChatFilterDB[key] = nil
    end

    FactionChatFilterDB.schemaVersion = SCHEMA_VERSION
end

local function ResetCountersAndCache()
    sessionBlocked = 0
    wipe(spamCache)
    lastSpamCleanup = 0
    if FactionChatFilterDB then
        FactionChatFilterDB.totalBlocked = 0
    end
    if optionsPanel and optionsPanel:IsShown() and optionsPanel.refresh then
        optionsPanel.refresh()
    end
    DEFAULT_CHAT_FRAME:AddMessage(GetStrings().resetChat)
end

-- ============================================================================
-- Font Resolution (Cached Once Per Session)
-- ============================================================================
local function ResolveFontPath()
    if resolvedFontPath then
        return resolvedFontPath
    end

    local probeFrame = CreateFrame("Frame")
    local probe = probeFrame:CreateFontString(nil, "ARTWORK")
    probe:SetFont(STANDARD_TEXT_FONT, 12, "")

    if pcall(probe.SetFont, probe, customFont, 12, "") then
        resolvedFontPath = customFont
    else
        resolvedFontPath = STANDARD_TEXT_FONT
    end

    probeFrame:Hide()
    return resolvedFontPath
end

local function ApplyFontSafe(fontString, size, flags)
    if not fontString or not fontString.SetFont then return end
    local path = ResolveFontPath()
    local ok = pcall(fontString.SetFont, fontString, path, size, flags or "")
    if not ok then
        fontString:SetFont(STANDARD_TEXT_FONT, size, flags or "")
    end
end

local function ApplyTooltipFontSafe()
    if not GameTooltip then return end
    for i = 1, GameTooltip:NumLines() do
        local left = _G["GameTooltipTextLeft" .. i]
        if left then
            ApplyFontSafe(left, 11, "")
        end
    end
end

-- ============================================================================
-- Discord Copy Dialog
-- ============================================================================
StaticPopupDialogs["FACTIONCHATFILTER_DISCORD_URL"] = {
    text = "%s",
    button1 = OKAY,
    hasEditBox = 1,
    editBoxWidth = 320,
    timeout = 0,
    whileDead = 1,
    hideOnEscape = 1,
    preferredIndex = 3,
    OnShow = function(self)
        local editBox = self.editBox or _G[self:GetName() .. "EditBox"]
        if editBox then
            editBox:SetText(DISCORD_URL)
            editBox:HighlightText()
            editBox:SetFocus()
        end
    end,
    EditBoxOnEscapePressed = function(self)
        self:GetParent():Hide()
    end,
}

local function ShowDiscordLink()
    local s = GetStrings()
    DEFAULT_CHAT_FRAME:AddMessage(string.format(s.discordChatMsg, DISCORD_URL))
    local dialog = StaticPopup_Show("FACTIONCHATFILTER_DISCORD_URL", s.discordPopupText)
    if dialog then
        local editBox = dialog.editBox or _G[dialog:GetName() .. "EditBox"]
        if editBox then
            editBox:SetText(DISCORD_URL)
            editBox:HighlightText()
            editBox:SetFocus()
        end
    end
end

-- ============================================================================
-- City & Faction Filtering
-- ============================================================================
local function IsInNeutralCity()
    local zone = GetRealZoneText() or ""
    if neutralCities[zone] then
        return true, zone
    end
    return false, zone
end

local function IsFactionFilterActiveHere()
    if not FactionChatFilterDB or FactionChatFilterDB.cityOnly ~= true then
        return false
    end
    return IsInNeutralCity()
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

local function IsOppositeFactionMessage(event, msg, author, language)
    if not IsFactionFilterActiveHere() then
        return false
    end
    if author == UnitName("player") then
        return false
    end
    if event == "CHAT_MSG_SAY" or event == "CHAT_MSG_YELL" then
        return IsOppositeLanguage(language)
    end
    if event == "CHAT_MSG_EMOTE" and msg then
        return string.find(msg, "makes some strange gestures") ~= nil
            or string.find(msg, "cannot understand") ~= nil
    end
    return false
end

-- ============================================================================
-- Anti-Spam Filter (2s Block / 5s Reset)
-- ============================================================================
local function NormalizeMessage(msg)
    if not msg then return "" end
    local cleaned = string.lower(strtrim(msg))
    return string.gsub(cleaned, "%s+", " ")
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

local function IsAntiSpamPaused()
    if not FactionChatFilterDB or FactionChatFilterDB.pauseSpamInCombatOrInstance ~= true then
        return false
    end
    if InCombatLockdown and InCombatLockdown() then
        return true
    end
    if IsInInstance then
        local inInstance, instanceType = IsInInstance()
        if inInstance and (
            instanceType == "pvp" or
            instanceType == "arena" or
            instanceType == "party" or
            instanceType == "raid"
        ) then
            return true
        end
    end
    return false
end

local function BuildSpamKey(event, author, msg, channelName)
    local scope = event
    if event == "CHAT_MSG_CHANNEL" and channelName and channelName ~= "" then
        scope = scope .. ":" .. string.lower(channelName)
    end
    return scope .. "|" .. string.lower(author) .. "|" .. NormalizeMessage(msg)
end

local function IsDuplicateSpam(event, author, msg, channelName)
    if not FactionChatFilterDB or FactionChatFilterDB.antiSpamEnabled ~= true then
        return false
    end
    if IsAntiSpamPaused() then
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

    local key = BuildSpamKey(event, author, msg, channelName)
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

local function IncrementBlockedCounter()
    sessionBlocked = sessionBlocked + 1
    if FactionChatFilterDB then
        FactionChatFilterDB.totalBlocked = (FactionChatFilterDB.totalBlocked or 0) + 1
    end
    if optionsPanel and optionsPanel:IsShown() and optionsPanel.refresh then
        optionsPanel.refresh()
    end
end

local function IsGroupOrGuildEvent(event)
    return event == "CHAT_MSG_GUILD"
        or event == "CHAT_MSG_PARTY"
        or event == "CHAT_MSG_PARTY_LEADER"
        or event == "CHAT_MSG_RAID"
        or event == "CHAT_MSG_RAID_LEADER"
end

local function FactionFilter(self, event, msg, author, language, _, _, _, _, channelName)
    if IsGroupOrGuildEvent(event) then
        return false
    end

    local factionActive = IsFactionFilterActiveHere()
    local spamPaused = IsAntiSpamPaused()

    if FactionChatFilterDB and FactionChatFilterDB.debugMode then
        DEFAULT_CHAT_FRAME:AddMessage(string.format(
            "|cff888888[FCF Debug]|r frame=%s ev=%s factionActive=%s spamPaused=%s lang=%s author=%s",
            tostring(self and self:GetName()), tostring(event), tostring(factionActive),
            tostring(spamPaused), tostring(language), tostring(author)
        ))
    end

    if IsOppositeFactionMessage(event, msg, author, language) then
        IncrementBlockedCounter()
        return true
    end

    if IsDuplicateSpam(event, author, msg, channelName) then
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
}

for _, ev in ipairs(filteredEvents) do
    ChatFrame_AddMessageEventFilter(ev, FactionFilter)
end

-- ============================================================================
-- Minimap Button
-- ============================================================================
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
        FactionChatFilterDB.minimapAngle = math.deg(math.atan2(cy - my, cx - mx))
        UpdateMinimapPosition()
    end)
end)

minimapBtn:SetScript("OnDragStop", function(self)
    self:SetScript("OnUpdate", nil)
end)

local function OpenOptionsPanel()
    if not InterfaceOptionsFrame_OpenToCategory then return end
    InterfaceOptionsFrame_OpenToCategory(optionsPanel.name)
    InterfaceOptionsFrame_OpenToCategory(optionsPanel.name)
end

minimapBtn:SetScript("OnClick", function()
    OpenOptionsPanel()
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
    ApplyTooltipFontSafe()
    GameTooltip:Show()
end)

minimapBtn:SetScript("OnLeave", function()
    GameTooltip:Hide()
end)

-- ============================================================================
-- Interface -> AddOns Options Panel (Polished Layout)
-- ============================================================================
optionsPanel = CreateFrame("Frame", "FactionChatFilterOptionsPanel", UIParent)
optionsPanel.name = "FactionChatFilter"

local title = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
title:SetPoint("TOPLEFT", 18, -16)
title:SetText("FactionChatFilter")
ApplyFontSafe(title, 17, "")

local authorText = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontNormal")
authorText:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
ApplyFontSafe(authorText, 12, "")

local commandsText = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
commandsText:SetPoint("TOPLEFT", authorText, "BOTTOMLEFT", 0, -3)
ApplyFontSafe(commandsText, 10, "")

local headerDivider = optionsPanel:CreateTexture(nil, "ARTWORK")
headerDivider:SetHeight(1)
headerDivider:SetPoint("TOPLEFT", commandsText, "BOTTOMLEFT", 0, -10)
headerDivider:SetPoint("RIGHT", optionsPanel, "RIGHT", -18, 0)
headerDivider:SetTexture(1, 1, 1, 0.16)

local statsText = optionsPanel:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
statsText:SetPoint("TOPLEFT", headerDivider, "BOTTOMLEFT", 0, -10)
ApplyFontSafe(statsText, 12, "")

local resetBtn = CreateFrame("Button", "FactionChatFilterResetBtn", optionsPanel, "UIPanelButtonTemplate")
resetBtn:SetWidth(160)
resetBtn:SetHeight(24)
resetBtn:SetPoint("TOPLEFT", statsText, "BOTTOMLEFT", 0, -10)
resetBtn:SetScript("OnClick", ResetCountersAndCache)
resetBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(GetStrings().btnResetTip, 1, 1, 1, true)
    ApplyTooltipFontSafe()
    GameTooltip:Show()
end)
resetBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

local langBtn = CreateFrame("Button", "FactionChatFilterLangBtn", optionsPanel, "UIPanelButtonTemplate")
langBtn:SetWidth(108)
langBtn:SetHeight(24)
langBtn:SetPoint("LEFT", resetBtn, "RIGHT", 8, 0)
langBtn:SetScript("OnClick", function()
    EnsureValidDB()
    FactionChatFilterDB.useLithuanian = not FactionChatFilterDB.useLithuanian
    PlaySound("igMainMenuOptionCheckBoxOn")
    optionsPanel.refresh()
    DEFAULT_CHAT_FRAME:AddMessage(GetStrings().langSwitched)
end)
langBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(GetStrings().btnLangTip, 1, 1, 1, true)
    ApplyTooltipFontSafe()
    GameTooltip:Show()
end)
langBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

local discordBtn = CreateFrame("Button", "FactionChatFilterDiscordBtn", optionsPanel, "UIPanelButtonTemplate")
discordBtn:SetWidth(182)
discordBtn:SetHeight(24)
discordBtn:SetPoint("LEFT", langBtn, "RIGHT", 8, 0)
discordBtn:SetScript("OnClick", ShowDiscordLink)
discordBtn:SetScript("OnEnter", function(self)
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    GameTooltip:AddLine(GetStrings().btnDiscordTip, 1, 1, 1, true)
    ApplyTooltipFontSafe()
    GameTooltip:Show()
end)
discordBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)

local listDivider = optionsPanel:CreateTexture(nil, "ARTWORK")
listDivider:SetHeight(1)
listDivider:SetPoint("TOPLEFT", resetBtn, "BOTTOMLEFT", 0, -14)
listDivider:SetPoint("RIGHT", optionsPanel, "RIGHT", -18, 0)
listDivider:SetTexture(1, 1, 1, 0.12)

local function CreateCheckbox(nameSuffix, anchorTo, yOffset, key, onClickExtra)
    local cb = CreateFrame("CheckButton", "FactionChatFilterCB_" .. nameSuffix, optionsPanel, "InterfaceOptionsCheckButtonTemplate")
    cb:SetPoint("TOPLEFT", anchorTo, "BOTTOMLEFT", 0, yOffset)
    local fs = getglobal(cb:GetName() .. "Text")
    if fs then
        fs:SetWidth(430)
        fs:SetJustifyH("LEFT")
        if fs.SetWordWrap then
            fs:SetWordWrap(true)
        end
        ApplyFontSafe(fs, 12, "")
    end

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

local cbCityOnly = CreateCheckbox("cityOnly", listDivider, -14, "cityOnly", function()
    CheckCityAnnouncement(true)
    UpdateMinimapButton()
end)
local cbAntiSpam = CreateCheckbox("antiSpamEnabled", cbCityOnly, -10, "antiSpamEnabled", function()
    UpdateMinimapButton()
end)
local cbPauseSpam = CreateCheckbox("pauseSpamInCombatOrInstance", cbAntiSpam, -10, "pauseSpamInCombatOrInstance", function()
    optionsPanel.refresh()
end)
local cbMinimap = CreateCheckbox("showMinimap", cbPauseSpam, -10, "showMinimap", function()
    UpdateMinimapButton()
end)

local function FitButtonFont(btn, maxWidth)
    local fs = btn:GetFontString()
    if not fs then return end
    ApplyFontSafe(fs, 11, "")
    if fs:GetStringWidth() > (maxWidth - 14) then
        ApplyFontSafe(fs, 10, "")
    end
end

local function ApplyLocaleToPanel()
    local s = GetStrings()
    local total = (FactionChatFilterDB and FactionChatFilterDB.totalBlocked) or 0

    authorText:SetText(s.authorLine)
    commandsText:SetText(s.commandsLine)
    statsText:SetText(string.format(s.statsLine, sessionBlocked, total))
    resetBtn:SetText(s.btnReset)
    langBtn:SetText(s.btnLang)
    discordBtn:SetText(s.btnDiscord)

    ApplyFontSafe(title, 17, "")
    ApplyFontSafe(authorText, 12, "")
    ApplyFontSafe(commandsText, 10, "")
    ApplyFontSafe(statsText, 12, "")
    FitButtonFont(resetBtn, 160)
    FitButtonFont(langBtn, 108)
    FitButtonFont(discordBtn, 182)

    local labels = {
        { cbCityOnly, s.cbCityOnly, s.cbCityOnlyTip },
        { cbAntiSpam, s.cbAntiSpam, s.cbAntiSpamTip },
        { cbPauseSpam, s.cbPauseSpam, s.cbPauseSpamTip },
        { cbMinimap, s.cbMinimap, s.cbMinimapTip },
    }

    for _, item in ipairs(labels) do
        local cb, text, tip = item[1], item[2], item[3]
        local fs = getglobal(cb:GetName() .. "Text")
        fs:SetText(text)
        ApplyFontSafe(fs, 12, "")
        cb.tooltipText = tip
    end
end

optionsPanel.refresh = function()
    if not FactionChatFilterDB then return end
    cbCityOnly:SetChecked(FactionChatFilterDB.cityOnly == true)
    cbAntiSpam:SetChecked(FactionChatFilterDB.antiSpamEnabled == true)
    cbPauseSpam:SetChecked(FactionChatFilterDB.pauseSpamInCombatOrInstance == true)
    cbMinimap:SetChecked(FactionChatFilterDB.showMinimap == true)
    ApplyLocaleToPanel()
    UpdateMinimapButton()
end

optionsPanel:SetScript("OnShow", function()
    optionsPanel.refresh()
end)

InterfaceOptions_AddCategory(optionsPanel)

-- ============================================================================
-- City Announcement (1.5s Debounce)
-- ============================================================================
local cityTimerFrame = CreateFrame("Frame")
local pendingCheckAt = 0
local DELAY_SECONDS = 1.5

local function RunCityCheckNow()
    if not isLoggedIn then return end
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
    elseif wasInNeutralCity then
        local leftCity = lastCityName or (GetZoneText() or "the city")
        wasInNeutralCity = false
        lastCityName = nil
        DEFAULT_CHAT_FRAME:AddMessage(string.format(s.cityExitMsg, leftCity))
    end
end

cityTimerFrame:SetScript("OnUpdate", function()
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

-- ============================================================================
-- Events & Slash Commands
-- ============================================================================
local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("ADDON_LOADED")
eventFrame:RegisterEvent("PLAYER_LOGIN")
eventFrame:RegisterEvent("ZONE_CHANGED_NEW_AREA")
eventFrame:RegisterEvent("ZONE_CHANGED")
eventFrame:RegisterEvent("ZONE_CHANGED_INDOORS")

eventFrame:SetScript("OnEvent", function(self, event, name)
    if event == "ADDON_LOADED" and name == addonName then
        EnsureValidDB()
        playerFaction = UnitFactionGroup("player")
        optionsPanel.refresh()
        self:UnregisterEvent("ADDON_LOADED")
    elseif event == "PLAYER_LOGIN" then
        isLoggedIn = true
        playerFaction = UnitFactionGroup("player")
        EnsureValidDB()
        UpdateMinimapButton()
        DEFAULT_CHAT_FRAME:AddMessage(GetStrings().loginMsg)
        CheckCityAnnouncement(true)
        self:UnregisterEvent("PLAYER_LOGIN")
    else
        CheckCityAnnouncement(false)
    end
end)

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
        OpenOptionsPanel()
    else
        DEFAULT_CHAT_FRAME:AddMessage(s.helpHeader)
        DEFAULT_CHAT_FRAME:AddMessage(s.helpOptions)
        DEFAULT_CHAT_FRAME:AddMessage(s.helpStats)
        DEFAULT_CHAT_FRAME:AddMessage(s.helpDebug)
    end
end

-- Lightweight test hook for external / Lua harness checks
FactionChatFilterAPI = {
    version = SCHEMA_VERSION,
    normalize = NormalizeMessage,
    buildSpamKey = BuildSpamKey,
    isOppositeFactionMessage = IsOppositeFactionMessage,
    resetCountersAndCache = ResetCountersAndCache,
    discordUrl = DISCORD_URL,
}