# EXPLORATORY: draws the sweep's figure from summary.csv. Run from the repo root.
library(ggplot2)

FOLDER <- "exploratory/occasions_by_reliability"
results <- read.csv(file.path(FOLDER, "summary.csv"))
panels <- c("Raw per-person SDs", "Location-scale model")
long <- rbind(
  data.frame(results[c("reliability", "occasions")], panel = panels[1],
             spread = results$raw, mcse = results$raw_mcse),
  data.frame(results[c("reliability", "occasions")], panel = panels[2],
             spread = results$model, mcse = results$model_mcse))
long$panel <- factor(long$panel, panels)
levels_r <- sort(unique(long$reliability), decreasing = TRUE)
long$Reliability <- factor(sprintf("%.2f", long$reliability), sprintf("%.2f", levels_r))

figure <- ggplot(long, aes(occasions, spread, color = Reliability, shape = Reliability)) +
  geom_hline(aes(yintercept = 0.5, linetype = "Truth"), color = "grey30") +
  geom_line() +
  geom_linerange(aes(ymin = spread - 2 * mcse, ymax = spread + 2 * mcse),
                 show.legend = FALSE) +
  geom_point(size = 2.2) +
  facet_wrap(~ panel) +
  scale_x_log10(breaks = c(7, 14, 28, 56, 112)) +
  scale_y_continuous(limits = c(0, NA), expand = expansion(c(0, 0.05))) +
  scale_color_manual(values = c("#08306B", "#2171B5", "#D55E00", "#7F2704")) +
  scale_shape_manual(values = c(16, 17, 15, 18)) +
  scale_linetype_manual(values = c(Truth = "dashed")) +
  labs(x = "Occasions per person (log scale)",
       y = "Spread of log SD across people", linetype = NULL) +
  theme_classic(base_size = 10) +
  theme(legend.position = "bottom", strip.background = element_blank(),
        strip.text = element_text(hjust = 0, size = 10))
ggsave(file.path(FOLDER, "sweep.png"), figure, width = 7.2, height = 3.8, dpi = 300)
