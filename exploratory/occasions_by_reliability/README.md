# Exploratory check: occasions by reliability

**This is exploratory. It is separate from the core study, and nothing in the
core study depends on it.**

Few occasions make people look more different in how much they fluctuate. Noisy
items make them look more alike. A location-scale model fitted to the item mean
fixes the first problem but not the second.

![Spread by occasions and reliability](sweep.png)

The dashed line is the true spread, 0.50. Bars are 2 Monte Carlo standard errors
either way, often smaller than the points.

## Results

Each cell is the spread from raw per-person SDs / from the location-scale model,
averaged over 50 datasets. "Limit" is the spread that item noise alone would
leave with unlimited occasions.

| Reliability | Limit | 7 occasions | 14 | 28 | 56 | 112 |
|---|---|---|---|---|---|---|
| 1.00 | 0.50 | 0.58 / 0.48 | 0.54 / 0.49 | 0.52 / 0.49 | 0.50 / 0.49 | 0.50 / 0.50 |
| 0.80 | 0.38 | 0.49 / 0.39 | 0.43 / 0.38 | 0.40 / 0.38 | 0.39 / 0.38 | 0.39 / 0.38 |
| 0.65 | 0.32 | 0.44 / 0.31 | 0.38 / 0.32 | 0.35 / 0.32 | 0.33 / 0.32 | 0.33 / 0.32 |
| 0.50 | 0.26 | 0.41 / 0.27 | 0.33 / 0.27 | 0.30 / 0.26 | 0.28 / 0.26 | 0.27 / 0.26 |

Monte Carlo standard errors are at most 0.007. None of the fits failed.

- **Few occasions raise the raw spread at every reliability**, because a
  person's SD is itself estimated with error. Only with perfect items does this
  push it clearly above the truth.
- **Item noise lowers it, and usually matters more.** Below
  reliability 1.00, every raw spread but one (next point) is clearly under 0.50.
- **The two errors can cancel.** At reliability .80 with 7 occasions the raw
  spread is 0.49. It looks right for the wrong reasons.
- **The model lands near the limit, not the truth.** It removes the sampling
  error from few occasions. With only an item mean to work from, it cannot tell
  item noise from real fluctuation.
- **Estimated person scores spread less still**, because they are shrunken
  toward the average: 0.19 at reliability .50 with 7 occasions.

## How it differs from the core study

- **Scale.** Spread here is the SD of the log within-person **SD**. The core
  study uses log **variance**, which is twice as large. So 0.50 here equals 1.00
  there, and people differ more here than in the core study.
- **Design.** 100 people, 5 items (4 in the core study), and a correlation of
  0.30 between level and log SD (0 in the core study). Reliability is again
  defined for the typical person's item mean.
- **Model.** The table uses the correlated location-scale model, fitted by
  maximum likelihood with numerical integration in base R (`fit_exact`). The
  core study's glmmTMB model cannot include that correlation and approximates
  the likelihood. It gives nearly the same answers from 14 occasions up, but
  lower ones at 7 occasions (0.45 against 0.48 at reliability 1.00). It is in
  the `glmmTMB` column of `summary.csv`.

## Run it

From the repo root, in about 3 minutes on 4 cores:

```
Rscript exploratory/occasions_by_reliability/sweep.R
Rscript exploratory/occasions_by_reliability/figure.R
```

`estimates.csv` has every estimate with its seed, and `summary.csv` the averages.
