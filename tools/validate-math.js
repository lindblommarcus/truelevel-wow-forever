// SPDX-License-Identifier: GPL-3.0-only

const assert = require("node:assert/strict");
const { spawnSync } = require("node:child_process");
const fs = require("node:fs");
const path = require("node:path");
const { chartPath, levelingComparison, updateComparison } = require("./leveling-comparison");

const root = path.join(__dirname, "..");
const check = process.argv[2] === "--check";
assert(process.argv.length === (check ? 3 : 2), "Usage: node tools/validate-math.js [--check]");
const span = 59;
const expectedTotal = 4084700;
const weights = [100, 75, 50, 25, 0];

function runLua() {
    const cwd = root;
    const options = { cwd, encoding: "utf8", maxBuffer: 8 * 1024 * 1024 };
    const vm = process.env.TRUELEVEL_LUA_VM;
    if (!vm) return spawnSync(process.env.TRUELEVEL_LUA || "lua", ["tests/math-probe.lua"], options);

    // Optional adapter for a locally supplied interpreter when a Lua executable is unavailable.
    const adapter = [
        'const fs = require("node:fs");',
        'const { Lua } = require(process.argv[1]);',
        'const names = ["Data.lua", "QuestExperience.lua", "Progression.lua", "ProgressDisplay.lua"];',
        'const sources = names.map(name => {',
        '    const file = "TrueLevel/" + name;',
        '    return \'["\' + file + \'"] = [====[\' + fs.readFileSync(file, "utf8") + \']====]\';',
        '});',
        'const loader = "local sources = {" + sources.join(",") + "}\\n";',
        'const loadFile = \'function loadfile(name) return load(sources[name], "@" .. name) end\\n\';',
        'new Lua.State().execute(loader + loadFile + fs.readFileSync("tests/math-probe.lua", "utf8"));',
    ].join("\n");
    return spawnSync(process.execPath, ["-e", adapter, path.resolve(vm)], options);
}

function readProbe() {
    const result = runLua();
    if (result.error) {
        throw new Error("Run with a local Lua executable (TRUELEVEL_LUA can specify its path).", { cause: result.error });
    }
    assert.equal(result.status, 0, result.stderr || result.stdout || "Lua audit failed");
    const records = {};
    for (const line of result.stdout.trim().split(/\r?\n/)) {
        const [kind, ...fields] = line.split("\t");
        assert(["total", "dataset", "sample", "milestone", "checked"].includes(kind), line);
        (records[kind] ??= []).push(fields);
    }
    return records;
}

function gcd(a, b) {
    if (a < 0n) a = -a;
    while (b) [a, b] = [b, a % b];
    return a;
}

// Exact rational arithmetic keeps milestone ceilings independent of Lua floating-point rounding.
class Fraction {
    constructor(n, d = 1) {
        n = BigInt(n);
        d = BigInt(d);
        assert(d > 0n);
        const divisor = gcd(n, d);
        this.n = n / divisor;
        this.d = d / divisor;
    }
    add(other) { return new Fraction(this.n * other.d + other.n * this.d, this.d * other.d); }
    sub(other) { return this.add(other.scale(-1)); }
    scale(n, d = 1) { return new Fraction(this.n * BigInt(n), this.d * BigInt(d)); }
    div(other) { return new Fraction(this.n * other.d, this.d * other.n); }
    compare(other) {
        const delta = this.n * other.d - other.n * this.d;
        return delta < 0n ? -1 : delta > 0n ? 1 : 0;
    }
    value() { return Number(this.n) / Number(this.d); }
    ceil() { return Number((this.n + this.d - 1n) / this.d); }
}

function sum(fractions) {
    return fractions.reduce((total, term) => total.add(term), new Fraction(0));
}

function rewardSlopes(dataset, key) {
    const perXP = dataset.map(row => new Fraction(2, row[key] * 2));
    const total = sum(perXP.map((value, i) => value.scale(dataset[i].xp)));
    return perXP.map(value => value.div(total));
}

function blend(monster, quest, weight) {
    return monster.map((value, i) => value.scale(weight, 100).add(quest[i].scale(100 - weight, 100)));
}

