-- SPDX-License-Identifier: GPL-3.0-only

local _, addon = ...

addon.bannerSize = { min = 70, max = 140, step = 5, default = 100, baseScale = 1.3 }
-- Blizzard's level-up title uses GameFont_Gigantic in Forever.
addon.defaultBannerColor = { r = 1, g = 0.82, b = 0 }

local bannerWidth, bannerHeight = 416, 108
local levelUpSound = 888
local banner, outline
local previewProgress
local lastMethod, lastEarnedXP, lastMilestone, lastActualLevel

local function GetBannerScale()
    return addon.bannerSize.baseScale * addon.settings.bannerSizePercent / 100
end

local function CreateBannerFrame()
    local frame = CreateFrame("Frame", nil, UIParent)
    frame:SetSize(bannerWidth, bannerHeight)
    frame:SetPoint("TOP", UIParent, "TOP", 0, -155)
    frame:SetFrameStrata("FULLSCREEN")
    frame:EnableMouse(false)
    frame:Hide()
    return frame
end

local function CreateBannerOutline()
    local frame = CreateBannerFrame()
    for _, edge in ipairs({ "TOP", "BOTTOM", "LEFT", "RIGHT" }) do
        local line = frame:CreateTexture(nil, "ARTWORK")
        line:SetColorTexture(1, 1, 1, 0.85)
        line:SetPoint(edge)
        if edge == "TOP" or edge == "BOTTOM" then
            line:SetSize(bannerWidth, 2)
        else
            line:SetSize(2, bannerHeight)
        end
    end
    frame:SetScript("OnUpdate", function(self)
        if IsMouseButtonDown("LeftButton") then
            local scale = GetBannerScale()
            if self:GetScale() ~= scale then
                self:SetScale(scale)
            end
        else
            self:Hide()
        end
    end)
    return frame
end

function addon.SetBannerSizePreview(shown)
    if shown and addon.settings.method ~= "actual" then
        outline = outline or CreateBannerOutline()
        outline:SetScale(GetBannerScale())
        outline:Show()
    elseif outline then
        outline:Hide()
    end
end

local function CreateBanner()
    local frame = CreateBannerFrame()

    local shadow = frame:CreateTexture(nil, "BACKGROUND")
    shadow:SetAtlas("levelup-shadow-upper")
    shadow:SetAllPoints()
    shadow:SetAlpha(0.8)

    frame.lines = {}
    for index = 1, 2 do
        local line = frame:CreateTexture(nil, "ARTWORK")
        line:SetAtlas("levelup-bar-white")
        line:SetSize(bannerWidth - 40, 5)
        frame.lines[index] = line
    end
    local topLine, bottomLine = frame.lines[1], frame.lines[2]
    local textPadding = 10
    topLine:SetPoint("TOP", frame, "TOP", 0, -6)

    frame.caption = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightLarge")
    frame.caption:SetPoint("TOP", topLine, "BOTTOM", 0, -textPadding)
    frame.caption:SetText("You've Reached")
    frame.title = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    frame.title:SetPoint("TOP", frame.caption, "BOTTOM", 0, -4)
    frame.title:SetTextScale(1.45)
    bottomLine:SetPoint("TOP", frame.title, "BOTTOM", 0, -textPadding)

    local animation = frame:CreateAnimationGroup()
    local appear = animation:CreateAnimation("Alpha")
    appear:SetFromAlpha(0)
    appear:SetToAlpha(1)
    appear:SetDuration(0.25)
    appear:SetEndDelay(3.5)
    appear:SetOrder(1)

    local fade = animation:CreateAnimation("Alpha")
    fade:SetFromAlpha(1)
    fade:SetToAlpha(0)
    fade:SetDuration(0.45)
    fade:SetOrder(2)
    animation:SetToFinalAlpha(true)
    animation:SetScript("OnFinished", function() frame:Hide() end)
    frame.animation = animation
    return frame
end

local function FormatMilestone(level)
    local settings = addon.settings
    if settings.displayMode == "percent" then
        return addon.FormatProgress(addon.ProgressAtLevel(level), settings.precision)
    end
    return ("TrueLevel %d"):format(level)
end

local function PlayCelebration(title, playDing)
    local color = addon.settings.bannerColor
    banner = banner or CreateBanner()
    banner:SetScale(GetBannerScale())
    banner.title:SetText(title)
    banner.title:SetTextColor(color.r, color.g, color.b)
    for _, line in ipairs(banner.lines) do
        line:SetVertexColor(color.r, color.g, color.b)
    end
    banner:SetAlpha(1)
    banner:Show()
    banner.animation:Restart()
    if playDing then
        PlaySound(levelUpSound, "SFX", true)
    end
end

function addon.PreviewLevelUp()
    if not previewProgress then
        return
    end
    if addon.settings.displayMode == "percent" then
        local nextPercent = math.min(addon.GetWholePercent(previewProgress) + 1, 100)
        PlayCelebration(("%d%%"):format(nextPercent), true)
    else
        local nextLevel = math.min(addon.GetWholeLevel(previewProgress) + 1, addon.maxLevel)
        PlayCelebration(FormatMilestone(nextLevel), true)
    end
end

function addon.UpdateLevelUpCelebration(method, progress, earnedXP, actualLevel)
    previewProgress = progress
    -- The XP update can reach full progress just before the actual level changes.
    if actualLevel == addon.maxLevel or progress == 1 then
        if lastMilestone ~= addon.maxLevel or lastActualLevel ~= actualLevel then
            if banner and banner:IsShown() then
                banner.animation:Stop()
                banner:Hide()
            end
            addon.SetBannerSizePreview(false)
        end
        lastMethod, lastEarnedXP, lastMilestone, lastActualLevel = method, earnedXP, addon.maxLevel, actualLevel
        return
    end
    if method ~= lastMethod then
        lastMethod = method
        lastEarnedXP, lastMilestone, lastActualLevel = nil, nil, nil
    end
    if not progress or not earnedXP then
        return
    end

    local milestone = addon.GetWholeLevel(progress)
    if lastEarnedXP and earnedXP < lastEarnedXP then
        return
    end
    local crossed = lastEarnedXP and earnedXP > lastEarnedXP and milestone > lastMilestone
    -- Let the game supply the ding when the character also gains an actual level.
    local playDing = actualLevel == lastActualLevel
    lastEarnedXP, lastMilestone, lastActualLevel = earnedXP, milestone, actualLevel
    if crossed and addon.settings.showLevelUpBanner then
        PlayCelebration(FormatMilestone(milestone), playDing)
    end
end
