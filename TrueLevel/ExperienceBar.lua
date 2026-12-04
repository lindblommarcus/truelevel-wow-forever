-- SPDX-FileCopyrightText: 2026 Smörgås
-- SPDX-License-Identifier: GPL-3.0-only

local _, addon = ...
local overlays = {}

local function UpdateSegments(overlay, container)
    local count = 0
    local pool = overlay.showSegments and container.HorizontalDividersPool
    if pool then
        -- Mirror Blizzard's active dividers so the marks follow each native layout.
        for nativeDivider in pool:EnumerateActive() do
            count = count + 1
            local mark = overlay.marks[count]
            if not mark then
                mark = overlay.surface:CreateTexture(nil, "OVERLAY", nil, -1)
                mark:SetAtlas("ui-hud-experiencebar-divider")
                overlay.marks[count] = mark
            end
            mark:ClearAllPoints()
            mark:SetAllPoints(nativeDivider)
            mark:Show()
        end
    end
    for index = count + 1, #overlay.marks do
        overlay.marks[index]:Hide()
    end
end

local function CreateOverlay(bar, container)
    local tick = bar.ExhaustionTick
    local surface = CreateFrame("StatusBar", nil, bar)
    surface:SetAllPoints(bar.StatusBar)
    surface:SetFrameStrata("MEDIUM")
    surface:SetFrameLevel(math.max(bar.StatusBar:GetFrameLevel(),
        bar.OverlayFrame:GetFrameLevel(), tick:GetFrameLevel()) + 1)
    surface:EnableMouse(false)
    surface:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    surface:SetStatusBarColor(0.52, 0.26, 0.76)
    surface:Hide()

    -- Cover the original fill without altering native XP, rested state or animation.
    local background = surface:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0.08, 0.055, 0.11, 1)
    local label = surface:CreateFontString(nil, "OVERLAY", "TextStatusBarText")
    label:SetPoint("CENTER", 0, 1)
    local overlay = { surface = surface, label = label, marks = {} }

    local nativeLabel = bar.OverlayFrame.Text
    local function SyncLabelVisibility()
        label:SetShown(nativeLabel:IsShown())
    end
    hooksecurefunc(bar, "UpdateTextVisibility", SyncLabelVisibility)
    SyncLabelVisibility()

    if type(container.UpdateDividers) == "function" then
        hooksecurefunc(container, "UpdateDividers", function()
            UpdateSegments(overlay, container)
        end)
    end

    hooksecurefunc(tick, "ExhaustionToolTipText", function()
        if not surface:IsVisible() then
            return
        end
        local tooltip = GetAppropriateTooltip()
        if tooltip:IsShown() then
            tooltip:AddLine("TrueLevel Active", 1, 0.82, 0)
        else
            tooltip:SetOwner(bar, "ANCHOR_CURSOR")
            tooltip:SetText("TrueLevel Active", 1, 0.82, 0)
        end
        tooltip:AddLine(overlay.range, 1, 1, 1)
        tooltip:AddLine(label:GetText(), 1, 1, 1)
        tooltip:Show()
    end)

    return overlay
end

function addon.RefreshExperienceBar(earnedXP, requiredXP, range)
    if not earnedXP then
        for _, overlay in pairs(overlays) do
            overlay.surface:Hide()
        end
        return
    end

    local text = string.format("XP: %d/%d", earnedXP, requiredXP)
    local manager = StatusTrackingBarManager
    local barTypes = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
    local experienceIndex = barTypes and barTypes.Experience
    local found, waitingForCombat
    if manager and manager.barContainers and experienceIndex then
        for _, container in ipairs(manager.barContainers) do
            local bar = container.bars and container.bars[experienceIndex]
            if bar and not bar:IsForbidden() and bar.StatusBar and bar.OverlayFrame
                and bar.OverlayFrame.Text and type(bar.UpdateTextVisibility) == "function"
                and bar.ExhaustionTick and type(bar.ExhaustionTick.ExhaustionToolTipText) == "function" then
                found = true
                local overlay = overlays[bar]
                if not overlay and not InCombatLockdown() then
                    overlay = CreateOverlay(bar, container)
                    overlays[bar] = overlay
                end
                if overlay then
                    local showSegments = addon.settings.showExperienceBarSegments
                    if overlay.showSegments ~= showSegments then
                        overlay.showSegments = showSegments
                        UpdateSegments(overlay, container)
                    end
                    overlay.range = range
                    overlay.surface:SetMinMaxValues(0, requiredXP)
                    overlay.surface:SetValue(earnedXP)
                    overlay.label:SetText(text)
                    overlay.surface:Show()
                elseif bar:IsVisible() then
                    waitingForCombat = true
                end
            end
        end
    end
    if not found then
        return "The Blizzard Experience Bar Is Unavailable."
    end
    if waitingForCombat then
        return "The Experience Bar Will Update After Combat."
    end
end
