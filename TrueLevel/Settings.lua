-- SPDX-License-Identifier: GPL-3.0-only

local addonName, addon = ...
local window
local rows = {}
local precisionButtons = {}
local displayButtons = {}
local displayModes = { "Level", "Percent" }
local levelUpHeading
local precisionLabel, sizeLabel
local totalXPText
local minimapButton, settingsHint, status
local automaticSize, automaticLabel, sizeSlider, sizeValue
local playerMenuToggle, playerMenuLabel
local badgeTooltipToggle, badgeTooltipLabel
local levelUpLabel, levelUpCheckbox, levelUpPreview, levelUpReset
local bannerColorLabel, bannerColorButton, bannerSwatch
local bannerSizeLabel, bannerSizeSlider, bannerSizeValue

local githubURL = "https://github.com/lindblommarcus/truelevel-wow-forever"
local rewardExplanation = {
    "Adjusts your level based on how much XP monsters and quests reward at each level. Each TrueLevel represents the same share of reward-adjusted progress.",
    "Reaching TrueLevel 30 puts you at about actual level 41.6, or about 50% of the way to level 60.",
    "Visit TrueLevel on GitHub for more details.",
}

local function CreateLabel(parent, text, font)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    if font then
        label:SetFontObject(font)
    end
    label:SetText(text)
    return label
end

