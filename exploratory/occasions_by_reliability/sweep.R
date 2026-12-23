# EXPLORATORY: not part of the core study (scripts/01 to 04).
#
# Two things distort how different people look in how much they fluctuate:
# few occasions per person and noisy items. This crosses the two.
#
# SCALE: spread here is the SD across people of the log within-person SD.
# The core study uses log VARIANCE, which is twice as large, so 0.50 here
# would be 1.00 there. People differ more here than in the core study.
#
# Run from the repo root:
#   Rscript exploratory/occasions_by_reliability/sweep.R

FOLDER <- "exploratory/occasions_by_reliability"
OCCASIONS <- c(7, 14, 28, 56, 112)
RELIABILITY <- c(1.00, 0.80, 0.65, 0.50)
N_SEEDS <- 50
N_PERSONS <- 100
N_ITEMS <- 5
SPREAD <- 0.50        # true SD of log within-person SD
COR_LEVEL_SCALE <- 0.30

# Noise variance left in the item mean, for a person of median variability
# (within-person SD of 1).
noise_variance <- function(reliability) (1 - reliability) / reliability

# Spread of log SD in the item mean with unlimited occasions: item noise only.
limit_spread <- function(reliability) {
  f <- function(a) 0.5 * log(exp(2 * a) + noise_variance(reliability))
  average <- function(g) {
    integrate(function(a) g(f(a)) * dnorm(a, 0, SPREAD), -8 * SPREAD, 8 * SPREAD,
              rel.tol = 1e-10)$value
  }
  m <- average(identity)
  sqrt(average(function(x) (x - m)^2))
}

simulate_person_means <- function(occasions, reliability, seed) {
  set.seed(seed)
  z1 <- rnorm(N_PERSONS)
  z2 <- rnorm(N_PERSONS)
  level <- z1
  log_sd <- SPREAD * (COR_LEVEL_SCALE * z1 + sqrt(1 - COR_LEVEL_SCALE^2) * z2)
  id <- rep(seq_len(N_PERSONS), each = occasions)
  eta <- level[id] + rnorm(length(id), 0, exp(log_sd[id]))
  # Each item carries N_ITEMS times the noise variance of the item mean.
  item_noise <- matrix(rnorm(length(id) * N_ITEMS, 0,
                             sqrt(N_ITEMS * noise_variance(reliability))),
                       ncol = N_ITEMS)
  data.frame(id = factor(id), y = rowMeans(eta + item_noise))
}

# The correlated location-scale model by maximum likelihood:
#   level_i  = b0 + sd_level * u_i
#   log_sd_i = g0 + sd_scale * z_i,   corr(u_i, z_i) = rho
# Given z, the level integrates out exactly, which leaves one integral over z
# per person. A fine grid handles that. glmmTMB instead uses the Laplace
# approximation, which is less accurate with few occasions.
Z <- seq(-6, 6, length.out = 241)
LOG_WEIGHT <- dnorm(Z, log = TRUE) + log(Z[2] - Z[1])

fit_exact <- function(d) {
  n <- as.vector(table(d$id))
  m <- as.vector(tapply(d$y, d$id, mean))
  ss <- as.vector(tapply(d$y, d$id, function(x) sum((x - mean(x))^2)))

  # Log of likelihood times weight, one row per person, one column per z
  log_joint <- function(par) {
    sd_level <- exp(par[2])
    rho <- tanh(par[5])
    log_sd <- par[3] + exp(par[4]) * Z
    within <- outer(-(n - 1), log_sd) - outer(ss / 2, exp(-2 * log_sd))
    v <- sd_level^2 * (1 - rho^2) + outer(1 / n, exp(2 * log_sd))
    gap <- outer(m, par[1] + rho * sd_level * Z, "-")
    sweep(within - 0.5 * log(v) - gap^2 / (2 * v), 2, LOG_WEIGHT, "+")
  }
  negative_loglik <- function(par) {
    lj <- log_joint(par)
    top <- apply(lj, 1, max)
    -sum(top + log(rowSums(exp(lj - top))))
  }
  log_s <- 0.5 * log(ss / (n - 1))
  start <- c(mean(m), log(sd(m)), mean(log_s), log(0.3), 0)
  fit <- optim(start, negative_loglik, method = "BFGS", control = list(maxit = 500))

  posterior <- log_joint(fit$par)
  posterior <- exp(posterior - apply(posterior, 1, max))
  posterior <- posterior / rowSums(posterior)
  scores <- fit$par[3] + exp(fit$par[4]) * as.vector(posterior %*% Z)
  list(spread = exp(fit$par[4]), rho = tanh(fit$par[5]),
       person_scores = sd(scores), failed = fit$convergence != 0)
}

