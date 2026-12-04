-- SPDX-FileCopyrightText: 2026 Smörgås
-- SPDX-License-Identifier: GPL-3.0-only

local _, addon = ...
local maxLevel = addon.maxLevel
local requiredXP = addon.requiredXP
local prefixXP = { [0] = 0 }
local prefixKills, prefixQuests = { [0] = 0 }, { [0] = 0 }
local killsPerLevel, questsPerLevel = {}, {}

for level = 1, maxLevel - 1 do
    local required = requiredXP[level]
    -- Wowhead's same-level, solo, unmodified normal-mob reference.
    killsPerLevel[level] = required / (45 + 5 * level)
    questsPerLevel[level] = required / addon.referenceQuestXP[level]
    prefixXP[level] = prefixXP[level - 1] + required
    prefixKills[level] = prefixKills[level - 1] + killsPerLevel[level]
    prefixQuests[level] = prefixQuests[level - 1] + questsPerLevel[level]
end

local totalXP = prefixXP[maxLevel - 1]
addon.totalXP = totalXP
local totalKills = prefixKills[maxLevel - 1]
local totalQuests = prefixQuests[maxLevel - 1]

local function RewardLevelAt(level, xp)
    local fraction = xp / requiredXP[level]
    local completedKills = prefixKills[level - 1] + fraction * killsPerLevel[level]
    local completedQuests = prefixQuests[level - 1] + fraction * questsPerLevel[level]
    local monster = maxLevel * (completedKills / totalKills)
    local quest = maxLevel * (completedQuests / totalQuests)
    return (monster + quest) / 2
end

local thresholds = {
    raw = { [0] = 0, [maxLevel] = totalXP },
    reward = { [0] = 0, [maxLevel] = totalXP },
}

local actualLevel = 1
for targetLevel = 1, maxLevel - 1 do
    thresholds.raw[targetLevel] = math.ceil(targetLevel * totalXP / maxLevel)
    while RewardLevelAt(actualLevel, requiredXP[actualLevel]) < targetLevel do
        actualLevel = actualLevel + 1
    end

    -- Find the first whole XP in this actual level that reaches the target.
    local low, high = 0, requiredXP[actualLevel]
    while low < high do
        local middle = math.floor((low + high) / 2)
        if RewardLevelAt(actualLevel, middle) < targetLevel then
            low = middle + 1
        else
            high = middle
        end
    end
    thresholds.reward[targetLevel] = prefixXP[actualLevel - 1] + low
end

addon.methods = {
    { key = "actual", label = "Actual level" },
    { key = "raw", label = "Raw XP level" },
    { key = "reward", label = "Reward-adjusted level" },
}

function addon.IsNumber(value)
    if issecretvalue and issecretvalue(value) then
        return false
    end
    return type(value) == "number" and value > -math.huge and value < math.huge
end

local IsNumber = addon.IsNumber

function addon.Calculate(level, xp, liveRequiredXP)
    if not IsNumber(level) or level % 1 ~= 0 or level < 1 or level > maxLevel then
        return {}, "Waiting For Character Information."
    end
    local values = { actual = level }
    if level == maxLevel or (level == 1 and IsNumber(xp) and xp == 0) then
        local endpoint = level == maxLevel and maxLevel or 0
        values.raw, values.reward = endpoint, endpoint
        return values, nil, level == maxLevel and totalXP or 0
    end
    if not IsNumber(xp) or not IsNumber(liveRequiredXP) or liveRequiredXP <= 0
        or xp < 0 or xp > liveRequiredXP then
        return values, "Waiting For Character XP."
    end
    if liveRequiredXP ~= requiredXP[level] then
        return values, "This Character's XP Requirement Differs From The Bundled Forever Curve."
    end

    local earned = prefixXP[level - 1] + xp
    values.raw = maxLevel * earned / totalXP
    values.reward = RewardLevelAt(level, xp)
    return values, nil, earned
end

function addon.GetExperienceProgress(method, calculatedLevel, earnedXP)
    local boundaries = thresholds[method]
    if not boundaries or not calculatedLevel or not earnedXP then
        return
    end
    local current = math.min(math.floor(calculatedLevel), maxLevel - 1)
    local firstXP = boundaries[current]
    return earnedXP - firstXP, boundaries[current + 1] - firstXP, current
end

local formats = { [0] = "%.0f", [1] = "%.1f", [2] = "%.2f" }

function addon.FormatLevel(value, precision)
    return string.format(formats[precision], value)
end

function addon.FormatProgress(value, precision)
    return string.format(formats[precision], value / maxLevel * 100) .. "%"
end
