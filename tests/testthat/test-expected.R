test_that("expected values match the plan's table", {
  got <- t(sapply(c(.80, .50, .35), expected_item_mean))
  expect_equal(unname(round(got[, "typical_variance"], 2)), c(1.28, 2.06, 2.94))
  expect_equal(unname(round(got[, "spread_logvar"], 2)), c(0.40, 0.25, 0.18))
})

test_that("with perfect items, nothing is distorted", {
  expect_equal(unname(expected_item_mean(1)), c(1, 0.5), tolerance = 1e-6)
})
