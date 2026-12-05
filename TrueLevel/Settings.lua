-- SPDX-FileCopyrightText: 2026 Smörgås
-- SPDX-License-Identifier: GPL-3.0-only

local _, addon = ...
local window
local rows = {}
local precisionButtons = {}
local displayButtons = {}
local displayModes = { "Level", "Percent" }
local levelUpRows = {}
local badgeHeading, experienceHeading, levelUpHeading
local displayLabel, precisionLabel, sizeLabel
local totalXPText
local experienceBar, experienceLabel, minimapButton, settingsHint, status
local automaticSize, automaticLabel, sizeSlider, sizeValue
local segmentMarks, segmentLabel
local levelUpReset
local bannerColorLabel, bannerColorButton, bannerSwatch
local bannerSizeLabel, bannerSizeSlider, bannerSizeValue

local explanations = {
    raw = {
        "Your earned XP divided by the total XP needed for level 60, shown on a 1–60 scale. Ignores increasing XP rewards.",
    },
    reward = {
        "Adjusts your level based on how much XP monsters and quests reward at each level.",
        "For example, reaching regular level 42 puts you at about TrueLevel 30.6, or 50% of the way to level 60.",
    },
}

local function CreateLabel(parent, text, font)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    if font then
        label:SetFontObject(font)
    end
    label:SetText(text)
    return label
end

local function CreateRadio(parent, label, onClick)
    local button = CreateFrame("CheckButton", nil, parent, "UIRadioButtonTemplate")
    button.text:SetText(label)
    button:SetHitRectInsets(0, -button.text:GetStringWidth() - 5, 0, 0)
    button:SetScript("OnClick", onClick)
    return button
end

local function CreateCheckbox(parent, label, onChange)
    local button = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    local gap = 6
    button:SetSize(22, 22)
    button:SetPoint("LEFT", label, "RIGHT", gap, 0)
    button.Text:Hide()
    button:SetHitRectInsets(-label:GetStringWidth() - gap, 0, 0, 0)
    button:SetScript("OnClick", function(self) onChange(self:GetChecked()) end)
    return button
end

local function SetControlTextEnabled(label, enabled)
    if enabled then
        label:SetTextColor(label:GetFontObject():GetTextColor())
    else
        label:SetTextColor(0.6, 0.6, 0.6)
    end
end

local function SetButtonEnabled(button, enabled)
    button:SetEnabled(enabled)
    button:SetAlpha(enabled and 1 or 0.55)
end

local function RefreshCheckButton(button, label, checked, enabled)
    button:SetChecked(checked)
    SetButtonEnabled(button, enabled)
    SetControlTextEnabled(label, enabled)
end

local function CreateSizeSlider(range, width, onChange)
    local slider = CreateFrame("Slider", nil, window, "UISliderTemplate")
    slider:SetSize(width, 16)
    slider:SetMinMaxValues(range.min, range.max)
    slider:SetValueStep(range.step)
    slider:SetObeyStepOnDrag(true)
    slider:SetScript("OnValueChanged", function(_, value) onChange(value) end)
    return slider
end

local function RefreshSizeSlider(slider, readout, percent, enabled)
    slider:SetEnabled(enabled)
    slider:SetAlpha(enabled and 1 or 0.45)
    slider:GetThumbTexture():SetDesaturated(not enabled)
    SetControlTextEnabled(readout, enabled)
    if slider:GetValue() ~= percent then
        slider:SetValue(percent)
    end
    readout:SetText(percent .. "%")
end

local function OpenBannerColorPicker()
    local picker = ColorPickerFrame
    if addon.settings.method == "actual" or not picker then
        return
    end
    local color = addon.settings.bannerColor
    picker:SetupColorPickerAndShow({
        r = color.r, g = color.g, b = color.b,
        swatchFunc = function() addon.SetBannerColor(picker:GetColorRGB()) end,
        cancelFunc = function(previous) addon.SetBannerColor(previous.r, previous.g, previous.b) end,
    })
end