function curve(dataset, slopes) {
    const boundaries = [new Fraction(0)];
    for (const [i, row] of dataset.entries()) {
        assert(slopes[i].n > 0n, "Every interval must have positive size");
        boundaries.push(boundaries[i].add(slopes[i].scale(row.xp)));
    }
    assert.equal(boundaries.at(-1).compare(new Fraction(1)), 0);
    return { boundaries, slopes };
}

function reach(curve, cumulativeXP, target) {
    if (target.n === 0n) return { level: 1, xp: 0, earned: 0 };
    const index = curve.boundaries.findIndex(level => level.compare(target) >= 0) - 1;
    const offset = target.sub(curve.boundaries[index]).div(curve.slopes[index]).ceil();
    const earned = cumulativeXP[index] + offset;
    if (earned === cumulativeXP[index + 1]) return { level: index + 2, xp: 0, earned };
    return { level: index + 1, xp: offset, earned };
}

function equalCurves(left, right) {
    assert(left.every((value, i) => value.compare(right[i]) === 0));
}

function nearFloat(found, expected, label) {
    assert(Math.abs(found - expected) <= 2e-15, label + " differs from the exact reference");
}

function checkDisplay(text, expected, precision, percent) {
    assert(text.endsWith("%") === percent, "Unexpected display format: " + text);
    const [whole, decimals = ""] = text.replace(/%$/, "").split(".");
    assert(/^\d+$/.test(whole) && /^\d*$/.test(decimals) && decimals.length === precision, "Unexpected precision: " + text);
    const scale = 10 ** precision;
    const displayed = new Fraction(whole + decimals, scale);
    const step = new Fraction(1, scale);
    assert(displayed.compare(expected) <= 0 && expected.sub(displayed).compare(step) < 0,
        text + " is not the display cutoff at or below " + expected.value());
}

function validate(probe, dataset, cumulativeXP, raw, reward) {
    assert.equal(Number(probe.total[0][0]), expectedTotal);
    assert.equal(cumulativeXP.at(-1), expectedTotal);
    assert.equal(Number(probe.checked[0][0]), expectedTotal + 1);
    assert.equal(probe.sample.length, span * 7 + 1);
    for (const fields of probe.sample) {
        const [level, xp, earned, rawP, rewardP] = fields.slice(0, 5).map(Number);
        assert.equal(earned, cumulativeXP[level - 1] + xp);
        for (const [i, [reference, luaP]] of [[raw, rawP], [reward, rewardP]].entries()) {
            const base = reference.boundaries[level - 1];
            const exact = level === 60 ? base : base.add(reference.slopes[level - 1].scale(xp * 2, 2));
            nearFloat(luaP, exact.value(), "Progress at actual level " + level + ", XP " + xp);
            const levelValue = exact.scale(span).add(new Fraction(1));
            const percentValue = exact.scale(100);
            for (let precision = 0; precision <= 2; precision++) {
                const index = 5 + precision * 4 + i * 2;
                checkDisplay(fields[index], levelValue, precision, false);
                checkDisplay(fields[index + 1], percentValue, precision, true);
            }
        }
    }
    assert.deepEqual(probe.sample[0].slice(-4), ["1.00", "0.00%", "1.00", "0.00%"]);
    assert.deepEqual(probe.sample.at(-1).slice(-4), ["60.00", "100.00%", "60.00", "100.00%"]);
    assert.equal(probe.milestone.length, 2 * (span + 1 + 101));
    for (const [format, method, milestone, xp, size] of probe.milestone) {
        assert(format === "level" || format === "percent");
        const intervals = format === "level" ? span : 100;
        const step = Number(milestone) - (format === "level" ? 1 : 0);
        const reference = method === "raw" ? raw : reward;
        const start = reach(reference, cumulativeXP, new Fraction(step, intervals)).earned;
        assert.equal(Number(xp), start, method + " " + format + " milestone " + milestone);
        const next = step === intervals ? start : reach(reference, cumulativeXP, new Fraction(step + 1, intervals)).earned;
        assert.equal(Number(size), next - start, method + " XP bar at " + format + " milestone " + milestone);
    }

    const monster = rewardSlopes(dataset, "monster");
    const quest = rewardSlopes(dataset, "quest");
    equalCurves(monster, rewardSlopes(dataset.map(row => ({ ...row, monster: row.monster * 7 })), "monster"));
    equalCurves(quest, rewardSlopes(dataset.map(row => ({ ...row, quest: row.quest * 13 })), "quest"));
    const proportional = rewardSlopes(dataset.map(row => ({ ...row, quest: row.monster * 8 })), "quest");
    for (const weight of weights) equalCurves(monster, blend(monster, proportional, weight));
}

