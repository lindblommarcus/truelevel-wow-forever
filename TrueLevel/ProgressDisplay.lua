-- SPDX-License-Identifier: GPL-3.0-only

local _, addon = ...

addon.methods = {
    { key = "reward", label = "Reward-adjusted level" },
    { key = "actual", label = "Actual level" },
    { key = "raw", label = "Raw XP level" },
}

local scales = { [0] = 1, [1] = 10, [2] = 100 }
local formats = { [0] = "%d", [1] = "%d.%d", [2] = "%d.%02d" }

local function FormatUnits(units, precision, scale)
    local whole = math.floor(units / scale)
    return string.format(formats[precision], whole, units % scale)
end

function addon.FormatLevel(progress, precision)
    local scale = scales[precision]
    return FormatUnits(addon.GetLevelUnits(progress, scale), precision, scale)
end

function addon.FormatProgress(progress, precision)
    local scale = scales[precision]
    return FormatUnits(addon.GetPercentUnits(progress, scale), precision, scale) .. "%"
end
