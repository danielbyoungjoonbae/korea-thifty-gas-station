plot_markups <- function(results, brand_order, path) {
  png(path, width = 1560, height = 850, res = 150, bg = "#FFFFFF")
  on.exit(dev.off(), add = TRUE)

  ink <- "#183047"
  muted <- "#4D6576"
  grid <- "#DCE5EC"
  brand_colors <- ifelse(brand_order == "Thrifty", "#087D75", "#335D81")
  positions <- rev(seq_along(brand_order))
  ticks <- pretty(range(results$markup_percent), n = 5)
  limits <- range(ticks) + c(-0.8, 0.8)

  par(mar = c(5.5, 6.5, 5.5, 2), family = "sans", fg = ink)
  plot.new()
  plot.window(xlim = limits, ylim = c(0.5, length(positions) + 0.5), xaxs = "i")
  abline(v = ticks, col = grid)
  axis(1, at = ticks, labels = paste0(ticks, "%"), tick = FALSE, col.axis = muted)
  axis(2, at = positions, labels = brand_order, tick = FALSE, las = 1, col.axis = ink)

  for (i in seq_along(brand_order)) {
    marks <- results$markup_percent[results$brand == brand_order[i]]
    y <- positions[i] + seq(-0.17, 0.17, length.out = length(marks))
    points(marks, y, pch = 16, col = adjustcolor(brand_colors[i], alpha.f = 0.54), cex = 0.82)
    points(mean(marks), positions[i], pch = 21, bg = brand_colors[i], col = "white", cex = 1.55, lwd = 1.2)
  }

  mtext("Illustrative markups by gasoline brand", side = 3, line = 3.3,
        adj = 0, font = 2, cex = 1.49, col = ink)
  mtext(sprintf("Synthetic markets across %d districts", length(unique(results$district_id))),
        side = 3, line = 1.55, adj = 0, cex = 0.97, col = muted)
  mtext("Markup as a share of price", side = 1, line = 2.2, cex = 1, col = ink)
  mtext("Small dots show individual districts. Large dots show unweighted brand means.",
        side = 1, line = 4.35, adj = 0, cex = 0.76, col = muted)
}
