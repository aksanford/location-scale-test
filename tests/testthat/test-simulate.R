test_that("psi matches the plan's table", {
  expect_equal(round(psi_from_reliability(c(.80, .50, .35)), 2), c(1, 4, 7.43))
})

test_that("a dataset has the planned shape", {
  d <- simulate_dataset(.50, seed = 1)
  expect_equal(nrow(d), 100 * 56)
  expect_equal(as.vector(table(d$id)), rep(56, 100))
  expect_equal(d$item_mean, (d$y1 + d$y2 + d$y3 + d$y4) / 4)
})

test_that("the same seed gives the same data, another seed does not", {
  expect_identical(simulate_dataset(.50, 7), simulate_dataset(.50, 7))
  expect_false(identical(simulate_dataset(.50, 7), simulate_dataset(.50, 8)))
})

test_that("a_i acts on the variance, not the SD", {
  # sd_logvar = 0 and a large sample: within-person variance must be 1
  d <- simulate_dataset(.50, 1, n_persons = 2000, sd_logvar = 0)
  expect_equal(var(d$eta - d$u), 1, tolerance = 0.02)
  # and scaled deviations have variance 1 when people differ
  d <- simulate_dataset(.50, 1, n_persons = 2000, sd_logvar = 1)
  expect_equal(mean((d$eta - d$u)^2 / exp(d$a)), 1, tolerance = 0.02)
})

test_that("a design has unique seeds and is reproducible", {
  design <- make_design(200)
  expect_equal(nrow(design), 600)
  expect_false(anyDuplicated(design$seed) > 0)
  expect_identical(design, make_design(200))
})
