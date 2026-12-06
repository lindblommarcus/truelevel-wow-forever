// SPDX-License-Identifier: GPL-3.0-only

const assert = require("node:assert/strict");
const source = require("../docs/data/icy-veins-leveling.json");

const chartPath = "docs/leveling-progression.svg";
const begin = "<!-- BEGIN GENERATED LEVELING COMPARISON -->";
const end = "<!-- END GENERATED LEVELING COMPARISON -->";

function observedProgress(maxLevel) {
    const total = source.aggregateDistributionHours;
    assert.equal(source.observations.length, maxLevel - 1);
    const points = source.observations.map(([level, percent, remaining], index) => {
        assert.equal(level, index + 1);
        assert(Number.isInteger(remaining) && remaining >= 0 && remaining <= total);
        assert(percent === null || (Number.isInteger(percent) && percent >= 0 && percent <= 100));
        if (level === 1) return { level, percent: 0, kind: "endpoint" };
        if (percent !== null) return { level, percent, kind: "published" };
        return { level, percent: 100 * (total - remaining) / total, kind: "estimated" };
    });
    points.push({ level: maxLevel, percent: 100, kind: "endpoint" });
    assert(points.slice(1).every((point, index) => point.percent >= points[index].percent));
    return points;
}

function interpolateLevel(points, target) {
    const index = points.findIndex(point => point.percent >= target);
    const [before, after] = points.slice(index - 1, index + 1);
    return before.level + (target - before.percent) / (after.percent - before.percent);
}

function renderChart(reward, observed) {
    const linear = reward.map(({ level }) => ({ level, percent: 100 * (level - 1) / (reward.length - 1) }));
    const x = level => (88 + (level - 1) * 794 / (reward.length - 1)).toFixed(2);
    const y = percent => (385 - percent * 2.8).toFixed(2);
    const line = (x1, y1, x2, y2, style) => `<line x1="${x1}" y1="${y1}" x2="${x2}" y2="${y2}" class="${style}"/>`;
    const label = (text, px, py, style, anchor = "start") =>
        `<text x="${px}" y="${py}" class="${style}" text-anchor="${anchor}">${text}</text>`;
    const curve = (points, style) => {
        const coordinates = points.map(({ level, percent }) => `${x(level)},${y(percent)}`).join(" ");
        return `<polyline points="${coordinates}" class="curve ${style}"/>`;
    };
    const svg = [
        '<svg xmlns="http://www.w3.org/2000/svg" width="930" height="455" viewBox="0 0 930 455" role="img" aria-labelledby="title description">',
        '<title id="title">Progress to level 60</title>',
        '<desc id="description">Conventional linear progress, Reward-adjusted TrueLevel, and observed playtime at each actual level. Solid teal dots show published rounded percentages and open dots show estimates from rounded hours remaining. The two curved series are near 50 percent around level 42.</desc>',
        "<style>",
        [
            "text { font-family: system-ui, sans-serif; fill: #182b44; font-size: 15px; }",
            ".card { fill: #f7f9fd; stroke: #c9d4e3; } .plot { fill: #fff; }",
            ".heading { font-size: 26px; font-weight: 650; } .tick { fill: #405570; font-size: 14px; }",
            ".grid { stroke: #d9e3ed; } .midpoint { stroke: #b7c8da; stroke-dasharray: 3 4; }",
            ".axis { stroke: #8a9eb4; } .curve { fill: none; stroke-linejoin: round; }",
            ".linear { stroke: #60738b; stroke-width: 2; stroke-dasharray: 9 5; }",
            ".reward { stroke: #6344b2; stroke-width: 3.8; }",
            ".observed { stroke: #007369; stroke-width: 1.9; stroke-dasharray: 4 3; }",
            ".published { fill: #007369; } .estimated { fill: #fff; stroke: #007369; stroke-width: 1.5; }",
            "@media (prefers-color-scheme: dark) {",
            "  text { fill: #ecf1f8; } .tick { fill: #b4c3d6; }",
            "  .card { fill: #172235; stroke: #495b73; } .plot { fill: #111b2d; }",
            "  .grid { stroke: #2f4158; } .midpoint { stroke: #586d85; } .axis { stroke: #71859d; }",
            "  .linear { stroke: #b0bfce; } .reward { stroke: #c4aaff; }",
            "  .observed, .estimated { stroke: #68e0ce; } .published { fill: #68e0ce; } .estimated { fill: #111b2d; }",
            "}",
        ].join("\n"),
        "</style>",
        '<rect x="0.5" y="0.5" width="929" height="454" rx="14" class="card"/>',
        label("Progress to level 60", 88, 42, "heading"),
        line(88, 75, 120, 75, "linear"),
        label("Linear levels", 129, 80, "legend"),
        line(292, 75, 324, 75, "reward"),
        label("Reward-adjusted TrueLevel", 333, 80, "legend"),
        line(603, 75, 635, 75, "observed"),
        '<circle cx="619" cy="75" r="2.6" class="published"/>',
        label("Observed playtime", 644, 80, "legend"),
        '<rect x="88" y="105" width="794" height="280" class="plot"/>',
    ];
    for (const percent of [0, 25, 50, 75, 100]) {
        svg.push(line(88, y(percent), 882, y(percent), percent === 50 ? "midpoint" : "grid"));
        svg.push(label(`${percent}%`, 77, Number(y(percent)) + 5, "tick", "end"));
    }
    for (const level of [1, 10, 20, 30, 40, 50, 60]) {
        svg.push(line(x(level), 105, x(level), 385, "grid"));
        svg.push(label(level, x(level), 408, "tick", "middle"));
    }
    svg.push(line(88, 105, 88, 385, "axis"), line(88, 385, 882, 385, "axis"));
    svg.push(curve(linear, "linear"), curve(reward, "reward"), curve(observed, "observed"));
    for (const { level, percent, kind } of observed) {
        if (kind === "endpoint") continue;
        svg.push(`<circle cx="${x(level)}" cy="${y(percent)}" r="${kind === "estimated" ? 3.4 : 2.4}" class="${kind}"/>`);
    }
    svg.push(label("Actual character level", 485, 435, "axis-title", "middle"));
    svg.push('<text x="26" y="245" transform="rotate(-90 26 245)" text-anchor="middle">Progress to level 60</text>');
    svg.push("</svg>");
    return svg.join("\n") + "\n";
}

