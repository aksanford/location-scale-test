# When item noise looks like volatility

A small simulation about measuring how much people fluctuate. When items are
noisy, how wrong are item-mean scores about within-person variability?

It is a small first step toward asking when the latent variable mixed-effects
location-scale model (Blozis, 2022) is needed. It does not fit
that latent model. It shows the problem the latent model is meant to solve.

## Result

![Estimates by reliability](figures/estimates_by_reliability.png)

Small points are single datasets, large points are averages over 200. Crosses
are the values worked out from the model before any fitting.

| Reliability | Outcome | Typical variance (truth 1) | Spread of log variance (truth 0.5) |
|---|---|---|---|
| .80 | True factor score | 1.001 (+0.001, 0.003) | 0.489 (-0.011, 0.003) |
| .80 | Item mean | 1.275 (+0.275, 0.004) | 0.386 (-0.114, 0.002) |
| .50 | True factor score | 0.998 (-0.002, 0.004) | 0.494 (-0.006, 0.003) |
| .50 | Item mean | 2.061 (+1.061, 0.004) | 0.246 (-0.254, 0.002) |
| .35 | True factor score | 1.001 (+0.001, 0.004) | 0.490 (-0.010, 0.003) |
| .35 | Item mean | 2.940 (+1.940, 0.005) | 0.177 (-0.323, 0.002) |

Cells are the average estimate, with bias and its Monte Carlo standard error in
brackets. None of the 1,200 fits failed. RMSE is in `results/03_summary.csv`.

Item means make two errors in opposite directions:

- **Average fluctuation looks too large**, because item noise is added to
  everyone's variance. At reliability .50 it looks about twice its true size.
- **Differences between people look too small**, because the same noise is added
  to steady and volatile people alike. At .50 the spread is about half its true
  size.

The benchmark is close but not perfect. With the true factor score, the spread
averages about 0.49, not 0.50. This looks like the usual small-sample bias of
maximum likelihood: with 500 people instead of 100, the shortfall drops from
about 0.009 to 0.003 (Monte Carlo standard error about 0.002 for each). That
check was added after seeing the results (`scripts/06_sample_size_check.R`).

## Simulated data

Each dataset has 100 people, 56 occasions and 4 items:

```
y_jti  = eta_ti + delta_jti     delta_jti ~ N(0, psi)
eta_ti = u_i + eps_ti           eps_ti    ~ N(0, exp(a_i))
u_i ~ N(0, 1)                   a_i       ~ N(0, 0.5^2)
```

The second argument of N is a variance. Item noise is set by reliability omega
for the typical person's item mean: psi = 4(1 - omega) / omega.

Both outcomes, the true factor score `eta` and the item mean, get the same
model in glmmTMB: `y ~ 1 + (1|id), dispformula = ~ 1 + (1|id)`. glmmTMB reports
log SDs, so the scale terms are doubled to get log variance.

**Why the item mean goes wrong.** Averaging 4 items leaves noise with variance
psi/4, so person i's item mean has within-person variance exp(a_i) + psi/4. The
model sees log(exp(a_i) + psi/4) where it should see a_i. The added constant
raises the average, and it matters more for steady people than for volatile
ones, so it squeezes people together. `R/expected.R` turns this into the
crosses in the figure.

## Optional correction

`scripts/05_corrected_model.R` fits the item mean again in brms, this time
telling the model how much item noise to remove (`sem` = sqrt(psi/4)):

```r
bf(m | se(sem, sigma = TRUE) ~ 1 + (1 | p | id), sigma ~ 1 + (1 | p | id))
```

On the first 10 datasets of the full run at reliability .50, the spread of log
variance (truth 0.5) averaged:

| Fit | Average spread | Range over 10 datasets |
|---|---|---|
| True factor score | 0.50 | 0.44 to 0.56 |
| Item mean, uncorrected | 0.26 | 0.19 to 0.32 |
| Item mean, corrected | 0.52 | 0.38 to 0.62 |

The 95% intervals contained 0.5 in 8 of the 10 datasets. The two misses were
narrow, and 10 datasets are too few to judge coverage. The corrected estimates
also vary more between datasets than the uncorrected ones do: that is the cost
of removing the noise. There were no divergent transitions, but the largest
R-hat was 1.03 with 4 chains of 2,000 iterations, so longer chains are needed
before leaning on any single interval.

## Exploratory check

[Occasions by reliability](exploratory/occasions_by_reliability/README.md) asks
what happens when people have few occasions as well as noisy items. It is
separate from the core study above. In short: few occasions make people look
more different in how much they fluctuate, noisy items make them look more
alike, and a location-scale model fitted to the item mean fixes the first but
not the second.

## Run it

Needs R and, from the repo root:

```
Rscript install.R
Rscript tests/testthat.R
Rscript scripts/01_check_generator.R   # 5,000 people, compared with the inputs
Rscript scripts/02_pilot.R             # 20 datasets per level, stops on a miss
Rscript scripts/03_full_run.R          # 200 per level, a few minutes
Rscript scripts/04_figure.R
Rscript scripts/05_corrected_model.R   # optional, needs brms and a C++ compiler
Rscript scripts/06_sample_size_check.R # optional
```

In RStudio, open `location-scale-test.Rproj` and source the scripts in order.
`R/` holds the functions, `scripts/` the steps, `results/` every estimate with
its seed. The saved results used the versions in `results/session_info.txt`.

## What this does not show

- The corrected model treats the item noise as known. Real data would need it
  estimated from a measurement model, which is what the latent and two-stage
  models do.
- No autocorrelation, missed prompts, unequal loadings, covariates, or
  correlation between level and fluctuation.
- The model fitted to `eta` is the model that generated it, so the benchmark is
  a best case.

## References

Blozis, S. A. (2022). A latent variable mixed-effects location scale model with
an application to daily diary data. *Psychometrika, 87*, 1548–1570.

Blozis, S. A., & Lai, M. H. C. (2024). A two-stage approach to a latent variable
mixed-effects location-scale model. In *Quantitative Psychology* (pp. 37–43).
Springer.