const levelText = (progress, digits = 3) => (1 + span * progress).toFixed(digits);
const percentText = (progress, digits = 3) => (100 * progress).toFixed(digits) + "%";
const numeral = number => number.toLocaleString("en-US");

function markdownTable(head, rows) {
    return [head, head.map((_, i) => i ? "---:" : "---"), ...rows].map(row => "| " + row.join(" | ") + " |").join("\n");
}

function describeDifference(left, right) {
    const differences = left.boundaries.map((value, i) => Math.abs(value.sub(right.boundaries[i]).value()));
    const max = Math.max(...differences);
    const mean = differences.slice(0, -1).reduce((total, difference) => total + difference, 0) / span;
    return { max, level: differences.indexOf(max) + 1, mean, meanWithCap: mean * span / (span + 1) };
}

function weightingName(weight) {
    return weight + "/" + (100 - weight);
}

function chart(curves) {
    const colors = ["#1873B4", "#397862", "#6548A8", "#AF652A", "#AF4264"];
    const dash = ["", "8 4", "", "2 4", "12 5"];
    const x = level => 91 + (level - 1) * 840 / span;
    const top = level => 364 - (level - 1) * 255 / span;
    const extremes = describeDifference(curves[0], curves[4]);
    const limit = Math.max(0.1, Math.ceil(extremes.max * span * 5) / 10);
    const bottom = delta => 493 - delta * 71 / limit;
    const svg = [
        '<svg xmlns="http://www.w3.org/2000/svg" width="1000" height="618" viewBox="0 0 1000 618" role="img">',
        "<title>TrueLevel by monster and quest weighting</title>",
        "<desc>Five curves from actual level 1 to 60, and their differences from equal weighting. Colors and line styles identify the weights.</desc>",
        '<rect width="1000" height="618" rx="8" fill="#ffffff"/>',
        '<g font-family="system-ui, sans-serif" fill="#223246" font-size="13">',
        '<text x="91" y="34" font-size="23" font-weight="650">TrueLevel by monster / quest weighting</text>',
        '<text x="91" y="91" font-weight="650">TrueLevel at the start of each actual level</text>',
        '<text x="91" y="403" font-weight="650">Difference from 50/50 in TrueLevel units</text>',
    ];
    const label = (text, px, py, anchor = "middle") =>
        '<text x="' + px + '" y="' + py + '" text-anchor="' + anchor + '">' + text + "</text>";
    const line = (x1, y1, x2, y2, color, width = 1, pattern = "") =>
        '<line x1="' + x1 + '" x2="' + x2 + '" y1="' + y1 + '" y2="' + y2 + '" stroke="' + color +
        '" stroke-width="' + width + '" stroke-dasharray="' + pattern + '"/>';
    for (const level of [1, 10, 20, 30, 40, 50, 60]) {
        svg.push(line(x(level), 109, x(level), 364, "#e4e9ef"), line(x(level), 422, x(level), 564, "#e4e9ef"));
        svg.push(label(level, x(level), 582));
    }
    for (const level of [1, 15, 30, 45, 60]) {
        svg.push(line(91, top(level), 931, top(level), "#dce3eb"), label(level, 79, top(level) + 4, "end"));
    }
    for (const delta of [-limit, 0, limit]) {
        svg.push(line(91, bottom(delta), 931, bottom(delta), "#dce3eb"), label(delta.toFixed(1), 79, bottom(delta) + 4, "end"));
    }
    for (const [i, weight] of weights.entries()) {
        const legend = 91 + 125 * i;
        svg.push(line(legend, 61, legend + 26, 61, colors[i], 3, dash[i]), label(weightingName(weight), legend + 34, 65, "start"));
        for (const panel of [top, bottom]) {
            const points = curves[i].boundaries.map((value, j) => {
                const y = panel === top ? top(1 + span * value.value())
                    : bottom(span * value.sub(curves[2].boundaries[j]).value());
                return x(j + 1).toFixed(2) + "," + y.toFixed(2);
            }).join(" ");
            svg.push('<polyline fill="none" stroke="' + colors[i] + '" stroke-width="' + (i === 2 ? 3 : 2) +
                '" stroke-dasharray="' + dash[i] + '" points="' + points + '"/>');
        }
    }
    svg.push(label("Actual character level", x(30.5), 606), "</g>", "</svg>");
    return svg.join("\n") + "\n";
}

