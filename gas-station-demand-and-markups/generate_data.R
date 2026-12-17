# Run from the project root with Rscript generate_data.R.
# All station records and district characteristics are invented.
set.seed(816)

brands <- data.frame(
  brand = c("Brand A", "Brand B", "Brand C", "Brand D", "Thrifty"),
  brand_weight = c(0.28, 0.24, 0.23, 0.20, 0.05)
)
districts <- data.frame(
  district_id = sprintf("D%02d", 1:12),
  household_count = sample(450:750, 12),
  mean_income = round(runif(12, 35000, 65000)),
  outside_share = round(runif(12, 0.14, 0.26), 3)
)
districts$vehicle_count <- round(districts$household_count * runif(12, 0.55, 0.79))

rows <- vector("list", nrow(districts) * nrow(brands))
price_offset <- c(0.030, 0.015, 0, -0.010, -0.085)
self_service_rate <- c(0.45, 0.55, 0.50, 0.60, 0.78)
district_price <- rnorm(nrow(districts), sd = 0.035)
row <- 0L

for (district in seq_len(nrow(districts))) {
  # The program alternative is available in six of the twelve fictional markets.
  available <- if (district %% 2 == 0) seq_len(nrow(brands)) else 1:4
  for (brand in available) {
    n_stations <- if (brand == 5L) sample(1:3, 1) else sample(3:7, 1)
    self_service <- rbinom(n_stations, 1, self_service_rate[brand])
    price <- 1.45 + district_price[district] + price_offset[brand] -
      0.025 * self_service + rnorm(n_stations, sd = 0.022)
    row <- row + 1L
    rows[[row]] <- data.frame(
      district_id = districts$district_id[district],
      brand = brands$brand[brand],
      price = round(price, 3),
      self_service = self_service
    )
  }
}

stations <- do.call(rbind, rows[seq_len(row)])
stations$station_id <- sprintf("S%03d", seq_len(nrow(stations)))
stations <- stations[c("station_id", "district_id", "brand", "price", "self_service")]

write.csv(stations, "stations.csv", row.names = FALSE)
write.csv(districts, "districts.csv", row.names = FALSE)
write.csv(brands, "brand_weights.csv", row.names = FALSE)