local function CreateInfoIcon(anchor, title, lines)
    local icon = CreateFrame("Button", nil, window)
    icon:SetSize(14, 14)
    icon:SetPoint("LEFT", anchor, "RIGHT", 4, 0)
    icon:EnableMouse(true)
    local mark = icon:CreateTexture(nil, "ARTWORK")
    mark:SetAllPoints()
    mark:SetTexture("Interface\\AddOns\\TrueLevel\\InfoIcon.tga")
    icon:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetText(title)
        for index, line in ipairs(lines) do
            if index > 1 then
                GameTooltip:AddLine(" ")
            end
            GameTooltip:AddLine(line, 1, 1, 1, true)
        end
        GameTooltip:Show()
    end)
    icon:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    end)
end

local function CreateWindow()
    local width = 455
    window = CreateFrame("Frame", "TrueLevelSettingsFrame", UIParent, "BasicFrameTemplateWithInset")
    window:SetSize(width, 738)
    window:SetPoint("CENTER")
    window:SetFrameStrata("DIALOG")
    window:SetMovable(true)
    window:SetClampedToScreen(true)
    window:EnableMouse(true)
    window:Hide()
    window.TitleText:SetText("TrueLevel")
    UISpecialFrames[#UISpecialFrames + 1] = "TrueLevelSettingsFrame"

    local titleBar = CreateFrame("Frame", nil, window)
    titleBar:SetPoint("TOPLEFT", 6, -2)
    titleBar:SetPoint("TOPRIGHT", -28, -2)
    titleBar:SetHeight(22)
    titleBar:EnableMouse(true)
    titleBar:RegisterForDrag("LeftButton")
    titleBar:SetScript("OnDragStart", function() window:StartMoving() end)
    titleBar:SetScript("OnDragStop", function() window:StopMovingOrSizing() end)
    window:SetScript("OnHide", function()
        window:StopMovingOrSizing()
        addon.SetBannerSizePreview(false)
    end)

    local left = 23
    local methodHeader = CreateLabel(window, "Active method")
    methodHeader:SetPoint("TOPLEFT", left, -46)

    local settingFont, lastMethodRadio
    for index, method in ipairs(addon.methods) do
        local offset = -75 - (index - 1) * 25
        local radio = CreateRadio(window, method.label, function()
            addon.SetMethod(method.key)
        end)
        radio:SetPoint("LEFT", window, "TOPLEFT", 22, offset)
        lastMethodRadio = radio
        if explanations[method.key] then
            CreateInfoIcon(radio.text, method.label, explanations[method.key])
        end

        settingFont = settingFont or radio.text:GetFontObject()
        local value = CreateLabel(window, "", settingFont)
        value:SetPoint("RIGHT", window, "TOPRIGHT", -128, offset)
        local progress = CreateLabel(window, "", settingFont)
        progress:SetPoint("RIGHT", window, "TOPRIGHT", -25, offset)
        rows[method.key] = { radio = radio, value = value, progress = progress }
    end

    local levelHeader = CreateLabel(window, "Level")
    levelHeader:SetPoint("TOPRIGHT", -128, -46)
    local progressHeader = CreateLabel(window, "Progress")
    progressHeader:SetPoint("TOPRIGHT", -25, -46)

    local statisticsHeading = CreateLabel(window, "Statistics")
    totalXPText = CreateLabel(window, "", settingFont)
    totalXPText:SetPoint("TOPLEFT", statisticsHeading, "BOTTOMLEFT", 0, -8)

    badgeHeading = CreateLabel(window, "Player frame level badge")

    local optionsOffset = 105
    local optionsLabelWidth = optionsOffset - 8
    displayLabel = CreateLabel(window, "Display as", settingFont)
    displayLabel:SetPoint("LEFT", badgeHeading, "TOPLEFT", 0, -26)
    displayLabel:SetWidth(optionsLabelWidth)
    displayLabel:SetJustifyH("LEFT")
    for index, name in ipairs(displayModes) do
        local mode = name:lower()
        local button = CreateRadio(window, name, function()
            addon.SetDisplayMode(mode)
        end)
        button:SetPoint("LEFT", displayLabel, "LEFT", optionsOffset + (index - 1) * 76, 0)
        displayButtons[mode] = button
    end

    precisionLabel = CreateLabel(window, "Decimal places", settingFont)
    precisionLabel:SetPoint("LEFT", badgeHeading, "TOPLEFT", 0, -51)
    precisionLabel:SetWidth(optionsLabelWidth)
    precisionLabel:SetJustifyH("LEFT")
    for precision = 0, 2 do
        local button = CreateRadio(window, tostring(precision), function()
            addon.SetPrecision(precision)
        end)
        button:SetPoint("LEFT", precisionLabel, "LEFT", optionsOffset + precision * 45, 0)
        precisionButtons[precision] = button
    end

    automaticLabel = CreateLabel(window, "Automatic font size", settingFont)
    automaticLabel:SetPoint("LEFT", badgeHeading, "TOPLEFT", 0, -76)
    automaticSize = CreateCheckbox(window, automaticLabel, addon.SetAutomaticTextSize)

    sizeLabel = CreateLabel(window, "Font size", settingFont)
    sizeLabel:SetPoint("LEFT", badgeHeading, "TOPLEFT", 0, -102)
    sizeSlider = CreateSizeSlider(addon.levelTextSize, 110, addon.SetTextSizePercent)
    sizeSlider:SetPoint("LEFT", sizeLabel, "LEFT", optionsOffset, 0)

    sizeValue = CreateLabel(window, "", settingFont)
    sizeValue:SetPoint("LEFT", sizeSlider, "RIGHT", 20, 0)

    experienceHeading = CreateLabel(window, "Experience bar")
    experienceLabel = CreateLabel(window, "Show TrueLevel progress", settingFont)
    experienceLabel:SetPoint("TOPLEFT", experienceHeading, "BOTTOMLEFT", 0, -9)
    experienceBar = CreateCheckbox(window, experienceLabel, addon.SetTrueLevelOnExperienceBar)
    segmentLabel = CreateLabel(window, "Show segment marks", settingFont)
    segmentLabel:SetPoint("TOPLEFT", experienceLabel, "BOTTOMLEFT", 0, -12)
    segmentMarks = CreateCheckbox(window, segmentLabel, addon.SetExperienceBarSegmentsShown)

    levelUpHeading = CreateLabel(window, "TrueLevel-up")
    CreateInfoIcon(levelUpHeading, "TrueLevel-up", {
        "Show the banner and play the level-up sound when you reach the next whole TrueLevel in the selected display mode.",
    })
    for index, name in ipairs(displayModes) do
        local mode = name:lower()
        local label = CreateLabel(window, "Show TrueLevel-up banner for " .. name, settingFont)
        label:SetPoint("LEFT", levelUpHeading, "TOPLEFT", 0, -24 - (index - 1) * 26)
        local checkbox = CreateCheckbox(window, label, function(enabled)
            addon.SetLevelUpCelebration(mode, enabled)
        end)
        local preview = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
        preview:SetSize(64, 22)
        preview:SetPoint("LEFT", checkbox, "RIGHT", 8, 0)
        preview:SetText("Preview")
        preview:SetScript("OnClick", function() addon.PreviewLevelUp(mode) end)
        levelUpRows[mode] = { checkbox = checkbox, label = label, preview = preview }
    end
    local appearanceOffset = -78
    bannerColorLabel = CreateLabel(window, "Banner color", settingFont)
    bannerColorLabel:SetPoint("LEFT", levelUpHeading, "TOPLEFT", 0, appearanceOffset)
    bannerColorButton = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    bannerColorButton:SetSize(60, 22)
    bannerColorButton:SetPoint("LEFT", bannerColorLabel, "RIGHT", 7, 0)
    bannerColorButton:SetText("Choose")
    bannerColorButton:SetScript("OnClick", OpenBannerColorPicker)
    bannerSwatch = window:CreateTexture(nil, "ARTWORK")
    bannerSwatch:SetSize(18, 14)
    bannerSwatch:SetPoint("LEFT", bannerColorButton, "RIGHT", 7, 0)

    bannerSizeLabel = CreateLabel(window, "Banner size", settingFont)
    bannerSizeLabel:SetPoint("LEFT", levelUpHeading, "TOPLEFT", 214 - left, appearanceOffset)
    bannerSizeSlider = CreateSizeSlider(addon.bannerSize, 96, addon.SetBannerSizePercent)
    bannerSizeSlider:SetPoint("LEFT", bannerSizeLabel, "RIGHT", 9, 0)
    bannerSizeSlider:SetScript("OnMouseDown", function(_, button)
        if button == "LeftButton" then addon.SetBannerSizePreview(true) end
    end)
    bannerSizeSlider:SetScript("OnMouseUp", function() addon.SetBannerSizePreview(false) end)
    bannerSizeValue = CreateLabel(window, "", settingFont)
    bannerSizeValue:SetPoint("LEFT", bannerSizeSlider, "RIGHT", 12, 0)

    levelUpReset = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    levelUpReset:SetText("Reset to default")
    local resetTextWidth = levelUpReset:GetFontString():GetUnboundedStringWidth()
    levelUpReset:SetSize(math.max(140, math.ceil(resetTextWidth) + 28), 24)
    levelUpReset:SetPoint("LEFT", levelUpHeading, "TOPLEFT", 0, appearanceOffset - 28)
    levelUpReset:SetScript("OnClick", addon.ResetBannerAppearance)

    local generalHeading = CreateLabel(window, "General")
    local minimapLabel = CreateLabel(window, "Show minimap button", settingFont)
    minimapLabel:SetPoint("TOPLEFT", generalHeading, "BOTTOMLEFT", 0, -9)
    minimapButton = CreateCheckbox(window, minimapLabel, addon.SetMinimapButtonShown)
    local hintLabel = CreateLabel(window, "Show settings reminder in chat", settingFont)
    hintLabel:SetPoint("TOPLEFT", minimapLabel, "BOTTOMLEFT", 0, -12)
    settingsHint = CreateCheckbox(window, hintLabel, addon.SetSettingsHintShown)

    local statusGap = 22
    status = CreateLabel(window, "", settingFont)
    status:SetPoint("TOPLEFT", hintLabel, "BOTTOMLEFT", 0, -statusGap)
    status:SetWidth(width - 2 * left)
    status:SetJustifyH("LEFT")
    status:SetJustifyV("TOP")

    local credit = CreateLabel(window, "Made by Smörgås", GameFontHighlightSmall)
    credit:SetPoint("BOTTOMRIGHT", -23, 16)
    credit:SetTextColor(0.65, 0.65, 0.65)

    -- Match the spacing below the Experience bar controls throughout the window.
    local segmentHeight = segmentLabel:GetStringHeight()
    local segmentOverhang = math.max(0, (segmentMarks:GetHeight() - segmentHeight) / 2)
    local experienceHeight = experienceHeading:GetStringHeight() + 9 + experienceLabel:GetStringHeight()
        + 12 + segmentHeight + segmentOverhang
    local sectionGap = math.max(0, 80 - experienceHeight)
    statisticsHeading:SetPoint("TOPLEFT", lastMethodRadio, "BOTTOMLEFT", 1, -sectionGap)
    badgeHeading:SetPoint("TOPLEFT", totalXPText, "BOTTOMLEFT", 0, -sectionGap)
    experienceHeading:SetPoint("TOPLEFT", sizeSlider, "BOTTOMLEFT", -optionsOffset, -sectionGap)
    levelUpHeading:SetPoint("TOPLEFT", segmentLabel, "BOTTOMLEFT", 0, -sectionGap - segmentOverhang)
    generalHeading:SetPoint("TOPLEFT", levelUpReset, "BOTTOMLEFT", 0, -sectionGap)

    for _, heading in ipairs({ methodHeader, levelHeader, progressHeader, statisticsHeading, badgeHeading,
        experienceHeading, levelUpHeading, generalHeading }) do
        local _, fontSize = heading:GetFont()
        heading:SetTextScale((fontSize + 1) / fontSize)
    end

    window:SetScript("OnShow", function(self)
        local top, lastLabelBottom = self:GetTop(), hintLabel:GetBottom()
        if top and lastLabelBottom then
            self:SetHeight(top - lastLabelBottom + statusGap + 61)
        end
    end)
end

function addon.RefreshSettings(actualLevel, progressByMethod, earnedXP, unavailableReason, frameStatus, sizePercent)
    if not window or not window:IsShown() then
        return
    end
    local settings = addon.settings
    local calculatedMethodSelected = settings.method ~= "actual"
    local methodPrecision = 2
    for key, row in pairs(rows) do
        local progress = progressByMethod[key]
        local levelText = progress and addon.FormatLevel(progress, methodPrecision)
        if key == "actual" and actualLevel then
            levelText = string.format("%d", actualLevel)
            progress = actualLevel / addon.maxLevel
        end
        row.radio:SetChecked(settings.method == key)
        row.value:SetText(levelText or "—")
        row.progress:SetText(progress and addon.FormatProgress(progress, methodPrecision) or "—")
    end
    local earnedText = earnedXP and string.format("%d", earnedXP) or "—"
    local totalText = addon.totalXP and string.format("%d", addon.totalXP) or "—"
    totalXPText:SetText(string.format("Total XP earned: %s/%s", earnedText, totalText))

    SetControlTextEnabled(badgeHeading, calculatedMethodSelected)
    SetControlTextEnabled(displayLabel, calculatedMethodSelected)
    SetControlTextEnabled(precisionLabel, calculatedMethodSelected)
    for mode, button in pairs(displayButtons) do
        RefreshCheckButton(button, button.text, settings.displayMode == mode, calculatedMethodSelected)
    end
    for precision, button in pairs(precisionButtons) do
        RefreshCheckButton(button, button.text, settings.precision == precision, calculatedMethodSelected)
    end
    RefreshCheckButton(automaticSize, automaticLabel, settings.autoTextSize, calculatedMethodSelected)
    local canResizeBadge = calculatedMethodSelected and not settings.autoTextSize
    SetControlTextEnabled(sizeLabel, canResizeBadge)
    RefreshSizeSlider(sizeSlider, sizeValue, sizePercent, canResizeBadge)

    SetControlTextEnabled(experienceHeading, calculatedMethodSelected)
    RefreshCheckButton(experienceBar, experienceLabel, settings.showTrueLevelOnExperienceBar, calculatedMethodSelected)
    RefreshCheckButton(segmentMarks, segmentLabel, settings.showExperienceBarSegments,
        calculatedMethodSelected and settings.showTrueLevelOnExperienceBar)

    SetControlTextEnabled(levelUpHeading, calculatedMethodSelected)
    local canPreview = progressByMethod[settings.method] ~= nil
    for mode, row in pairs(levelUpRows) do
        RefreshCheckButton(row.checkbox, row.label, settings.celebrateLevelUps[mode], calculatedMethodSelected)
        SetButtonEnabled(row.preview, canPreview)
    end
    SetButtonEnabled(levelUpReset, calculatedMethodSelected)
    local canChooseColor = calculatedMethodSelected and ColorPickerFrame ~= nil
    SetControlTextEnabled(bannerColorLabel, canChooseColor)
    SetButtonEnabled(bannerColorButton, canChooseColor)
    local color = settings.bannerColor
    bannerSwatch:SetColorTexture(color.r, color.g, color.b, canChooseColor and 1 or 0.55)
    SetControlTextEnabled(bannerSizeLabel, calculatedMethodSelected)
    RefreshSizeSlider(bannerSizeSlider, bannerSizeValue, settings.bannerSizePercent, calculatedMethodSelected)
    if not calculatedMethodSelected then
        addon.SetBannerSizePreview(false)
    end
    minimapButton:SetChecked(settings.showMinimapButton)
    settingsHint:SetChecked(settings.showSettingsHint)

    local detail = unavailableReason
    if frameStatus and detail then
        detail = detail .. " " .. frameStatus
    end
    status:SetText(detail or frameStatus or "")
end

function addon.ToggleSettings()
    if not window then
        CreateWindow()
    end
    if window:IsShown() then
        window:Hide()
    else
        window:Show()
        addon.Refresh()
    end
end
