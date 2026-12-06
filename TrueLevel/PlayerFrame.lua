-- SPDX-License-Identifier: GPL-3.0-only

local _, addon = ...
local tooltip
local hoverWatch = CreateFrame("Frame")
local elapsedSinceCheck = 0
local originalText, originalScale
local displayed
local isReplacementShown = false

local function HideTooltip()
    if tooltip then
        tooltip:Hide()
    end
end

local function RefreshTooltip(force)
    local label = PlayerLevelText
    local frame = PlayerFrame
    if not displayed or not label or not frame or not label:IsVisible()
        or not frame:IsMouseMotionFocus() then
        HideTooltip()
        return
    end
    local badge = label:GetParent().LevelBackgroundCircle or label
    local isOver = badge:IsMouseOver()
    local text = label:GetText()
    if (issecretvalue and (issecretvalue(isOver) or issecretvalue(text)))
        or not isOver or text ~= displayed.text then
        HideTooltip()
        return
    end

    if tooltip:IsShown() and not force then
        return
    end
    tooltip:SetOwner(frame, "ANCHOR_NONE")
    tooltip:ClearAllPoints()
    tooltip:SetPoint("TOPLEFT", badge, "BOTTOMRIGHT", 6, -4)
    tooltip:ClearLines()
    tooltip:SetText("TrueLevel")
    tooltip:AddDoubleLine("Actual Level", tostring(displayed.level), 1, 0.82, 0, 1, 1, 1)
    tooltip:AddDoubleLine("Calculated Level", displayed.calculatedLevel, 1, 0.82, 0, 1, 1, 1)
    tooltip:AddDoubleLine("Progression", displayed.percent, 1, 0.82, 0, 1, 1, 1)
    tooltip:AddDoubleLine("Method", displayed.method, 1, 0.82, 0, 1, 1, 1)
    tooltip:Show()
end

local function CheckHover(_, elapsed)
    elapsedSinceCheck = elapsedSinceCheck + elapsed
    if elapsedSinceCheck < 0.10 then
        return
    end
    elapsedSinceCheck = 0
    RefreshTooltip()
end

local function SetFittedText(label, text, sizePercent)
    if not originalScale then
        label:SetText(text)
        return
    end
    label:SetTextScale(originalScale)
    label:SetText(text)
    local scale = originalScale
    local badge = label:GetParent().LevelBackgroundCircle
    if badge and #text > 2 and label.GetUnboundedStringWidth then
        local width = label:GetUnboundedStringWidth()
        local badgeWidth = badge:GetWidth()
        if addon.IsNumber(width) and addon.IsNumber(badgeWidth) then
            local available = badgeWidth - 2
            if available > 0 and width > available then
                scale = originalScale * available / width
            end
        end
    end
    -- Apply the slider after fitting so longer values respond to every step.
    scale = scale * (sizePercent / 100)
    if scale ~= originalScale then
        label:SetTextScale(scale)
    end
end

function addon.RefreshPlayerFrame(level, progress, method, text, sizePercent)
    local settings = addon.settings
    local wantsCalculatedLevel = settings.method ~= "actual"
    local frame, label = PlayerFrame, PlayerLevelText
    if not frame or not label or frame:IsForbidden() or label:IsForbidden() then
        if wantsCalculatedLevel then
            return "The Blizzard Player Frame Level Indicator Is Unavailable."
        end
        return
    end

    if not wantsCalculatedLevel or frame.unit ~= "player" then
        text = nil
    end

    -- Defer writes to the native region during lockdown.
    if InCombatLockdown() then
        if (text ~= nil) ~= isReplacementShown or (text and (not displayed
            or displayed.progress ~= progress or displayed.method ~= method or displayed.text ~= text
            or displayed.precision ~= settings.precision or displayed.level ~= level
            or displayed.sizePercent ~= sizePercent)) then
            return "The Player Frame Will Update After Combat."
        end
        return
    end

    local liveText = label:GetText()
    if issecretvalue and issecretvalue(liveText) then
        if wantsCalculatedLevel then
            return "The Blizzard Player Frame Level Text Is Restricted."
        end
        return
    end

    if not text then
        if isReplacementShown then
            if displayed and liveText == displayed.text then
                label:SetText(originalText)
            end
            if originalScale then
                label:SetTextScale(originalScale)
            end
            hoverWatch:SetScript("OnUpdate", nil)
            HideTooltip()
            originalText, originalScale, displayed = nil, nil, nil
            isReplacementShown = false
        end
        return
    end

    if not isReplacementShown and label.GetTextScale and label.SetTextScale then
        local scale = label:GetTextScale()
        originalScale = addon.IsNumber(scale) and scale or nil
    end
    if not displayed or liveText ~= displayed.text then
        originalText = liveText
    end
    if not displayed or liveText ~= text or displayed.sizePercent ~= sizePercent then
        SetFittedText(label, text, sizePercent)
    end

    local showPercent = settings.displayMode == "percent"
    displayed = {
        level = level,
        progress = progress,
        method = method,
        precision = settings.precision,
        sizePercent = sizePercent,
        text = text,
        calculatedLevel = showPercent and addon.FormatLevel(progress, settings.precision) or text,
        percent = addon.FormatProgress(progress, settings.precision),
    }
    if not isReplacementShown then
        if not tooltip then
            tooltip = CreateFrame("GameTooltip", "TrueLevelPlayerTooltip", UIParent, "GameTooltipTemplate")
            tooltip:EnableMouse(false)
            tooltip:SetClampedToScreen(true)
        end
        hoverWatch:SetScript("OnUpdate", CheckHover)
    end
    isReplacementShown = true
    RefreshTooltip(true)
end

function addon.InitializePlayerFrame()
    if type(PlayerFrame_UpdateLevel) == "function" then
        hooksecurefunc("PlayerFrame_UpdateLevel", function()
            if UnitExists("player") then
                -- Blizzard has just written the regular level, even if its text matches ours.
                displayed = nil
                HideTooltip()
                if addon.settings.method ~= "actual" or isReplacementShown then
                    addon.QueueRefresh()
                end
            end
        end)
    end

    addon.playerMenuAvailable = type(Menu) == "table" and type(Menu.ModifyMenu) == "function"
    if addon.playerMenuAvailable then
        Menu.ModifyMenu("MENU_UNIT_SELF", function(_, rootDescription, contextData)
            local settings = addon.settings
            if settings.showPlayerMenuToggle and contextData and contextData.fromPlayerFrame
                and contextData.unit == "player" then
                local showActual = settings.method ~= "actual"
                local label = showActual and "Show Regular Level" or "Show TrueLevel"
                local method = showActual and "actual" or settings.lastCalculatedMethod
                rootDescription:CreateButton(label, function()
                    addon.SetMethod(method)
                end)
            end
        end)
    end
end
