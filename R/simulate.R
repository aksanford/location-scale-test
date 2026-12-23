# Data generator for the simulation plan.
#
#   y_jti  = eta_ti + delta_jti,   delta_jti ~ N(0, psi)
#   eta_ti = u_i + eps_ti,         eps_ti    ~ N(0, exp(a_i))
#   u_i ~ N(0, 1),                 a_i       ~ N(0, 0.5^2)
#
# psi, exp(a_i) and exp(0) = 1 are variances, not SDs.

N_PERSONS <- 100
N_OCCASIONS <- 56
N_ITEMS <- 4
SD_LEVEL <- 1      # SD of u_i, the person levels
SD_LOGVAR <- 0.5   # SD of a_i, the number to recover
RELIABILITY <- c(0.80, 0.50, 0.35)

# Item noise variance that gives the typical person (a_i = 0, true
# within-person variance 1) an item mean with reliability omega:
#   omega = 1 / (1 + psi / n_items)
psi_from_reliability <- function(omega, n_items = N_ITEMS) {
  stopifnot(omega > 0, omega <= 1)
  n_items * (1 - omega) / omega
}

# One dataset, one row per person and occasion. Alongside the two outcomes it
# keeps the true person values (u, a), which real data would never have.
simulate_dataset <- function(omega, seed,
                             n_persons = N_PERSONS,
                             n_occasions = N_OCCASIONS,
                             n_items = N_ITEMS,
                             sd_level = SD_LEVEL,
                             sd_logvar = SD_LOGVAR) {
  set.seed(seed)
  psi <- psi_from_reliability(omega, n_items)
  n_rows <- n_persons * n_occasions

  u <- rnorm(n_persons, 0, sd_level)
  a <- rnorm(n_persons, 0, sd_logvar)
  id <- rep(seq_len(n_persons), each = n_occasions)

  # rnorm() takes an SD, so a variance of exp(a) becomes exp(a / 2).
  eta <- u[id] + rnorm(n_rows, 0, exp(a[id] / 2))

  delta <- matrix(rnorm(n_rows * n_items, 0, sqrt(psi)), n_rows, n_items)
  items <- eta + delta
  colnames(items) <- paste0("y", seq_len(n_items))

  data.frame(
    id = factor(id),
    occasion = rep(seq_len(n_occasions), times = n_persons),
    u = u[id],
    a = a[id],
    eta = eta,
    items,
    item_mean = rowMeans(items)
  )
}

# One row per dataset, each with its own saved seed. Levels get different
# seeds, so their datasets are independent.
make_design <- function(n_reps, reliability = RELIABILITY, master_seed = 20261223) {
  design <- expand.grid(rep = seq_len(n_reps), reliability = reliability)
  set.seed(master_seed)
  design$seed <- sample.int(.Machine$integer.max, nrow(design))
  stopifnot(!anyDuplicated(design$seed))
  design[c("reliability", "rep", "seed")]
}