function levelingComparison(samples, rewardPositionAtPercent) {
    const reward = samples.filter(([, xp]) => Number(xp) === 0)
        .map(([level, , , , progress, , , wholeLevel]) => ({
            level: Number(level), percent: 100 * Number(progress), wholeLevel: Number(wholeLevel),
        }));
    assert.equal(reward.length, 60);
    assert(reward.every(({ level }, index) => level === index + 1));
    const observed = observedProgress(reward.length);
    const rewardPercent = level => reward[level - 1].percent.toFixed(1).replace(/\.0$/, "") + "%";
    const displayedLevel = level => reward[level - 1].wholeLevel;
    const mapping = Array.from({ length: 20 }, (_, i) =>
        "| " + [i + 1, i + 21, i + 41].flatMap(level => [level, displayedLevel(level)]).join(" | ") + " |");
    const checkpoints = [20, 30, 40, 50, 60].map(level =>
        `| ${level} | ${rewardPercent(level)} | ${observed[level - 1].percent}% |`);
    const crossings = [25, 50, 75].map(percent =>
        `| ${percent}% | ${rewardPositionAtPercent(percent).toFixed(2)} | ≈${interpolateLevel(observed, percent).toFixed(1)} |`);
    const { aggregateDistributionHours, medianCharacterHours } = source;

    return {
        markdown: [
            `**Reward-Adjusted Level** accounts for higher-level monsters and quests awarding more XP. It measures progress using two curves, one based on monster kill XP and one based on median quest XP, and gives each a 50% weight. At the start of actual level 42, you’re **${rewardPercent(42)}** of the way to 60, which displays as **TrueLevel ${displayedLevel(42)}** with zero decimals. [How the model works](#mathematical-model)`,
            "",
            "## Actual level to TrueLevel",
            "",
            "These values are calculated at the start of each actual level and rounded down to match the addon’s whole-number display. Progress continues as you earn XP within each level.",
            "",
            "<details>",
            "<summary>View all 60 levels</summary>",
            "",
            "| Actual level | TrueLevel | Actual level | TrueLevel | Actual level | TrueLevel |",
            "| ---: | ---: | ---: | ---: | ---: | ---: |",
            ...mapping,
            "",
            "</details>",
            "",
            "## Compared with observed playtime",
            "",
            `Icy Veins tracked players leveling from 1 to 60 between November 4 and December 2, 2026. Its **${aggregateDistributionHours}-hour distribution across levels** is the basis for this comparison. The separately reported **${medianCharacterHours} hours** is the median total playtime per character. TrueLevel uses playtime only as an independent comparison. [Icy Veins analysis](${source.url})`,
            "",
            `![Linear, Reward-Adjusted and observed playtime progression by actual character level](${chartPath})`,
            "",
            "Filled teal dots show published rounded percentages. Open dots estimate percentages from the article’s rounded hours remaining. [Source data](docs/data/icy-veins-leveling.json)",
            "",
            "| At the start of actual level | Reward-Adjusted | Observed playtime |",
            "| ---: | ---: | ---: |",
            ...checkpoints,
            "",
            "| Progress reached | Actual level in TrueLevel | Actual level in playtime data |",
            "| ---: | ---: | ---: |",
            ...crossings,
            "",
            "Decimal values show how far into an actual level the crossing falls. The playtime crossings are interpolated from rounded observations.",
            "",
            "Both curves put halfway around actual level 42, and they agree closely at levels 40 and 50. That supports the model as a measure of progression for the sampled group. Predicting an individual’s playtime would require separate evidence. Downtime, professions, class and leveling strategy all affect time played, and the sample covers app users who reached 60 during the launch window.",
        ].join("\n"),
        chart: renderChart(reward, observed),
    };
}

function updateComparison(readme, markdown) {
    const start = readme.indexOf(begin);
    const stop = readme.indexOf(end);
    assert(start >= 0 && stop > start, "README needs leveling comparison markers");
    return readme.slice(0, start) + begin + "\n\n" + markdown + "\n\n" + readme.slice(stop);
}

module.exports = { chartPath, levelingComparison, updateComparison };