# The core study's glmmTMB model, for comparison. It cannot correlate level
# with fluctuation. Already on the log SD scale, so nothing is doubled here.
fit_glmmTMB <- function(d) {
  fit <- suppressWarnings(glmmTMB::glmmTMB(
    y ~ 1 + (1 | id), dispformula = ~ 1 + (1 | id), data = d))
  list(spread = attr(glmmTMB::VarCorr(fit)$disp$id, "stddev")[[1]],
       failed = fit$fit$convergence != 0 || !isTRUE(fit$sdr$pdHess))
}

run_cell <- function(occasions, reliability, seed) {
  d <- simulate_person_means(occasions, reliability, seed)
  failure <- function(e) list(spread = NA, rho = NA, person_scores = NA, failed = TRUE)
  exact <- tryCatch(fit_exact(d), error = failure)
  laplace <- tryCatch(fit_glmmTMB(d), error = failure)
  data.frame(occasions, reliability, seed,
             raw = sd(log(tapply(d$y, d$id, sd))),
             model = exact$spread, rho = exact$rho,
             person_scores = exact$person_scores, failed = exact$failed,
             glmmTMB = laplace$spread, glmmTMB_failed = laplace$failed)
}

if (sys.nframe() == 0) {
  design <- expand.grid(rep = seq_len(N_SEEDS), occasions = OCCASIONS,
                        reliability = RELIABILITY)
  set.seed(20261222)
  design$seed <- sample.int(.Machine$integer.max, nrow(design))

  cl <- parallel::makePSOCKcluster(max(1, parallel::detectCores() - 1))
  parallel::clusterExport(cl, c("N_PERSONS", "N_ITEMS", "SPREAD",
                                "COR_LEVEL_SCALE", "noise_variance",
                                "simulate_person_means", "Z", "LOG_WEIGHT",
                                "fit_exact", "fit_glmmTMB", "run_cell"))
  estimates <- do.call(rbind, parallel::clusterMap(
    cl, function(o, r, s) run_cell(o, r, s),
    design$occasions, design$reliability, design$seed,
    .scheduling = "dynamic"))
  parallel::stopCluster(cl)
  write.csv(estimates, file.path(FOLDER, "estimates.csv"), row.names = FALSE)

  cells <- unique(estimates[c("reliability", "occasions")])
  results <- do.call(rbind, lapply(seq_len(nrow(cells)), function(i) {
    cell <- merge(estimates, cells[i, ])
    ok <- cell[!cell$failed, ]
    mcse <- function(x) sd(x) / sqrt(length(x))
    data.frame(cells[i, ], limit = limit_spread(cells$reliability[i]),
               raw = mean(cell$raw), raw_mcse = mcse(cell$raw),
               model = mean(ok$model), model_mcse = mcse(ok$model),
               person_scores = mean(ok$person_scores),
               n_failed = sum(cell$failed),
               glmmTMB = mean(cell$glmmTMB[!cell$glmmTMB_failed]),
               glmmTMB_n_failed = sum(cell$glmmTMB_failed))
  }))
  write.csv(results, file.path(FOLDER, "summary.csv"), row.names = FALSE)
  print(results, digits = 2, row.names = FALSE)
}
