-- SPDX-FileCopyrightText: 2026 Smörgås
-- SPDX-License-Identifier: GPL-3.0-only

local addonName, addon = ...

addon.levelTextSize = { min = 50, max = 120, step = 10, default = 100 }

local labels = {}
for _, method in ipairs(addon.methods) do
    labels[method.key] = method.label
end

local progressMessages = {
    ["invalid-level"] = "Waiting For Character Information.",
    ["invalid-xp"] = "Waiting For Character XP.",
    ["xp-mismatch"] = "This Character's XP Requirement Differs From The Bundled Forever Curve.",
    ["invalid-xp-table"] = "TrueLevel's XP Requirement Table Is Invalid.",
    ["invalid-reward-table"] = "Reward-Adjusted Level Is Unavailable Because Its Reward XP Data Is Invalid.",
}

function addon.IsNumber(value)
    return (not issecretvalue or not issecretvalue(value)) and addon.IsFiniteNumber(value)
end

local function NormalizeSize(percent, range)
    if not addon.IsNumber(percent) or percent < range.min or percent > range.max then
        return range.default
    end
    return range.min + range.step * math.floor((percent - range.min) / range.step + 0.5)
end

local function NormalizeBannerColor(saved)
    local color = {}
    for channel, default in pairs(addon.defaultBannerColor) do
        local value = type(saved) == "table" and saved[channel]
        color[channel] = addon.IsNumber(value) and value >= 0 and value <= 1 and value or default
    end
    return color
end

local function LoadBannerSize(saved)
    local range = addon.bannerSize
    local percent = NormalizeSize(saved.bannerSizePercent, range)
    local oldScale = saved.bannerSizeBaseScale
    if not addon.IsNumber(oldScale) or oldScale <= 0 then
        oldScale = 1
    end
    -- Older installs also saved 100% for players who left the slider at its default.
    if percent ~= range.default and oldScale ~= range.baseScale then
        local converted = percent * oldScale / range.baseScale
        return NormalizeSize(math.min(range.max, math.max(range.min, converted)), range)
    end
    return percent
end

local function LoadModeToggles(saved)
    if type(saved) == "table" then
        return { level = saved.level == true, percent = saved.percent == true }
    end
    local enabled = saved == true
    return { level = enabled, percent = enabled }
end

local function LoadSettings(saved)
    saved = type(saved) == "table" and saved or {}
    local precision = saved.precision
    if precision ~= 0 and precision ~= 1 and precision ~= 2 then
        precision = 0
    end
    local method = labels[saved.method] and saved.method or (saved.replace == true and "reward" or "actual")
    local lastCalculatedMethod = method ~= "actual" and method or saved.lastCalculatedMethod
    if lastCalculatedMethod ~= "raw" and lastCalculatedMethod ~= "reward" then
        lastCalculatedMethod = "reward"
    end
    return {
        method = saved.replace == false and "actual" or method,
        lastCalculatedMethod = lastCalculatedMethod,
        precision = precision,
        displayMode = saved.displayMode == "percent" and "percent" or "level",
        autoTextSize = saved.autoTextSize ~= false,
        textSizePercent = NormalizeSize(saved.textSizePercent, addon.levelTextSize),
        showMinimapButton = saved.showMinimapButton == true,
        showTrueLevelOnExperienceBar = saved.showTrueLevelOnExperienceBar == true,
        showExperienceBarSegments = saved.showExperienceBarSegments ~= false,
        celebrateLevelUps = LoadModeToggles(saved.celebrateLevelUps),
        bannerColor = NormalizeBannerColor(saved.bannerColor),
        bannerSizePercent = LoadBannerSize(saved),
        bannerSizeBaseScale = addon.bannerSize.baseScale,
        showSettingsHint = saved.showSettingsHint ~= false,
        lastAnnouncedVersion = saved.lastAnnouncedVersion,
    }
end

local function ReadCharacterProgress()
    local level = UnitLevel("player")
    if not addon.IsNumber(level) or level % 1 ~= 0 or level < 1 or level > addon.maxLevel then
        return nil
    end
    if level == addon.maxLevel then
        return level
    end
    local xp, requiredXP = UnitXP("player"), UnitXPMax("player")
    return level, addon.IsNumber(xp) and xp or nil, addon.IsNumber(requiredXP) and requiredXP or nil
end

local function HandleSlash(message)
    if message and message:find("%S") then
        print("Use /truelevel or /tl to open or close TrueLevel settings.")
        return
    end
    addon.ToggleSettings()
end

local function GetTextSizePercent(text)
    if not addon.settings.autoTextSize then
        return addon.settings.textSizePercent
    end
    if text then
        local _, digits = text:gsub("%d", "")
        if digits == 4 then
            return 60
        elseif digits == 3 then
            return 70
        end
    end
    return addon.levelTextSize.default
end

