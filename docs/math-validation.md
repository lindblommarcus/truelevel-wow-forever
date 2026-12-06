# Mathematical validation and weighting analysis

This analysis uses the bundled Forever dataset and the current 1–60 display scale. Every cumulative row represents the start of an actual level at zero XP. The actual level 60 row is the final boundary.

## Findings

- **The reward curves are not proportional.** The quest-to-monster reward ratio ranges from **0.800×** at level 1 to **18.824×** at level 59, a 23.53-fold range. Monster reward grows 6.80× from level 1 to 59. Median quest reward grows 160.00× and decreases at 11 adjacent level transitions.
- **The largest effect of weighting is 7.264 TrueLevels (12.312 percentage points).** On reaching actual level **39**, the monster-only, 50/50 and quest-only values are 23.072, 26.704, 30.336, respectively. The extreme-weighting mean absolute gap is 4.430 TrueLevels and 7.508 percentage points across starts of levels 1–59 (4.356 TrueLevels including level 60).
- **A 25-point shift in the blend moves the displayed level by at most 1.816 (3.078 percentage points).** Its mean absolute effect is 1.107 TrueLevels. The extreme gap is also the global maximum between boundaries because the difference of the curves is linear within each actual level.
- **50/50 is a reference convention.** The normalized blend is mathematically sound and the choice is material to the displayed number, especially at two decimals. The blend assigns equal influence to two normalized curves. It describes neither a player's XP-source mix nor time spent on each activity.

## Complete reward scaling

Growth is the percentage change in each reward from the previous actual level. The two adjusted sizes are advances in TrueLevel units across a full actual level, computed as 59 times the normalized weight of that level. They sum to 59 separately.

