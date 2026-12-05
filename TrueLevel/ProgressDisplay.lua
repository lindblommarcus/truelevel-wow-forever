-- SPDX-FileCopyrightText: 2026 Smörgås
-- SPDX-License-Identifier: GPL-3.0-only

local _, addon = ...

addon.methods = {
    { key = "actual", label = "Actual level" },
    { key = "raw", label = "Raw XP level" },
    { key = "reward", label = "Reward-adjusted level" },
}

local formats = { [0] = "%.0f", [1] = "%.1f", [2] = "%.2f" }

function addon.FormatLevel(progress, precision)
    return string.format(formats[precision], addon.LevelFromProgress(progress))
end

function addon.FormatProgress(progress, precision)
    return string.format(formats[precision], addon.PercentFromProgress(progress)) .. "%"
end
