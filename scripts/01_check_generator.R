# Step 1: with 5,000 people, do the simulated variances match the inputs?
# Each check may miss by up to 4 of its own standard errors, because even a
# correct generator misses a little. With 5,000 people the variance of u has a
# standard error of 0.02, so a value of 1.05 is unremarkable.
source("R/load.R")

n_persons <- 5000
n_rows <- n_persons * N_OCCASIONS

rows <- lapply(seq_along(RELIABILITY), function(k) {
  omega <- RELIABILITY[k]
  psi <- psi_from_reliability(omega)
  d <- simulate_dataset(omega, seed = k, n_persons = n_persons)
  person <- d[!duplicated(d$id), ]
  deviation <- d$eta - d$u
  noise <- as.matrix(d[paste0("y", 1:N_ITEMS)]) - d$eta
  noise_cor <- cor(noise)[upper.tri(diag(N_ITEMS))]
  typical <- abs(d$a) < 0.1   # people whose a_i is near 0

  data.frame(
    reliability = omega,
    check = c("variance of person levels u", "SD of log variance a",
              "correlation of u and a", "mean of eps^2 / exp(a)",
              "item noise variance psi", "largest item noise correlation",
              "reliability of item mean, typical people"),
    input = c(SD_LEVEL^2, SD_LOGVAR, 0, 1, psi, 0, omega),
    simulated = c(var(person$u), sd(person$a), cor(person$u, person$a),
                  mean(deviation^2 / exp(d$a)), mean(noise^2),
                  noise_cor[which.max(abs(noise_cor))],
                  var(deviation[typical]) / var((d$item_mean - d$u)[typical])),
    se = c(SD_LEVEL^2 * sqrt(2 / n_persons), SD_LOGVAR / sqrt(2 * n_persons),
           1 / sqrt(n_persons), sqrt(2 / n_rows),
           psi * sqrt(2 / (n_rows * N_ITEMS)), 1 / sqrt(n_rows),
           omega * sqrt(4 * (1 - omega) / sum(typical)))
  )
})
checks <- do.call(rbind, rows)
checks$ok <- abs(checks$simulated - checks$input) < 4 * checks$se
write.csv(checks, "results/01_generator_check.csv", row.names = FALSE)
print(checks, digits = 3)
if (!all(checks$ok)) stop("The generator does not match its inputs.")