| Actual level | XP to next | Monster XP | Median quest XP | Quest / monster | Monster growth | Quest growth | Monster size | Quest size |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 400 | 50 | 40 | 0.800 | — | — | 0.029 | 0.429 |
| 2 | 900 | 55 | 85 | 1.545 | 10.00% | 112.50% | 0.059 | 0.454 |
| 3 | 1,400 | 60 | 250 | 4.167 | 9.09% | 194.12% | 0.084 | 0.240 |
| 4 | 2,100 | 65 | 270 | 4.154 | 8.33% | 8.00% | 0.117 | 0.334 |
| 5 | 2,800 | 70 | 340 | 4.857 | 7.69% | 25.93% | 0.144 | 0.353 |
| 6 | 3,600 | 75 | 270 | 3.600 | 7.14% | -20.59% | 0.173 | 0.572 |
| 7 | 4,500 | 80 | 625 | 7.813 | 6.67% | 131.48% | 0.203 | 0.309 |
| 8 | 5,400 | 85 | 700 | 8.235 | 6.25% | 12.00% | 0.229 | 0.331 |
| 9 | 6,500 | 90 | 600 | 6.667 | 5.88% | -14.29% | 0.261 | 0.465 |
| 10 | 7,600 | 95 | 420 | 4.421 | 5.56% | -30.00% | 0.289 | 0.777 |
| 11 | 8,800 | 100 | 650 | 6.500 | 5.26% | 54.76% | 0.318 | 0.581 |
| 12 | 10,100 | 105 | 900 | 8.571 | 5.00% | 38.46% | 0.347 | 0.482 |
| 13 | 11,400 | 110 | 675 | 6.136 | 4.76% | -25.00% | 0.374 | 0.725 |
| 14 | 12,900 | 115 | 750 | 6.522 | 4.55% | 11.11% | 0.405 | 0.738 |
| 15 | 14,400 | 120 | 925 | 7.708 | 4.35% | 23.33% | 0.433 | 0.668 |
| 16 | 16,000 | 125 | 875 | 7.000 | 4.17% | -5.41% | 0.462 | 0.785 |
| 17 | 17,700 | 130 | 1250 | 9.615 | 4.00% | 42.86% | 0.492 | 0.608 |
| 18 | 19,400 | 135 | 1350 | 10.000 | 3.85% | 8.00% | 0.519 | 0.617 |
| 19 | 21,300 | 140 | 1450 | 10.357 | 3.70% | 7.41% | 0.549 | 0.630 |
| 20 | 23,200 | 145 | 775 | 5.345 | 3.57% | -46.55% | 0.578 | 1.285 |
| 21 | 25,200 | 150 | 1250 | 8.333 | 3.45% | 61.29% | 0.607 | 0.865 |
| 22 | 27,300 | 155 | 1750 | 11.290 | 3.33% | 40.00% | 0.636 | 0.669 |
| 23 | 29,400 | 160 | 1850 | 11.563 | 3.23% | 5.71% | 0.663 | 0.682 |
| 24 | 31,700 | 165 | 1950 | 11.818 | 3.13% | 5.41% | 0.694 | 0.698 |
| 25 | 34,000 | 170 | 2000 | 11.765 | 3.03% | 2.56% | 0.722 | 0.730 |
| 26 | 36,400 | 175 | 2100 | 12.000 | 2.94% | 5.00% | 0.751 | 0.744 |
| 27 | 38,900 | 180 | 2200 | 12.222 | 2.86% | 4.76% | 0.780 | 0.759 |
| 28 | 41,400 | 185 | 1150 | 6.216 | 2.78% | -47.73% | 0.808 | 1.545 |
| 29 | 44,300 | 190 | 1750 | 9.211 | 2.70% | 52.17% | 0.842 | 1.086 |
| 30 | 47,400 | 195 | 2450 | 12.564 | 2.63% | 40.00% | 0.878 | 0.830 |
| 31 | 50,800 | 200 | 2500 | 12.500 | 2.56% | 2.04% | 0.917 | 0.872 |
| 32 | 54,500 | 205 | 2550 | 12.439 | 2.50% | 2.00% | 0.960 | 0.917 |
| 33 | 58,600 | 210 | 2650 | 12.619 | 2.44% | 3.92% | 1.008 | 0.949 |
| 34 | 62,800 | 215 | 2000 | 9.302 | 2.38% | -24.53% | 1.055 | 1.347 |
| 35 | 67,100 | 220 | 2050 | 9.318 | 2.33% | 2.50% | 1.101 | 1.405 |
| 36 | 71,600 | 225 | 2800 | 12.444 | 2.27% | 36.59% | 1.149 | 1.097 |
| 37 | 76,100 | 230 | 2850 | 12.391 | 2.22% | 1.79% | 1.195 | 1.146 |
| 38 | 80,800 | 235 | 2150 | 9.149 | 2.17% | -24.56% | 1.241 | 1.613 |
| 39 | 85,700 | 240 | 3000 | 12.500 | 2.13% | 39.53% | 1.289 | 1.226 |
| 40 | 90,700 | 245 | 3150 | 12.857 | 2.08% | 5.00% | 1.337 | 1.236 |
| 41 | 95,800 | 250 | 3300 | 13.200 | 2.04% | 4.76% | 1.384 | 1.246 |
| 42 | 101,000 | 255 | 3450 | 13.529 | 2.00% | 4.55% | 1.430 | 1.256 |
| 43 | 106,300 | 260 | 3600 | 13.846 | 1.96% | 4.35% | 1.476 | 1.267 |
| 44 | 111,800 | 265 | 3750 | 14.151 | 1.92% | 4.17% | 1.523 | 1.279 |
| 45 | 117,500 | 270 | 3900 | 14.444 | 1.89% | 4.00% | 1.571 | 1.293 |
| 46 | 123,200 | 275 | 4050 | 14.727 | 1.85% | 3.85% | 1.618 | 1.305 |
| 47 | 129,100 | 280 | 3150 | 11.250 | 1.82% | -22.22% | 1.665 | 1.759 |
| 48 | 135,100 | 285 | 4400 | 15.439 | 1.79% | 39.68% | 1.712 | 1.318 |
| 49 | 141,200 | 290 | 4550 | 15.690 | 1.75% | 3.41% | 1.758 | 1.332 |
| 50 | 147,500 | 295 | 4700 | 15.932 | 1.72% | 3.30% | 1.805 | 1.347 |
| 51 | 153,900 | 300 | 4900 | 16.333 | 1.69% | 4.26% | 1.852 | 1.348 |
| 52 | 160,400 | 305 | 5100 | 16.721 | 1.67% | 4.08% | 1.899 | 1.350 |
| 53 | 167,100 | 310 | 5250 | 16.935 | 1.64% | 2.94% | 1.946 | 1.366 |
| 54 | 173,900 | 315 | 5450 | 17.302 | 1.61% | 3.81% | 1.993 | 1.369 |
| 55 | 180,800 | 320 | 4200 | 13.125 | 1.59% | -22.94% | 2.040 | 1.847 |
| 56 | 187,900 | 325 | 4350 | 13.385 | 1.56% | 3.57% | 2.088 | 1.854 |
| 57 | 195,000 | 330 | 4500 | 13.636 | 1.54% | 3.45% | 2.134 | 1.860 |
| 58 | 202,300 | 335 | 6200 | 18.507 | 1.52% | 37.78% | 2.180 | 1.400 |
| 59 | 209,800 | 340 | 6400 | 18.824 | 1.49% | 3.23% | 2.228 | 1.407 |