function addon.Refresh()
    local level, xp, requiredXP = ReadCharacterProgress()
    local progressByMethod, unavailableReason, earnedXP = addon.Calculate(level, xp, requiredXP)
    local settings = addon.settings
    local progress = progressByMethod[settings.method]
    addon.UpdateLevelUpCelebration(settings.method, progress, earnedXP, level)
    local showPercent = settings.displayMode == "percent"
    local badgeText
    if progress then
        badgeText = showPercent and addon.FormatProgress(progress, settings.precision):sub(1, -2)
            or addon.FormatLevel(progress, settings.precision)
    end
    local sizePercent = GetTextSizePercent(badgeText)
    local method = labels[settings.method]
    local frameStatus = addon.RefreshPlayerFrame(level, progress, method, badgeText, sizePercent)
    local barXP, barRequired, barLevel
    if settings.showTrueLevelOnExperienceBar then
        barXP, barRequired, barLevel = addon.GetExperienceProgress(settings.method, progress, earnedXP)
    end
    local range = barLevel and string.format("%s %d–%d", method, barLevel, barLevel + 1)
    local barStatus = addon.RefreshExperienceBar(barXP, barRequired, range)
    if barStatus then
        frameStatus = frameStatus and (frameStatus .. " " .. barStatus) or barStatus
    end
    addon.RefreshSettings(level, progressByMethod, earnedXP, progressMessages[unavailableReason], frameStatus, sizePercent)
end

local refreshQueued = false
function addon.QueueRefresh()
    if not refreshQueued then
        refreshQueued = true
        C_Timer.After(0, function()
            refreshQueued = false
            addon.Refresh()
        end)
    end
end

function addon.SetMethod(method)
    addon.settings.method = method
    if method ~= "actual" then
        addon.settings.lastCalculatedMethod = method
    end
    addon.Refresh()
end

function addon.SetPrecision(precision)
    if addon.settings.method ~= "actual" then
        addon.settings.precision = precision
        addon.Refresh()
    end
end

function addon.SetDisplayMode(mode)
    if addon.settings.method ~= "actual" then
        addon.settings.displayMode = mode
        addon.Refresh()
    end
end

function addon.SetMinimapButtonShown(enabled)
    addon.settings.showMinimapButton = enabled == true
    addon.UpdateMinimapButton()
    addon.Refresh()
end

function addon.SetTrueLevelOnExperienceBar(enabled)
    if addon.settings.method == "actual" then
        return
    end
    addon.settings.showTrueLevelOnExperienceBar = enabled == true
    addon.Refresh()
end

function addon.SetExperienceBarSegmentsShown(enabled)
    local settings = addon.settings
    if settings.method ~= "actual" and settings.showTrueLevelOnExperienceBar then
        settings.showExperienceBarSegments = enabled == true
        addon.Refresh()
    end
end

function addon.SetSettingsHintShown(enabled)
    addon.settings.showSettingsHint = enabled == true
    addon.Refresh()
end

function addon.SetLevelUpCelebration(mode, enabled)
    local settings = addon.settings
    if settings.method ~= "actual" and settings.celebrateLevelUps[mode] ~= nil then
        settings.celebrateLevelUps[mode] = enabled == true
        addon.Refresh()
    end
end

function addon.SetBannerColor(r, g, b)
    addon.settings.bannerColor = NormalizeBannerColor({ r = r, g = g, b = b })
    addon.Refresh()
end

function addon.SetBannerSizePercent(percent)
    local settings = addon.settings
    percent = NormalizeSize(percent, addon.bannerSize)
    if settings.method ~= "actual" and percent ~= settings.bannerSizePercent then
        settings.bannerSizePercent = percent
        addon.Refresh()
    end
end

function addon.ResetBannerAppearance()
    local settings = addon.settings
    if settings.method ~= "actual" then
        settings.bannerColor = NormalizeBannerColor()
        settings.bannerSizePercent = addon.bannerSize.default
        addon.Refresh()
    end
end

function addon.SetAutomaticTextSize(enabled)
    if addon.settings.method ~= "actual" then
        addon.settings.autoTextSize = enabled == true
        addon.Refresh()
    end
end

function addon.SetTextSizePercent(percent)
    local settings = addon.settings
    if settings.method == "actual" or settings.autoTextSize then
        return
    end
    percent = NormalizeSize(percent, addon.levelTextSize)
    if percent ~= settings.textSizePercent then
        settings.textSizePercent = percent
        addon.Refresh()
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:SetScript("OnEvent", function(self, event, unit)
    if event == "ADDON_LOADED" then
        if unit ~= addonName then
            return
        end
        TrueLevelDB = LoadSettings(TrueLevelDB)
        addon.settings = TrueLevelDB

        SLASH_TRUELEVEL1 = "/truelevel"
        SLASH_TRUELEVEL2 = "/tl"
        SlashCmdList.TRUELEVEL = HandleSlash
        self:UnregisterEvent("ADDON_LOADED")
        self:RegisterEvent("PLAYER_LOGIN")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("PLAYER_XP_UPDATE")
        self:RegisterEvent("PLAYER_LEVEL_CHANGED")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")
    elseif event == "PLAYER_LOGIN" then
        addon.UpdateMinimapButton()
        addon.InitializePlayerFrame()
        addon.Refresh()
        local version = C_AddOns.GetAddOnMetadata(addonName, "Version")
        if addon.settings.showSettingsHint and version and addon.settings.lastAnnouncedVersion ~= version then
            print("Use /truelevel or /tl to open TrueLevel settings.")
            addon.settings.lastAnnouncedVersion = version
        end
    elseif event == "PLAYER_XP_UPDATE" then
        if unit == "player" then
            addon.Refresh()
            addon.QueueRefresh()
        end
    else
        -- Blizzard's level and portrait updates can finish after the event.
        addon.QueueRefresh()
    end
end)