local function CreateGitHubLinkDialog(parent, anchor, width)
    local dialog = CreateFrame("Frame", nil, parent, "BasicFrameTemplateWithInset")
    dialog:Hide()
    dialog:SetSize(width, 92)
    dialog:SetPoint("BOTTOMLEFT", anchor, "TOPLEFT", 0, 8)
    dialog:SetFrameLevel(parent:GetFrameLevel() + 10)
    dialog:EnableMouse(true)
    dialog.TitleText:SetText("GitHub")

    local instructions = CreateLabel(dialog, "Copy this link to open the README.", GameFontHighlightSmall)
    instructions:SetPoint("TOPLEFT", 16, -32)

    local link = CreateFrame("EditBox", nil, dialog, "InputBoxTemplate")
    link:SetSize(width - 40, 24)
    link:SetPoint("TOPLEFT", instructions, "BOTTOMLEFT", 4, -8)
    link:SetAutoFocus(false)
    link:SetScript("OnEscapePressed", function() dialog:Hide() end)
    link:SetScript("OnEnterPressed", function() dialog:Hide() end)
    dialog:SetScript("OnShow", function()
        link:SetText(githubURL)
        link:SetFocus()
        link:HighlightText()
    end)
    dialog:SetScript("OnHide", function() link:ClearFocus() end)
    parent:HookScript("OnHide", function() dialog:Hide() end)
    return dialog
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
    local settings = addon.settings
    local color = settings.bannerColor
    local function ApplyColor(r, g, b)
        if addon.settings == settings then
            addon.SetBannerColor(r, g, b)
        end
    end
    picker:SetupColorPickerAndShow({
        r = color.r, g = color.g, b = color.b,
        swatchFunc = function() ApplyColor(picker:GetColorRGB()) end,
        cancelFunc = function(previous) ApplyColor(previous.r, previous.g, previous.b) end,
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
        radio:SetPoint("LEFT", window, "TOPLEFT", left, offset)
        lastMethodRadio = radio
        if method.key == "reward" then
            CreateInfoIcon(radio.text, method.label, rewardExplanation)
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

    local displayHeading = CreateLabel(window, "Active progress type")
    for index, name in ipairs(displayModes) do
        local mode = name:lower()
        local button = CreateRadio(window, name, function()
            addon.SetDisplayMode(mode)
        end)
        button:SetPoint("LEFT", displayHeading, "TOPLEFT", (index - 1) * 76, -26)
        displayButtons[mode] = button
    end

    local badgeHeading = CreateLabel(window, "Player frame")

    precisionLabel = CreateLabel(window, "Level badge decimal places", settingFont)
    precisionLabel:SetPoint("LEFT", badgeHeading, "TOPLEFT", 0, -26)
    precisionLabel:SetJustifyH("LEFT")
    local optionsOffset = math.ceil(precisionLabel:GetStringWidth()) + 14
    for precision = 0, 2 do
        local button = CreateRadio(window, tostring(precision), function()
            addon.SetPrecision(precision)
        end)
        button:SetPoint("LEFT", precisionLabel, "LEFT", optionsOffset + precision * 45, 0)
        precisionButtons[precision] = button
    end

    automaticLabel = CreateLabel(window, "Automatic level badge font size", settingFont)
    automaticLabel:SetPoint("LEFT", badgeHeading, "TOPLEFT", 0, -51)
    automaticSize = CreateCheckbox(window, automaticLabel, addon.SetAutomaticTextSize)

    sizeLabel = CreateLabel(window, "Level badge font size", settingFont)
    sizeLabel:SetPoint("LEFT", badgeHeading, "TOPLEFT", 0, -77)
    sizeSlider = CreateSizeSlider(addon.levelTextSize, 110, addon.SetTextSizePercent)
    sizeSlider:SetPoint("LEFT", sizeLabel, "LEFT", optionsOffset, 0)

    sizeValue = CreateLabel(window, "", settingFont)
    sizeValue:SetPoint("LEFT", sizeSlider, "RIGHT", 20, 0)

    playerMenuLabel = CreateLabel(window, "Show level toggle in right-click menu", settingFont)
    playerMenuLabel:SetPoint("LEFT", badgeHeading, "TOPLEFT", 0, -103)
    playerMenuToggle = CreateCheckbox(window, playerMenuLabel, addon.SetPlayerMenuToggleShown)

    badgeTooltipLabel = CreateLabel(window, "Show information on level badge hover", settingFont)
    badgeTooltipLabel:SetPoint("LEFT", badgeHeading, "TOPLEFT", 0, -129)
    badgeTooltipToggle = CreateCheckbox(window, badgeTooltipLabel, addon.SetBadgeTooltipShown)

    levelUpHeading = CreateLabel(window, "TrueLevel-up")
    CreateInfoIcon(levelUpHeading, "TrueLevel-up", {
        "Show a banner and play the level-up sound when you reach a whole TrueLevel. The banner follows your progress display setting.",
    })
    levelUpLabel = CreateLabel(window, "Show TrueLevel-up banner", settingFont)
    levelUpLabel:SetPoint("LEFT", levelUpHeading, "TOPLEFT", 0, -24)
    levelUpCheckbox = CreateCheckbox(window, levelUpLabel, addon.SetLevelUpBannerShown)
    levelUpPreview = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    levelUpPreview:SetSize(64, 22)
    levelUpPreview:SetPoint("LEFT", levelUpCheckbox, "RIGHT", 8, 0)
    levelUpPreview:SetText("Preview")
    levelUpPreview:SetScript("OnClick", addon.PreviewLevelUp)

    local appearanceOffset = -52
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

    local levelCapNote = CreateLabel(window, "Level 60 uses Blizzard's level-up celebration only.", GameFontHighlightSmall)
    levelCapNote:SetPoint("TOPLEFT", levelUpReset, "BOTTOMLEFT", 0, -8)
    levelCapNote:SetTextColor(0.65, 0.65, 0.65)

    local generalHeading = CreateLabel(window, "General")
    local minimapLabel = CreateLabel(window, "Show minimap button", settingFont)
    minimapLabel:SetPoint("TOPLEFT", generalHeading, "BOTTOMLEFT", 0, -9)
    minimapButton = CreateCheckbox(window, minimapLabel, addon.SetMinimapButtonShown)
    local hintLabel = CreateLabel(window, "Show settings reminder in chat", settingFont)
    hintLabel:SetPoint("TOPLEFT", minimapLabel, "BOTTOMLEFT", 0, -12)
    settingsHint = CreateCheckbox(window, hintLabel, addon.SetSettingsHintShown)

    local statisticsHeading = CreateLabel(window, "Statistics")
    totalXPText = CreateLabel(window, "Total XP earned: —/—", settingFont)
    totalXPText:SetPoint("TOPLEFT", statisticsHeading, "BOTTOMLEFT", 0, -8)

    local statusGap = 22
    status = CreateLabel(window, "", settingFont)
    status:SetPoint("TOPLEFT", totalXPText, "BOTTOMLEFT", 0, -statusGap)
    status:SetWidth(width - 2 * left)
    status:SetJustifyH("LEFT")
    status:SetJustifyV("TOP")

    local resetAll = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    resetAll:SetText("Reset all settings")
    local resetAllTextWidth = resetAll:GetFontString():GetUnboundedStringWidth()
    resetAll:SetSize(math.max(140, math.ceil(resetAllTextWidth) + 28), 24)
    resetAll:SetPoint("BOTTOMLEFT", left, 12)
    resetAll:SetScript("OnClick", function()
        StaticPopup_ShowGenericConfirmation("Restore all TrueLevel settings to their defaults?", addon.ResetAllSettings)
    end)

    local github = CreateFrame("Button", nil, window, "UIPanelButtonTemplate")
    github:SetSize(72, 24)
    github:SetPoint("LEFT", resetAll, "RIGHT", 8, 0)
    github:SetText("GitHub")
    local githubDialog = CreateGitHubLinkDialog(window, resetAll, width - 2 * left)
    github:SetScript("OnClick", function() githubDialog:SetShown(not githubDialog:IsShown()) end)

    local credit = CreateLabel(window, "Made by Smörgås", GameFontHighlightSmall)
    credit:SetPoint("BOTTOMRIGHT", -23, 16)
    credit:SetTextColor(0.65, 0.65, 0.65)
    local version = C_AddOns.GetAddOnMetadata(addonName, "Version")
    if version then
        local versionText = CreateLabel(window, "Version: " .. version, GameFontHighlightSmall)
        versionText:SetPoint("BOTTOMRIGHT", credit, "TOPRIGHT", 0, 3)
        versionText:SetTextColor(0.65, 0.65, 0.65)
    end

    local sectionGap = 21
    local tooltipOverhang = math.max(0, (badgeTooltipToggle:GetHeight() - badgeTooltipLabel:GetStringHeight()) / 2)
    local hintOverhang = math.max(0, (settingsHint:GetHeight() - hintLabel:GetStringHeight()) / 2)
    displayHeading:SetPoint("TOPLEFT", lastMethodRadio, "BOTTOMLEFT", 0, -sectionGap)
    badgeHeading:SetPoint("TOPLEFT", displayButtons.level, "BOTTOMLEFT", 0, -sectionGap)
    levelUpHeading:SetPoint("TOPLEFT", badgeTooltipLabel, "BOTTOMLEFT", 0, -sectionGap - tooltipOverhang)
    generalHeading:SetPoint("TOPLEFT", levelCapNote, "BOTTOMLEFT", 0, -sectionGap)
    statisticsHeading:SetPoint("TOPLEFT", hintLabel, "BOTTOMLEFT", 0, -sectionGap - hintOverhang)

    for _, heading in ipairs({ methodHeader, levelHeader, progressHeader, displayHeading, badgeHeading, levelUpHeading,
        generalHeading, statisticsHeading }) do
        heading:SetJustifyH((heading == levelHeader or heading == progressHeader) and "RIGHT" or "LEFT")
        local _, fontSize = heading:GetFont()
        heading:SetTextScale((fontSize + 1) / fontSize)
    end

    window:SetScript("OnShow", function(self)
        local top, lastLabelBottom = self:GetTop(), totalXPText:GetBottom()
        if top and lastLabelBottom then
            self:SetHeight(top - lastLabelBottom + statusGap + 77)
        end
    end)
end

function addon.RefreshSettings(actualLevel, rewardProgress, earnedXP, unavailableReason, frameStatus, sizePercent)
    if not window or not window:IsShown() then
        return
    end
    local settings = addon.settings
    local calculatedMethodSelected = settings.method ~= "actual"
    local methodPrecision = 2
    for key, row in pairs(rows) do
        local progress, levelText
        if key == "actual" then
            levelText = actualLevel and string.format("%d", actualLevel)
            progress = actualLevel and actualLevel / addon.maxLevel
        else
            progress = rewardProgress
            levelText = progress and addon.FormatLevel(progress, methodPrecision)
        end
        row.radio:SetChecked(settings.method == key)
        row.value:SetText(levelText or "—")
        row.progress:SetText(progress and addon.FormatProgress(progress, methodPrecision) or "—")
    end
    local earnedText = earnedXP and string.format("%d", earnedXP) or "—"
    local totalText = addon.totalXP and string.format("%d", addon.totalXP) or "—"
    local earnedPercent = earnedXP and addon.totalXP and " - " .. addon.FormatProgress(earnedXP / addon.totalXP, 0) or ""
    totalXPText:SetText(string.format("Total XP earned: %s/%s%s", earnedText, totalText, earnedPercent))

    for mode, button in pairs(displayButtons) do
        button:SetChecked(settings.displayMode == mode)
    end
    SetControlTextEnabled(precisionLabel, calculatedMethodSelected)
    for precision, button in pairs(precisionButtons) do
        RefreshCheckButton(button, button.text, settings.precision == precision, calculatedMethodSelected)
    end
    RefreshCheckButton(automaticSize, automaticLabel, settings.autoTextSize, calculatedMethodSelected)
    local canResizeBadge = calculatedMethodSelected and not settings.autoTextSize
    SetControlTextEnabled(sizeLabel, canResizeBadge)
    RefreshSizeSlider(sizeSlider, sizeValue, sizePercent, canResizeBadge)
    RefreshCheckButton(playerMenuToggle, playerMenuLabel, settings.showPlayerMenuToggle, addon.playerMenuAvailable)
    badgeTooltipToggle:SetChecked(settings.showBadgeTooltip)

    SetControlTextEnabled(levelUpHeading, calculatedMethodSelected)
    RefreshCheckButton(levelUpCheckbox, levelUpLabel, settings.showLevelUpBanner, calculatedMethodSelected)
    SetButtonEnabled(levelUpPreview, calculatedMethodSelected and rewardProgress ~= nil)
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