## Weighting sensitivity

All labels give monster / quest weights. Columns show cumulative TrueLevel at the start of each actual level. Δ is the absolute gap between the two extremes. Its percentage-point equivalent is 100 × Δ / 59.

![Five TrueLevel curves and their differences from 50/50](weighting-curves.svg)

| Actual level | Earned XP | Raw XP | 100/0 | 75/25 | 50/50 | 25/75 | 0/100 | Δ TrueLevel | Δ percentage points |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | 0 | 1.000 | 1.000 | 1.000 | 1.000 | 1.000 | 1.000 | 0.000 | 0.000 |
| 2 | 400 | 1.006 | 1.029 | 1.129 | 1.229 | 1.329 | 1.429 | 0.400 | 0.678 |
| 3 | 1,300 | 1.019 | 1.088 | 1.287 | 1.486 | 1.685 | 1.884 | 0.796 | 1.348 |
| 4 | 2,700 | 1.039 | 1.172 | 1.410 | 1.648 | 1.886 | 2.124 | 0.952 | 1.613 |
| 5 | 4,800 | 1.069 | 1.289 | 1.581 | 1.873 | 2.165 | 2.458 | 1.169 | 1.981 |
| 6 | 7,600 | 1.110 | 1.433 | 1.778 | 2.122 | 2.467 | 2.811 | 1.378 | 2.335 |
| 7 | 11,200 | 1.162 | 1.607 | 2.051 | 2.495 | 2.939 | 3.383 | 1.777 | 3.011 |
| 8 | 15,700 | 1.227 | 1.810 | 2.280 | 2.751 | 3.222 | 3.692 | 1.882 | 3.191 |
| 9 | 21,100 | 1.305 | 2.039 | 2.535 | 3.031 | 3.527 | 4.023 | 1.984 | 3.363 |
| 10 | 27,600 | 1.399 | 2.300 | 2.847 | 3.394 | 3.941 | 4.488 | 2.188 | 3.709 |
| 11 | 35,200 | 1.508 | 2.589 | 3.258 | 3.927 | 4.596 | 5.265 | 2.676 | 4.535 |
| 12 | 44,000 | 1.636 | 2.906 | 3.641 | 4.376 | 5.111 | 5.846 | 2.939 | 4.982 |
| 13 | 54,100 | 1.781 | 3.254 | 4.022 | 4.790 | 5.559 | 6.327 | 3.073 | 5.209 |
| 14 | 65,500 | 1.946 | 3.628 | 4.484 | 5.340 | 6.196 | 7.052 | 3.424 | 5.803 |
| 15 | 78,400 | 2.132 | 4.033 | 4.972 | 5.912 | 6.851 | 7.790 | 3.757 | 6.368 |
| 16 | 92,800 | 2.340 | 4.466 | 5.464 | 6.462 | 7.460 | 8.458 | 3.992 | 6.766 |
| 17 | 108,800 | 2.572 | 4.928 | 6.007 | 7.086 | 8.164 | 9.243 | 4.314 | 7.313 |
| 18 | 126,500 | 2.827 | 5.420 | 6.528 | 7.635 | 8.743 | 9.851 | 4.431 | 7.509 |
| 19 | 145,900 | 3.107 | 5.939 | 7.071 | 8.203 | 9.335 | 10.467 | 4.528 | 7.675 |
| 20 | 167,200 | 3.415 | 6.488 | 7.641 | 8.793 | 9.945 | 11.098 | 4.609 | 7.812 |
| 21 | 190,400 | 3.750 | 7.066 | 8.395 | 9.724 | 11.053 | 12.382 | 5.316 | 9.011 |
| 22 | 215,600 | 4.114 | 7.673 | 9.066 | 10.460 | 11.854 | 13.247 | 5.575 | 9.449 |
| 23 | 242,900 | 4.508 | 8.308 | 9.711 | 11.113 | 12.515 | 13.917 | 5.608 | 9.506 |
| 24 | 272,300 | 4.933 | 8.972 | 10.379 | 11.785 | 13.192 | 14.599 | 5.627 | 9.537 |
| 25 | 304,000 | 5.391 | 9.666 | 11.073 | 12.481 | 13.889 | 15.296 | 5.631 | 9.544 |
| 26 | 338,000 | 5.882 | 10.388 | 11.797 | 13.207 | 14.616 | 16.026 | 5.638 | 9.556 |
| 27 | 374,400 | 6.408 | 11.139 | 12.547 | 13.954 | 15.362 | 16.770 | 5.631 | 9.544 |
| 28 | 413,300 | 6.970 | 11.919 | 13.321 | 14.724 | 16.126 | 17.529 | 5.610 | 9.508 |
| 29 | 454,700 | 7.568 | 12.727 | 14.314 | 15.900 | 17.487 | 19.073 | 6.346 | 10.757 |
| 30 | 499,000 | 8.208 | 13.569 | 15.217 | 16.864 | 18.512 | 20.160 | 6.591 | 11.171 |
| 31 | 546,400 | 8.892 | 14.447 | 16.082 | 17.718 | 19.354 | 20.990 | 6.543 | 11.091 |
| 32 | 597,200 | 9.626 | 15.364 | 16.988 | 18.613 | 20.237 | 21.862 | 6.498 | 11.014 |
| 33 | 651,700 | 10.413 | 16.324 | 17.937 | 19.551 | 21.165 | 22.779 | 6.456 | 10.942 |
| 34 | 710,300 | 11.260 | 17.331 | 18.930 | 20.530 | 22.129 | 23.728 | 6.397 | 10.842 |
| 35 | 773,100 | 12.167 | 18.386 | 20.058 | 21.731 | 23.403 | 25.076 | 6.690 | 11.339 |
| 36 | 840,200 | 13.136 | 19.487 | 21.235 | 22.984 | 24.732 | 26.480 | 6.993 | 11.853 |
| 37 | 911,800 | 14.170 | 20.636 | 22.371 | 24.107 | 25.842 | 27.578 | 6.942 | 11.766 |
| 38 | 987,900 | 15.269 | 21.831 | 23.554 | 25.277 | 27.000 | 28.724 | 6.893 | 11.683 |
| 39 | 1,068,700 | 16.436 | 23.072 | 24.888 | 26.704 | 28.520 | 30.336 | 7.264 | 12.312 |
| 40 | 1,154,400 | 17.674 | 24.361 | 26.162 | 27.962 | 29.762 | 31.562 | 7.201 | 12.205 |
| 41 | 1,245,100 | 18.984 | 25.698 | 27.473 | 29.248 | 31.023 | 32.798 | 7.100 | 12.033 |
| 42 | 1,340,900 | 20.368 | 27.082 | 28.822 | 30.563 | 32.303 | 34.044 | 6.962 | 11.800 |
| 43 | 1,441,900 | 21.827 | 28.512 | 30.209 | 31.906 | 33.603 | 35.300 | 6.788 | 11.505 |
| 44 | 1,548,200 | 23.362 | 29.988 | 31.633 | 33.278 | 34.922 | 36.567 | 6.579 | 11.151 |
| 45 | 1,660,000 | 24.977 | 31.511 | 33.095 | 34.679 | 36.263 | 37.846 | 6.335 | 10.738 |
| 46 | 1,777,500 | 26.674 | 33.083 | 34.597 | 36.111 | 37.625 | 39.139 | 6.057 | 10.266 |
| 47 | 1,900,700 | 28.454 | 34.700 | 36.136 | 37.572 | 39.009 | 40.445 | 5.745 | 9.737 |
| 48 | 2,029,800 | 30.319 | 36.365 | 37.825 | 39.284 | 40.744 | 42.204 | 5.839 | 9.896 |
| 49 | 2,164,900 | 32.270 | 38.076 | 39.438 | 40.799 | 42.160 | 43.521 | 5.445 | 9.228 |
| 50 | 2,306,100 | 34.310 | 39.835 | 41.089 | 42.344 | 43.598 | 44.853 | 5.018 | 8.506 |
| 51 | 2,453,600 | 36.440 | 41.640 | 42.780 | 43.920 | 45.060 | 46.200 | 4.560 | 7.729 |
| 52 | 2,607,500 | 38.663 | 43.492 | 44.506 | 45.520 | 46.534 | 47.548 | 4.055 | 6.874 |
| 53 | 2,767,900 | 40.980 | 45.391 | 46.268 | 47.144 | 48.021 | 48.897 | 3.506 | 5.943 |
| 54 | 2,935,000 | 43.394 | 47.337 | 48.069 | 48.800 | 49.532 | 50.263 | 2.926 | 4.959 |
| 55 | 3,108,900 | 45.905 | 49.331 | 49.906 | 50.481 | 51.057 | 51.632 | 2.302 | 3.902 |
| 56 | 3,289,700 | 48.517 | 51.371 | 51.898 | 52.425 | 52.952 | 53.480 | 2.109 | 3.575 |
| 57 | 3,477,600 | 51.231 | 53.458 | 53.927 | 54.396 | 54.865 | 55.333 | 1.875 | 3.179 |
| 58 | 3,672,600 | 54.048 | 55.592 | 55.992 | 56.392 | 56.793 | 57.193 | 1.601 | 2.714 |
| 59 | 3,874,900 | 56.970 | 57.772 | 57.977 | 58.183 | 58.388 | 58.593 | 0.821 | 1.392 |
| 60 | 4,084,700 | 60.000 | 60.000 | 60.000 | 60.000 | 60.000 | 60.000 | 0.000 | 0.000 |

