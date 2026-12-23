# The one figure: estimate against reliability, with a line at the truth.
# Small points are single datasets, large points are averages over 200.
source("R/load.R")
library(ggplot2)

estimates <- read.csv("results/03_estimates.csv")
estimates <- estimates[!estimates$failed, ]
panels <- c(typical_variance = "Typical within-person variance",
            spread_logvar = "Spread of log variance across people")
outcomes <- c(eta = "True factor score", item_mean = "Item mean")
label <- function(d) {
  d$panel <- factor(panels[d$quantity], panels)
  d$Outcome <- factor(outcomes[d$outcome], outcomes)
  d$x <- factor(sprintf("%.2f", d$reliability), sprintf("%.2f", RELIABILITY))
  d
}

long <- label(do.call(rbind, lapply(QUANTITIES, function(q) {
  data.frame(estimates[c("reliability", "outcome")], quantity = q,
             estimate = estimates[[q]])
})))
targets <- label(expected_table())
targets <- targets[targets$outcome == "item_mean", ]
truth <- data.frame(panel = factor(panels, panels), truth = c(1, SD_LOGVAR))
colors <- c("True factor score" = "#0072B2", "Item mean" = "#D55E00")

figure <- ggplot(long, aes(x, estimate, color = Outcome, shape = Outcome)) +
  geom_hline(data = truth, aes(yintercept = truth, linetype = "Truth"),
             color = "grey30") +
  geom_point(position = position_jitterdodge(jitter.width = 0.25,
                                             dodge.width = 0.6, seed = 1),
             size = 0.6, alpha = 0.3) +
  stat_summary(fun = mean, geom = "point", size = 4.2, color = "white",
               aes(group = Outcome),
               position = position_dodge(width = 0.6), show.legend = FALSE) +
  stat_summary(fun = mean, geom = "point", size = 2.6,
               position = position_dodge(width = 0.6)) +
  geom_point(data = targets, aes(x, expected, fill = "Predicted item mean"),
             inherit.aes = FALSE, shape = 4, size = 2.2, stroke = 0.9,
             color = "black", position = position_nudge(x = 0.36)) +
  facet_wrap(~ panel, scales = "free_y") +
  scale_color_manual(values = colors) +
  scale_linetype_manual(values = c(Truth = "dashed")) +
  scale_y_continuous(limits = c(0, NA), expand = expansion(c(0, 0.05))) +
  labs(x = "Reliability of the item mean", y = "Estimate",
       color = NULL, shape = NULL, fill = NULL, linetype = NULL) +
  guides(color = guide_legend(order = 1), shape = guide_legend(order = 1)) +
  theme_classic(base_size = 10) +
  theme(legend.position = "bottom", strip.background = element_blank(),
        strip.text = element_text(hjust = 0, size = 10))

ggsave("figures/estimates_by_reliability.png", figure,
       width = 7.2, height = 3.8, dpi = 300)
