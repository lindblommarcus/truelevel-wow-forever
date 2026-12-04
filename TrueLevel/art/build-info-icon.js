// SPDX-FileCopyrightText: 2026 Smörgås
// SPDX-License-Identifier: GPL-3.0-only
const fs = require("node:fs");
const path = require("node:path");

const size = 16;
const center = (size - 1) / 2;
const glyph = [
    "  .##.  ",
    " .####. ",
    " ##  ## ",
    "     ## ",
    "    ##. ",
    "   ##.  ",
    "   ##   ",
    "        ",
    "   ##   ",
    "   ##   ",
];

// Uncompressed, top-left oriented TGA with four bytes per pixel.
const image = Buffer.alloc(18 + size * size * 4);
image[2] = 2;
image.writeUInt16LE(size, 12);
image.writeUInt16LE(size, 14);
image[16] = 32;
image[17] = 0x28;

for (let y = 0; y < size; y++) {
    for (let x = 0; x < size; x++) {
        const radius = Math.hypot(x - center, y - center);
        const coverage = Math.min(1, Math.max(0, 7.85 - radius));
        const mark = glyph[y - 3]?.[x - 4];
        const background = 112 - 2 * y + 32 * Math.max(0, radius - 5.75);
        const value = Math.round(mark === "#" ? 235 : mark === "." ? (background + 235) / 2 : background);
        const offset = 18 + (y * size + x) * 4;
        image.fill(coverage > 0 ? value : 0, offset, offset + 3);
        image[offset + 3] = Math.round(255 * coverage);
    }
}

fs.writeFileSync(process.argv[2] || path.join(__dirname, "..", "InfoIcon.tga"), image);