Each milestone cell gives the actual character level plus XP earned within it, at the first whole XP that reaches the percentage.

| Monster / quest | 25% reached | 50% reached | 75% reached | Max |Δ| vs 50/50 | At actual level | Mean |Δ| vs 50/50 | Max Δ percentage points |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 100/0 | 32 + 21,935 XP | 44 + 37,579 XP | 52 + 148,494 XP | 3.632 | 39 | 2.215 | 6.156 |
| 75/25 | 30 + 29,201 XP | 43 + 21,737 XP | 52 + 67,749 XP | 1.816 | 39 | 1.107 | 3.078 |
| 50/50 | 28 + 36,113 XP | 41 + 91,235 XP | 51 + 127,947 XP | 0.000 | — | 0.000 | 0.000 |
| 25/75 | 27 + 19,750 XP | 40 + 53,087 XP | 51 + 19,865 XP | 1.816 | 39 | 1.107 | 3.078 |
| 0/100 | 25 + 21,140 XP | 39 + 11,445 XP | 50 + 43,484 XP | 3.632 | 39 | 2.215 | 6.156 |

## Interpretation and limitations

- **Normalization removes the scale of the reward units.** Multiplying all rewards in one source by any positive constant divides every equivalent count and its total by the same constant. The change cancels exactly. There is no preference for quests simply because one quest awards more XP than one kill. Changes in the relative rewards *between levels* survive normalization.
- **Proportional rewards would make the weighting irrelevant.** If Q(i) = c × M(i) for every level, J(i) = K(i) / c. Its normalization then gives identical weights, interpolation and cumulative progression at any blend. The observed ratio spread explains why the current curves differ.
- **Weighting after normalization gives the control its stated meaning.** With a monster weight w, the progression is w × P_M + (1 − w) × P_Q. Weighting equivalent counts before normalizing would silently turn w into w × sum(K) / (w × sum(K) + (1 − w) × sum(J)), which depends on the units and absolute reward magnitudes.
- **The display is history-independent at fixed actual level and XP.** A dungeon player and a quester with the same level and XP see the same value. This does not establish that they faced equal effort or reached the same fraction of their eventual playtime. Route choice, downtime, group play, travel, rested XP and other bonuses affect real leveling. The stated weighting is not an empirically measured player-mix parameter.
- **The datasets are reference inputs with known limitations.** The monster formula describes a standard base kill, while observed kills can differ. Quest medians pool heterogeneous quests of the same quest level and do not account for availability, completion time, eligibility gaps, or player-level offsets. Unflagged repeatables, sparse samples and coverage may move individual medians. A median of awards is not a measurement of XP per hour.
- **No evidence here supports changing the blend.** These tables measure sensitivity. Equal weighting is a transparent midpoint and minimizes the worst difference from either extreme when there is no preferred reference. The current inputs do not establish that one extreme or another fixed weight would improve validity.
- **Validate the static inputs before changing the formulas.** Future work could publish sample counts per quest level, compare medians from independent sources for the same client build, and check how sensitive the curve is to levels with unusual rewards. Those checks can be done without collecting individual player statistics.

