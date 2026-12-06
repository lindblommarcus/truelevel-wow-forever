-- SPDX-License-Identifier: GPL-3.0-only

local function LoadModel(changeData)
    local model = {}
    for _, name in ipairs({ "Data.lua", "QuestExperience.lua", "Progression.lua", "ProgressDisplay.lua" }) do
        if name == "Progression.lua" and changeData then
            changeData(model)
        end
        assert(loadfile("TrueLevel/" .. name))("TrueLevel", model)
    end
    return model
end

local function Emit(kind, ...)
    local fields = { kind }
    for index = 1, select("#", ...) do
        local value = select(index, ...)
        fields[#fields + 1] = type(value) == "number" and string.format("%.17g", value) or value
    end
    print(table.concat(fields, "\t"))
end

local model = LoadModel()
local scaled = LoadModel(function(data)
    local monsterXP = data.MonsterXPAtLevel
    data.MonsterXPAtLevel = function(level) return monsterXP(level) * 7 end
    for level = 1, 59 do data.referenceQuestXP[level] = data.referenceQuestXP[level] * 13 end
end)
local proportional = LoadModel(function(data)
    for level = 1, 59 do data.referenceQuestXP[level] = 8 * data.MonsterXPAtLevel(level) end
end)
local monstersAsQuests = LoadModel(function(data)
    for level = 1, 59 do data.referenceQuestXP[level] = data.MonsterXPAtLevel(level) end
end)

local function Close(left, right)
    return math.abs(left - right) <= 2e-15
end

local function CheckLiveInput()
    local badLevel, levelReason = model.Calculate(12.5, 0, 8800)
    assert(next(badLevel) == nil and levelReason == "invalid-level")
    local noXP, xpReason = model.Calculate(12, nil, 10100)
    assert(next(noXP) == nil and xpReason == "invalid-xp")
    assert(select(2, model.Calculate(12, 0/0, 10100)) == "invalid-xp")
    assert(select(2, model.Calculate(12, -1, 10100)) == "invalid-xp")
    assert(select(2, model.Calculate(12, 10101, 10100)) == "invalid-xp")
    assert(select(2, model.Calculate(12, 0, 10101)) == "xp-mismatch")
    assert(model.Calculate(1, 0).reward == 0 and model.Calculate(60).reward == 1)
end

local function CheckInvalidReferences()
    local function invalidReward(data)
        local result, reason, earned = data.Calculate(12, 40, 10100)
        assert(result.raw == model.Calculate(12, 40, 10100).raw and result.reward == nil)
        assert(reason == "invalid-reward-table" and earned == 44040)
        assert(data.GetExperienceProgress("reward", 0.1, earned) == nil)
        assert(data.Calculate(1, 0).raw == 0 and data.Calculate(60).raw == 1)
    end
    invalidReward(LoadModel(function(data) data.referenceQuestXP = nil end))
    for _, invalid in ipairs({ 0, -1, 0/0, math.huge, 1e-310, "100" }) do
        invalidReward(LoadModel(function(data) data.referenceQuestXP[12] = invalid end))
    end
    invalidReward(LoadModel(function(data) data.referenceQuestXP[12] = nil end))
    invalidReward(LoadModel(function(data) data.MonsterXPAtLevel = function() return 0 end end))
    local unusualValid = LoadModel(function(data) data.referenceQuestXP[12] = 40.5 end)
    local result, reason = unusualValid.Calculate(12, 40, 10100)
    assert(not reason and result.reward > 0 and result.reward < 1)

    local function invalidXP(data)
        local result, reason, earned = data.Calculate(12, 40, 10100)
        assert(next(result) == nil and reason == "invalid-xp-table" and earned == nil)
        assert(data.totalXP == nil and data.GetExperienceProgress("raw", 0.1, 40) == nil)
    end
    invalidXP(LoadModel(function(data) data.requiredXP = nil end))
    invalidXP(LoadModel(function(data) data.requiredXP[1] = nil end))
    for _, invalid in ipairs({ 0, -1, 0/0, math.huge, 0.5, 2^53, "400" }) do
        invalidXP(LoadModel(function(data) data.requiredXP[1] = invalid end))
    end
end

local function AtEarnedXP(earnedXP)
    local level = 1
    while level < 60 and earnedXP >= model.requiredXP[level] do
        earnedXP = earnedXP - model.requiredXP[level]
        level = level + 1
    end
    return model.Calculate(level, earnedXP, model.requiredXP[level])
end

CheckLiveInput()
CheckInvalidReferences()
Emit("total", model.totalXP)

for level = 1, 59 do
    Emit("dataset", level, model.requiredXP[level], model.MonsterXPAtLevel(level), model.referenceQuestXP[level])
end

local function ReportSample(level, xp, cap)
    local result, reason, earned = model.Calculate(level, xp, cap)
    assert(not reason)
    local scaledResult = scaled.Calculate(level, xp, cap)
    assert(Close(result.reward, scaledResult.reward))
    assert(Close(proportional.Calculate(level, xp, cap).reward, monstersAsQuests.Calculate(level, xp, cap).reward))
    local readouts = {}
    for precision = 0, 2 do
        readouts[#readouts + 1] = model.FormatLevel(result.raw, precision)
        readouts[#readouts + 1] = model.FormatProgress(result.raw, precision)
        readouts[#readouts + 1] = model.FormatLevel(result.reward, precision)
        readouts[#readouts + 1] = model.FormatProgress(result.reward, precision)
    end
    Emit("sample", level, xp, earned, result.raw, result.reward, (table.unpack or unpack)(readouts))
end

for level = 1, 59 do
    local cap = model.requiredXP[level]
    for _, xp in ipairs({ 0, 0.5, 1, math.floor(cap * 0.37), cap / 2, cap - 1, cap }) do
        ReportSample(level, xp, cap)
    end
end
ReportSample(60, 0)
assert(model.FormatLevel(0.5, 2) == "30.50" and model.FormatProgress(0.5, 2) == "50.00%")
assert(model.FormatLevel((5.51 - 1) / 59, 0) == "5")
assert(model.FormatLevel((5.45 - 1) / 59, 1) == "5.4")
assert(model.FormatLevel((5.5 - 1) / 59, 1) == "5.5")

local function CheckDisplayCutoffs(format, range, start, suffix)
    for precision = 0, 2 do
        local scale = 10^precision
        local decimalFormat = "%." .. precision .. "f"
        for units = 1, range * scale do
            local cutoff = units / (range * scale)
            local at = string.format(decimalFormat, start + units / scale) .. suffix
            local below = string.format(decimalFormat, start + (units - 1) / scale) .. suffix
            assert(format(cutoff, precision) == at)
            assert(format(cutoff - 1e-12, precision) == below)
        end
    end
end
CheckDisplayCutoffs(model.FormatLevel, 59, 1, "")
CheckDisplayCutoffs(model.FormatProgress, 100, 0, "%")

for level = 2, 60 do
    local boundary = (level - 1) / 59
    assert(model.GetWholeLevel(boundary) == level)
    assert(model.GetWholeLevel(boundary - 1e-12) == level - 1)
end
for percent = 1, 100 do
    local boundary = percent / 100
    assert(model.GetWholePercent(boundary) == percent)
    assert(model.GetWholePercent(boundary - 1e-12) == percent - 1)
end

for _, range in ipairs({ { "level", 1, 60 }, { "percent", 0, 100 } }) do
    local formatMode, first, last = range[1], range[2], range[3]
    for _, method in ipairs({ "raw", "reward" }) do
        local threshold = 0
        for step = first, last - 1 do
            local at = AtEarnedXP(threshold)
            local xpInBar, required, milestone = model.GetExperienceProgress(method, at[method], threshold, formatMode)
            assert(xpInBar == 0 and milestone == step and required > 0)
            Emit("milestone", formatMode, method, milestone, threshold, required)
            threshold = threshold + required
            local before = AtEarnedXP(threshold - 1)
            local beforeXP, beforeRequired, beforeMilestone =
                model.GetExperienceProgress(method, before[method], threshold - 1, formatMode)
            assert(beforeXP == required - 1 and beforeRequired == required and beforeMilestone == step)
        end
        assert(threshold == model.totalXP)
        local at = AtEarnedXP(threshold)
        local xpInBar, required, milestone = model.GetExperienceProgress(method, at[method], threshold, formatMode)
        assert(xpInBar == required and milestone == last - 1)
        Emit("milestone", formatMode, method, last, threshold, 0)
    end
end

-- Check the actual Lua implementation at every distinct whole-XP state.
local previousRaw, previousReward = -1, -1
local count = 0
for level = 1, 59 do
    local cap = model.requiredXP[level]
    local before = model.Calculate(level, cap, cap)
    local after = model.Calculate(level + 1, 0, model.requiredXP[level + 1])
    assert(before.raw == after.raw and before.reward == after.reward, "Discontinuity at actual level " .. level)
    for xp = 0, cap - 1 do
        local result, reason, earned = model.Calculate(level, xp, cap)
        assert(not reason and earned == count and result.raw > previousRaw and result.reward > previousReward)
        previousRaw, previousReward = result.raw, result.reward
        count = count + 1
    end
end
local capped, reason, earned = model.Calculate(60)
assert(not reason and earned == count and capped.raw == 1 and capped.reward == 1)
assert(capped.raw > previousRaw and capped.reward > previousReward)
Emit("checked", count + 1)
