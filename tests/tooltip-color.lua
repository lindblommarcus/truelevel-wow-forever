-- SPDX-License-Identifier: GPL-3.0-only

local function NoOp() end
local function MakeLine()
    return {
        SetFontObject = function(self, font)
            if self.font ~= font then
                self.font = font
                self.color = { 1, 1, 1 }
            end
        end,
    }
end

local hovering, shown = false, false
local watch, tooltip
GameTooltipText = "Body font"
PlayerFrame = {
    unit = "player",
    IsForbidden = function() return false end,
    IsMouseMotionFocus = function() return hovering end,
}
local badge = { IsMouseOver = function() return hovering end }
local levelContainer = { LevelBackgroundCircle = badge }
PlayerLevelText = {
    IsForbidden = function() return false end,
    IsVisible = function() return true end,
    GetParent = function() return levelContainer end,
}

function CreateFrame(kind)
    if kind == "Frame" then
        watch = { SetScript = function(self, _, callback) self.update = callback end }
        return watch
    end
    assert(kind == "GameTooltip")
    tooltip = {
        TextLeft1 = MakeLine(),
        TextRight1 = MakeLine(),
        EnableMouse = NoOp, SetClampedToScreen = NoOp, SetOwner = NoOp,
        SetPoint = NoOp, ClearAllPoints = NoOp, ClearLines = NoOp,
        Show = function() shown = true end,
        Hide = function() shown = false end,
        IsShown = function() return shown end,
        AddDoubleLine = function(self, left, right, lr, lg, lb, rr, rg, rb)
            assert(left == "Actual Level" and right == "42")
            self.TextLeft1.color = { lr, lg, lb }
            self.TextRight1.color = { rr, rg, rb }
        end,
    }
    return tooltip
end

local addon = { settings = { method = "reward", showBadgeTooltip = true } }
assert(loadfile("TrueLevel/PlayerFrame.lua"))("TrueLevel", addon)
addon.RefreshPlayerFrameTooltip(42, 0.5)
assert(not tooltip)

for _ = 1, 2 do
    hovering = true
    watch:update(0.11)
    assert(shown and tooltip.TextLeft1.font == GameTooltipText)
    local labelColor = tooltip.TextLeft1.color
    assert(labelColor[1] == 1 and labelColor[2] == 0.82 and labelColor[3] == 0)
    local valueColor = tooltip.TextRight1.color
    assert(valueColor[1] == 1 and valueColor[2] == 1 and valueColor[3] == 1)
    hovering = false
    watch:update(0.11)
    assert(not shown)
end

print("PASS: body-size badge tooltip uses a yellow label and white value on first and later hovers")