function report(dataset, cumulativeXP, curves, raw, probe) {
    const [monster, , equal, , quest] = curves;
    const extremes = describeDifference(monster, quest);
    const side = describeDifference(curves[1], equal);
    const ratios = dataset.map(row => row.quest / row.monster);
    const minRatio = Math.min(...ratios);
    const maxRatio = Math.max(...ratios);
    const questDeclines = dataset.filter((row, i) => i > 0 && row.quest < dataset[i - 1].quest).length;
    const growth = (value, previous) => previous ? percentText(value / previous - 1, 2) : "—";
    const reachText = (reference, percent) => {
        const point = reach(reference, cumulativeXP, new Fraction(percent, 100));
        return point.level + " + " + numeral(point.xp) + " XP";
    };
    const units = (p, digits = 3) => (span * p).toFixed(digits);
    const points = (p, digits = 3) => (100 * p).toFixed(digits);
    const meanBoth = units(extremes.meanWithCap);
    return [
        "# Mathematical validation and weighting analysis",
        "",
        "This analysis uses the bundled Forever dataset and the current 1–60 display scale. Every cumulative row represents the start of an actual level at zero XP. The actual level 60 row is the final boundary.",
        "",
        "## Findings",
        "",
        "- **The reward curves are not proportional.** The quest-to-monster reward ratio ranges from **" + minRatio.toFixed(3) +
            "×** at level " + (ratios.indexOf(minRatio) + 1) + " to **" + maxRatio.toFixed(3) + "×** at level " +
            (ratios.indexOf(maxRatio) + 1) + ", a " + (maxRatio / minRatio).toFixed(2) + "-fold range. Monster reward grows " +
            (dataset.at(-1).monster / dataset[0].monster).toFixed(2) + "× from level 1 to 59. Median quest reward grows " +
            (dataset.at(-1).quest / dataset[0].quest).toFixed(2) + "× and decreases at " + questDeclines + " adjacent level transitions.",
        "- **The largest effect of weighting is " + units(extremes.max) + " TrueLevels (" + points(extremes.max) +
            " percentage points).** On reaching actual level **" + extremes.level + "**, the monster-only, 50/50 and quest-only values are " +
            [monster, equal, quest].map(reference => levelText(reference.boundaries[extremes.level - 1].value())).join(", ") +
            ", respectively. The extreme-weighting mean absolute gap is " +
            units(extremes.mean) + " TrueLevels and " + points(extremes.mean) +
            " percentage points across starts of levels 1–59 (" + meanBoth + " TrueLevels including level 60).",
        "- **A 25-point shift in the blend moves the displayed level by at most " + units(side.max) + " (" + points(side.max) +
            " percentage points).** Its mean absolute effect is " + units(side.mean) + " TrueLevels. The extreme gap is also the global maximum between boundaries because the difference of the curves is linear within each actual level.",
        "- **50/50 is a reference convention.** The normalized blend is mathematically sound and the choice is material to the displayed number, especially at two decimals. The blend assigns equal influence to two normalized curves. It describes neither a player's XP-source mix nor time spent on each activity.",
        "",
        "## Complete reward scaling",
        "",
        "Growth is the percentage change in each reward from the previous actual level. The two adjusted sizes are advances in TrueLevel units across a full actual level, computed as 59 times the normalized weight of that level. They sum to 59 separately.",
        "",
        markdownTable(
            ["Actual level", "XP to next", "Monster XP", "Median quest XP", "Quest / monster", "Monster growth", "Quest growth", "Monster size", "Quest size"],
            dataset.map((row, i) => [
                i + 1, numeral(row.xp), row.monster, row.quest, ratios[i].toFixed(3),
                growth(row.monster, dataset[i - 1]?.monster), growth(row.quest, dataset[i - 1]?.quest),
                units(monster.slopes[i].scale(row.xp).value()), units(quest.slopes[i].scale(row.xp).value()),
            ])),
        "",
        "## Weighting sensitivity",
        "",
        "All labels give monster / quest weights. Columns show cumulative TrueLevel at the start of each actual level. Δ is the absolute gap between the two extremes. Its percentage-point equivalent is 100 × Δ / 59.",
        "",
        "![Five TrueLevel curves and their differences from 50/50](weighting-curves.svg)",
        "",
        markdownTable(
            ["Actual level", "Earned XP", "Raw XP", ...weights.map(weightingName), "Δ TrueLevel", "Δ percentage points"],
            cumulativeXP.map((xp, i) => {
                const gap = Math.abs(monster.boundaries[i].sub(quest.boundaries[i]).value());
                return [i + 1, numeral(xp), levelText(raw.boundaries[i].value()),
                    ...curves.map(reference => levelText(reference.boundaries[i].value())), units(gap), points(gap)];
            })),
        "",
        "Each milestone cell gives the actual character level plus XP earned within it, at the first whole XP that reaches the percentage.",
        "",
        markdownTable(["Monster / quest", "25% reached", "50% reached", "75% reached", "Max |Δ| vs 50/50", "At actual level",
            "Mean |Δ| vs 50/50", "Max Δ percentage points"],
            curves.map((reference, i) => {
                const difference = describeDifference(reference, equal);
                return [weightingName(weights[i]), ...[25, 50, 75].map(percent => reachText(reference, percent)),
                    units(difference.max), difference.max ? difference.level : "—", units(difference.mean), points(difference.max)];
            })),
        "",
        "## Interpretation and limitations",
        "",
        "- **Normalization removes the scale of the reward units.** Multiplying all rewards in one source by any positive constant divides every equivalent count and its total by the same constant. The change cancels exactly. There is no preference for quests simply because one quest awards more XP than one kill. Changes in the relative rewards *between levels* survive normalization.",
        "- **Proportional rewards would make the weighting irrelevant.** If Q(i) = c × M(i) for every level, J(i) = K(i) / c. Its normalization then gives identical weights, interpolation and cumulative progression at any blend. The observed ratio spread explains why the current curves differ.",
        "- **Weighting after normalization gives the control its stated meaning.** With a monster weight w, the progression is w × P_M + (1 − w) × P_Q. Weighting equivalent counts before normalizing would silently turn w into w × sum(K) / (w × sum(K) + (1 − w) × sum(J)), which depends on the units and absolute reward magnitudes.",
        "- **The display is history-independent at fixed actual level and XP.** A dungeon player and a quester with the same level and XP see the same value. This does not establish that they faced equal effort or reached the same fraction of their eventual playtime. Route choice, downtime, group play, travel, rested XP and other bonuses affect real leveling. The stated weighting is not an empirically measured player-mix parameter.",
        "- **The datasets are reference inputs with known limitations.** The monster formula describes a standard base kill, while observed kills can differ. Quest medians pool heterogeneous quests of the same quest level and do not account for availability, completion time, eligibility gaps, or player-level offsets. Unflagged repeatables, sparse samples and coverage may move individual medians. A median of awards is not a measurement of XP per hour.",
        "- **No evidence here supports changing the blend.** These tables measure sensitivity. Equal weighting is a transparent midpoint and minimizes the worst difference from either extreme when there is no preferred reference. The current inputs do not establish that one extreme or another fixed weight would improve validity.",
        "- **Validate the static inputs before changing the formulas.** Future work could publish sample counts per quest level, compare medians from independent sources for the same client build, and check how sensitive the curve is to levels with unusual rewards. Those checks can be done without collecting individual player statistics.",
        "",
        "## Reproducible checks and correction",
        "",
        "- The independent reference uses exact rational per-XP slopes computed from the Lua-exported dataset. It checked the " + numeral(expectedTotal) +
            " XP total, " + numeral(probe.sample.length) + " production samples, every XP-bar interval across 60 level milestones and 101 percent milestones per method, and both display mappings at all three precisions. Each display must be at or below the exact value and within one displayed unit. The Lua tests also check every decimal cutoff and just below it.",
        "- The actual Lua implementation was checked at **" + numeral(Number(probe.checked[0][0])) +
            " whole-XP states** for strict increase in both methods and correct earned XP. Both representations of every actual-level transition matched exactly. Fractional XP samples verify interpolation. Thresholds were checked at the first qualifying whole XP and one XP before it.",
        "- Scaling the entire monster and quest series by different constants preserved progression. Synthetic proportional reward curves produced identical normalized results at all five weights. The exact reference checked these properties independently of the Lua production cases.",
        "- The audit found that 0.7.17 assumed valid bundled rewards. Missing values could cause a Lua error, and zero rewards could lead to division by zero and non-finite progress. The calculation now withholds Reward-Adjusted Level when the bundled reward data is invalid and still computes Raw XP. Invalid base XP requirements withhold both calculations. A positive fractional median remains valid. The bundled values, formulas and 50/50 weighting are the same.",
        "",
        "From the repository root, run \x60node tools/validate-math.js\x60 with Node.js 18+ and a local Lua interpreter. Add \x60--check\x60 to verify the generated README section, charts and report without writing them. Set \x60TRUELEVEL_LUA\x60 to the Lua executable path if needed or supply a compatible local \x60lua.vm.js\x60 via \x60TRUELEVEL_LUA_VM\x60. The validator uses bundled data and runs offline. [Lua checks](../tests/math-probe.lua) · [Production mathematics](../TrueLevel/Progression.lua)",
        "",
    ].join("\n");
}

