-- SPDX-License-Identifier: GPL-3.0-only

local _, addon = ...
local nativeBars = {}

local function IsWritable(region)
    return region and not (region.IsForbidden and region:IsForbidden())
        and not (region.IsProtected and region:IsProtected())
end

local function GetTrueLevelValues(state)
    local bar = state.bar
    if not state.method or not IsWritable(bar) or not IsWritable(bar.StatusBar)
        or (bar.IsCapped and bar:IsCapped()) then
        return
    end
    local xp, requiredXP, actualLevel = bar:GetLevelData()
    if not addon.IsNumber(actualLevel) then
        return
    end
    xp = addon.IsNumber(xp) and xp or nil
    requiredXP = addon.IsNumber(requiredXP) and requiredXP or nil
    local progress, _, earnedXP = addon.Calculate(actualLevel, xp, requiredXP)
    local shownXP, shownRequired, milestone =
        addon.GetExperienceProgress(state.method, progress[state.method], earnedXP, state.formatMode)
    return shownXP, shownRequired, milestone, actualLevel
end

local function UpdateRestedMarker(state)
    local bar = state.bar
    local tick, fill = bar.ExhaustionTick, bar.ExhaustionLevelFillBar
    if not state.method or not IsWritable(tick) or not IsWritable(fill) then
        return
    end
    local restedXP = GetXPExhaustion()
    if not addon.IsNumber(restedXP) or restedXP <= 0 or IsXPUserDisabled()
        or GameRulesUtil.IsPlayerAtEffectiveMaxLevel() then
        return
    end
    local xp, requiredXP = GetTrueLevelValues(state)
    if not xp then
        return
    end

    -- Rested XP uses the same units as TrueLevel's XP bar. Move the native pip and fill.
    local ratio = (xp + restedXP) / requiredXP
    local fraction = math.min(ratio, 1)
    local width = fraction * bar:GetWidth()
    local showFill = ratio <= 1 or ShouldRestedXpBarDisplayWhenOverflowing()
    tick:ClearAllPoints()
    tick:SetPoint("CENTER", bar, "LEFT", width, EXHAUSTION_TICK_OFFSET_Y or 0)
    tick:SetShown(not tick.hideAtBarEdge or (ratio >= 0.01 and ratio <= 0.99))
    fill:SetWidth(width)
    fill:SetTexCoord(0, fraction, 0, 1)
    fill:SetShown(showFill)
end

local function ObserveBar(bar)
    local state = { bar = bar }

    -- The stock update retains its artwork and animation level. Only the displayed XP changes.
    hooksecurefunc(bar, "Update", function(self)
        local xp, requiredXP, _, actualLevel = GetTrueLevelValues(state)
        if xp then
            self:SetBarValues(xp, 0, requiredXP, actualLevel, self:GetMaxLevel())
        end
    end)
    hooksecurefunc(bar, "UpdateCurrentText", function(self)
        local xp, requiredXP = GetTrueLevelValues(state)
        if xp and self.OverlayFrame and IsWritable(self.OverlayFrame.Text) then
            self:SetBarText(XP_STATUS_BAR_TEXT:format(xp, requiredXP))
        end
    end)

    local tick = bar.ExhaustionTick
    hooksecurefunc(tick, "UpdateTickPosition", function() UpdateRestedMarker(state) end)
    hooksecurefunc(tick, "ExhaustionToolTipText", function()
        local xp, requiredXP, milestone = GetTrueLevelValues(state)
        if not xp or not bar:IsVisible() then
            return
        end
        local tooltip = GetAppropriateTooltip()
        if tooltip:IsShown() then
            tooltip:AddLine("TrueLevel Active", 1, 0.82, 0)
        else
            tooltip:SetOwner(bar, "ANCHOR_CURSOR")
            tooltip:SetText("TrueLevel Active", 1, 0.82, 0)
        end
        local rangeFormat = state.formatMode == "percent" and "%s %d%%–%d%%" or "%s %d–%d"
        tooltip:AddLine(string.format(rangeFormat, state.label, milestone, milestone + 1), 1, 1, 1)
        tooltip:AddLine(XP_STATUS_BAR_TEXT:format(xp, requiredXP), 1, 1, 1)
        tooltip:Show()
    end)

    bar:HookScript("OnSizeChanged", function() UpdateRestedMarker(state) end)

    nativeBars[bar] = state
    return state
end

local function ApplyDisplay(state, method, label, formatMode)
    local bar = state.bar
    state.method, state.label, state.formatMode = method, label, formatMode
    if bar.StatusBar.Reset then
        bar.StatusBar:Reset()
    end
    bar:UpdateAll()
end

function addon.RefreshExperienceBar(label)
    local method = addon.settings.method
    if method == "actual" then
        method = nil
    end
    local formatMode = method and addon.settings.displayMode
    local manager = StatusTrackingBarManager
    local barTypes = StatusTrackingBarInfo and StatusTrackingBarInfo.BarsEnum
    local experienceIndex = barTypes and barTypes.Experience
    local found, waitingForCombat
    if manager and manager.barContainers and experienceIndex then
        for _, container in ipairs(manager.barContainers) do
            local bar = container.bars and container.bars[experienceIndex]
            local tick = bar and bar.ExhaustionTick
            if IsWritable(bar) and IsWritable(bar.StatusBar) and IsWritable(tick)
                and IsWritable(bar.ExhaustionLevelFillBar) and bar.OverlayFrame and IsWritable(bar.OverlayFrame.Text)
                and type(bar.GetLevelData) == "function" and type(bar.GetMaxLevel) == "function"
                and type(bar.SetBarValues) == "function" and type(bar.SetBarText) == "function"
                and type(bar.Update) == "function" and type(bar.UpdateAll) == "function"
                and type(bar.UpdateCurrentText) == "function"
                and type(tick.UpdateTickPosition) == "function" and type(tick.ExhaustionToolTipText) == "function" then
                found = true
                local state = nativeBars[bar]
                if method ~= (state and state.method) or formatMode ~= (state and state.formatMode) then
                    if InCombatLockdown() then
                        waitingForCombat = true
                    else
                        state = state or ObserveBar(bar)
                        ApplyDisplay(state, method, label, formatMode)
                    end
                end
            end
        end
    end
    if method and not found then
        return "The Blizzard Experience Bar Is Unavailable."
    end
    if waitingForCombat then
        return "The Experience Bar Will Update After Combat."
    end
end
