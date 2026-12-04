-- SPDX-FileCopyrightText: 2026 Smörgås
-- SPDX-License-Identifier: GPL-3.0-only

local _, addon = ...
local button

function addon.UpdateMinimapButton()
    local enabled = addon.settings.showMinimapButton
    if button then
        button:SetShown(enabled)
        if not enabled and GameTooltip:IsOwned(button) then
            GameTooltip:Hide()
        end
        return
    end
    if not enabled or not Minimap then
        return
    end

    -- Button collectors can reparent this ordinary minimap child.
    button = CreateFrame("Button", "TrueLevelMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetPoint("TOPLEFT", Minimap, "TOPLEFT", 12, -12)
    button:SetFrameLevel(Minimap:GetFrameLevel() + 5)
    button:RegisterForClicks("LeftButtonUp")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
    button.dataObject = { label = "TrueLevel" }

    local icon = button:CreateTexture(nil, "ARTWORK")
    icon:SetTexture("Interface\\Icons\\Trade_Engineering")
    icon:SetSize(18, 18)
    icon:SetPoint("CENTER", 0, 1)
    button.icon = icon

    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    border:SetSize(53, 53)
    border:SetPoint("TOPLEFT")

    button:SetScript("OnClick", addon.ToggleSettings)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_CURSOR")
        GameTooltip:SetText("TrueLevel")
        GameTooltip:AddLine("Click to open or close settings.", 1, 1, 1)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function(self)
        if GameTooltip:IsOwned(self) then
            GameTooltip:Hide()
        end
    end)
end