## Reproducible checks and correction

- The independent reference uses exact rational per-XP slopes computed from the Lua-exported dataset. It checked the 4,084,700 XP total, 414 production samples, every XP-bar interval across 60 level milestones and 101 percent milestones per method, and both display mappings at all three precisions. Each display must be at or below the exact value and within one displayed unit. The Lua tests also check every decimal cutoff and just below it.
- The actual Lua implementation was checked at **4,084,701 whole-XP states** for strict increase in both methods and correct earned XP. Both representations of every actual-level transition matched exactly. Fractional XP samples verify interpolation. Thresholds were checked at the first qualifying whole XP and one XP before it.
- Scaling the entire monster and quest series by different constants preserved progression. Synthetic proportional reward curves produced identical normalized results at all five weights. The exact reference checked these properties independently of the Lua production cases.
- The audit found that 0.7.17 assumed valid bundled rewards. Missing values could cause a Lua error, and zero rewards could lead to division by zero and non-finite progress. The calculation now withholds Reward-Adjusted Level when the bundled reward data is invalid and still computes Raw XP. Invalid base XP requirements withhold both calculations. A positive fractional median remains valid. The bundled values, formulas and 50/50 weighting are the same.

From the repository root, run `node tools/validate-math.js` with Node.js 18+ and a local Lua interpreter. Add `--check` to verify the generated README section, charts and report without writing them. Set `TRUELEVEL_LUA` to the Lua executable path if needed or supply a compatible local `lua.vm.js` via `TRUELEVEL_LUA_VM`. The validator uses bundled data and runs offline. [Lua checks](../tests/math-probe.lua) · [Production mathematics](../TrueLevel/Progression.lua)
