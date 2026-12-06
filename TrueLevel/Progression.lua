-- SPDX-License-Identifier: GPL-3.0-only

local _, addon = ...
local maxLevel = addon.maxLevel
local levelSpan = maxLevel - 1
local percentSpan = 100
local requiredXP = addon.requiredXP

function addon.IsFiniteNumber(value)
    return type(value) == "number" and value > -math.huge and value < math.huge
end

local IsFiniteNumber = addon.IsFiniteNumber

local function BuildCumulativeXP()
    if type(requiredXP) ~= "table" then
        return
    end
    local cumulativeXP = { [0] = 0.0 }
    for level = 1, levelSpan do
        local xp = requiredXP[level]
        if not IsFiniteNumber(xp) or xp <= 0 or xp % 1 ~= 0 then
            return
        end
        cumulativeXP[level] = cumulativeXP[level - 1] + xp
    end
    -- The raw milestone numerator must also fit in an exactly representable integer.
    if cumulativeXP[levelSpan] <= 2^53 / math.max(levelSpan, percentSpan) then
        return cumulativeXP
    end
end

local cumulativeXP = BuildCumulativeXP()
local totalXP = cumulativeXP and cumulativeXP[levelSpan]
addon.totalXP = totalXP

local function BuildRewardCurve()
    local questRewards = addon.referenceQuestXP
    local monsterXPAtLevel = addon.MonsterXPAtLevel
    if not totalXP or type(questRewards) ~= "table" or type(monsterXPAtLevel) ~= "function" then
        return
    end
    local killsPerLevel, questsPerLevel = {}, {}
    local cumulativeKills, cumulativeQuests = { [0] = 0 }, { [0] = 0 }
    for level = 1, levelSpan do
        local monsterXP = monsterXPAtLevel(level)
        local questXP = questRewards[level]
        if not IsFiniteNumber(monsterXP) or monsterXP <= 0 or not IsFiniteNumber(questXP) or questXP <= 0 then
            return
        end
        local xp = requiredXP[level]
        killsPerLevel[level] = xp / monsterXP
        questsPerLevel[level] = xp / questXP
        cumulativeKills[level] = cumulativeKills[level - 1] + killsPerLevel[level]
        cumulativeQuests[level] = cumulativeQuests[level - 1] + questsPerLevel[level]
        if not IsFiniteNumber(cumulativeKills[level]) or cumulativeKills[level] <= cumulativeKills[level - 1]
            or not IsFiniteNumber(cumulativeQuests[level]) or cumulativeQuests[level] <= cumulativeQuests[level - 1] then
            return
        end
    end

    return function(level, xp)
        local fraction = xp / requiredXP[level]
        local completedKills = cumulativeKills[level - 1] + fraction * killsPerLevel[level]
        local completedQuests = cumulativeQuests[level - 1] + fraction * questsPerLevel[level]
        -- Normalize each equivalent-count curve before giving them equal weight.
        local monsterProgress = completedKills / cumulativeKills[levelSpan]
        local questProgress = completedQuests / cumulativeQuests[levelSpan]
        return (monsterProgress + questProgress) / 2
    end
end

local RewardProgressAt = BuildRewardCurve()

function addon.ProgressAtLevel(level)
    return (level - 1) / levelSpan
end

local function BuildThresholds(intervals)
    if not totalXP then
        return {}
    end

    local raw = { [0] = 0, [intervals] = totalXP }
    for step = 1, intervals - 1 do
        raw[step] = math.ceil(step * totalXP / intervals)
    end
    if not RewardProgressAt then
        return { raw = raw }
    end

    local reward = { [0] = 0, [intervals] = totalXP }
    local actualLevel = 1
    for step = 1, intervals - 1 do
        local targetProgress = step / intervals
        while RewardProgressAt(actualLevel, requiredXP[actualLevel]) < targetProgress do
            actualLevel = actualLevel + 1
        end

        -- Find the first whole XP in this actual level that reaches the target.
        local low, high = 0, requiredXP[actualLevel]
        while low < high do
            local middle = math.floor((low + high) / 2)
            if RewardProgressAt(actualLevel, middle) < targetProgress then
                low = middle + 1
            else
                high = middle
            end
        end
        reward[step] = cumulativeXP[actualLevel - 1] + low
    end
    return { raw = raw, reward = reward }
end

local levelThresholds = BuildThresholds(levelSpan)
local percentThresholds = BuildThresholds(percentSpan)

function addon.Calculate(level, xp, liveRequiredXP)
    if not IsFiniteNumber(level) or level % 1 ~= 0 or level < 1 or level > maxLevel then
        return {}, "invalid-level"
    end
    if not totalXP then
        return {}, "invalid-xp-table"
    end

    local earnedXP, rawProgress
    if level == maxLevel then
        earnedXP, rawProgress = totalXP, 1
    elseif level == 1 and xp == 0 then
        earnedXP, rawProgress = 0, 0
    else
        if not IsFiniteNumber(xp) or not IsFiniteNumber(liveRequiredXP) or liveRequiredXP <= 0
            or xp < 0 or xp > liveRequiredXP then
            return {}, "invalid-xp"
        end
        if liveRequiredXP ~= requiredXP[level] then
            return {}, "xp-mismatch"
        end
        earnedXP = cumulativeXP[level - 1] + xp
        rawProgress = earnedXP / totalXP
    end

    if not RewardProgressAt then
        return { raw = rawProgress }, "invalid-reward-table", earnedXP
    end
    local rewardProgress = level == maxLevel and 1 or RewardProgressAt(level, xp)
    return { raw = rawProgress, reward = rewardProgress }, nil, earnedXP
end

local function WholeProgressUnits(progress, units)
    local whole = math.floor(progress * units)
    -- Check the cutoff in normalized space so multiplication cannot round across it.
    if progress < whole / units then
        return whole - 1
    elseif progress >= (whole + 1) / units then
        return whole + 1
    end
    return whole
end

function addon.GetLevelUnits(progress, scale)
    return scale + WholeProgressUnits(progress, levelSpan * scale)
end

function addon.GetPercentUnits(progress, scale)
    return WholeProgressUnits(progress, percentSpan * scale)
end

function addon.GetWholeLevel(progress)
    return addon.GetLevelUnits(progress, 1)
end

function addon.GetWholePercent(progress)
    return addon.GetPercentUnits(progress, 1)
end

function addon.GetExperienceProgress(method, progress, earnedXP, formatMode)
    local showPercent = formatMode == "percent"
    local thresholds = showPercent and percentThresholds or levelThresholds
    local boundaries = thresholds[method]
    if not boundaries or not progress or not earnedXP then
        return
    end
    local intervals = showPercent and percentSpan or levelSpan
    local step = math.min(WholeProgressUnits(progress, intervals), intervals - 1)
    local firstXP, nextXP = boundaries[step], boundaries[step + 1]
    if nextXP > firstXP then
        return earnedXP - firstXP, nextXP - firstXP, showPercent and step or step + 1
    end
end