const probe = readProbe();
assert.equal(probe.dataset.length, span);
const dataset = probe.dataset.map(([level, xp, monster, quest], i) => {
    assert.equal(Number(level), i + 1);
    const row = { xp: Number(xp), monster: Number(monster), quest: Number(quest) };
    assert(Number.isSafeInteger(row.xp) && row.xp > 0);
    assert.equal(row.monster, 45 + 5 * (i + 1));
    assert(Number.isSafeInteger(row.quest * 2) && row.quest > 0);
    return row;
});
const cumulativeXP = [0];
for (const row of dataset) cumulativeXP.push(cumulativeXP.at(-1) + row.xp);
const monster = rewardSlopes(dataset, "monster");
const quest = rewardSlopes(dataset, "quest");
const curves = weights.map(weight => curve(dataset, blend(monster, quest, weight)));
const raw = curve(dataset, dataset.map(() => new Fraction(1, cumulativeXP.at(-1))));
validate(probe, dataset, cumulativeXP, raw, curves[2]);

const comparison = levelingComparison(probe.sample, percent => {
    const { level, xp } = reach(curves[2], cumulativeXP, new Fraction(percent, 100));
    return xp === 0 ? level : level + xp / dataset[level - 1].xp;
});
const readme = fs.readFileSync(path.join(root, "README.md"), "utf8").replace(/\r\n/g, "\n");
const outputs = {
    "README.md": updateComparison(readme, comparison.markdown),
    "docs/math-validation.md": report(dataset, cumulativeXP, curves, raw, probe),
    "docs/weighting-curves.svg": chart(curves),
    [chartPath]: comparison.chart,
};
if (!check) fs.mkdirSync(path.join(root, "docs"), { recursive: true });
for (const [file, contents] of Object.entries(outputs)) {
    const destination = path.join(root, file);
    if (check) assert.equal(fs.readFileSync(destination, "utf8").replace(/\r\n/g, "\n"), contents, file + " needs regeneration");
    else fs.writeFileSync(destination, contents);
}
console.log("PASS: " + probe.checked[0][0] + " whole-XP states, exact reference samples and milestones, data guards, and invariance checks.");
