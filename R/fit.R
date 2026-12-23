# The location-scale model, fitted with glmmTMB.
#
#   mean part:   outcome ~ 1 + (1 | id)      person levels
#   scale part:  log SD  ~ 1 + (1 | id)      person fluctuation
#
# glmmTMB puts the scale part on the log SD. log variance = 2 * log SD, so
# both scale terms are doubled below.

fit_location_scale <- function(data, outcome = c("eta", "item_mean")) {
  outcome <- match.arg(outcome)
  warnings_seen <- character()

  fit <- tryCatch(
    withCallingHandlers(
      glmmTMB::glmmTMB(
        reformulate("1 + (1 | id)", response = outcome),
        dispformula = ~ 1 + (1 | id),
        family = gaussian(),
        data = data
      ),
      warning = function(w) {
        warnings_seen <<- c(warnings_seen, conditionMessage(w))
        invokeRestart("muffleWarning")
      }
    ),
    error = function(e) e
  )

  result <- data.frame(
    outcome = outcome,
    intercept = NA_real_, sd_level = NA_real_,
    typical_variance = NA_real_, spread_logvar = NA_real_,
    failed = TRUE, message = ""
  )
  if (inherits(fit, "error")) {
    result$message <- conditionMessage(fit)
    return(result)
  }

  vc <- glmmTMB::VarCorr(fit)
  result$intercept <- glmmTMB::fixef(fit)$cond[[1]]
  result$sd_level <- attr(vc$cond$id, "stddev")[[1]]
  result$typical_variance <- exp(2 * glmmTMB::fixef(fit)$disp[[1]])
  result$spread_logvar <- 2 * attr(vc$disp$id, "stddev")[[1]]
  # Failed means: an error, an optimizer that did not converge, or a Hessian
  # that is not positive definite (often a spread estimated at zero).
  result$failed <- fit$fit$convergence != 0 || !isTRUE(fit$sdr$pdHess)
  result$message <- paste(unique(warnings_seen), collapse = " | ")
  result
}

# Simulate one dataset and fit both outcomes to it.
run_one <- function(reliability, rep, seed) {
  data <- simulate_dataset(reliability, seed)
  fits <- rbind(fit_location_scale(data, "eta"),
                fit_location_scale(data, "item_mean"))
  cbind(data.frame(reliability, rep, seed), fits)
}

# Run a whole design in parallel. PSOCK workers, so it also works on Windows.
run_design <- function(design, cores = max(1, parallel::detectCores() - 1)) {
  cl <- parallel::makePSOCKcluster(min(cores, nrow(design)))
  on.exit(parallel::stopCluster(cl))
  parallel::clusterExport(cl, "PROJECT_FILES", envir = globalenv())
  parallel::clusterEvalQ(cl, for (f in PROJECT_FILES) source(f))
  rows <- parallel::clusterMap(cl, function(r, k, s) run_one(r, k, s),
                               design$reliability, design$rep, design$seed,
                               .scheduling = "dynamic")
  do.call(rbind, rows)
}
