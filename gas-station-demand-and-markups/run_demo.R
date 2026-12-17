# Run from the project root: Rscript run_demo.R
source("demand.R")
source("plot_markups.R")

# Load gas station (station-level) data
stations <- read.csv("stations.csv")
# Read demographic data
data_demograph <- read.csv("districts.csv")
brands <- read.csv("brand_weights.csv")

stopifnot(
  !anyDuplicated(stations$station_id),
  !anyDuplicated(data_demograph$district_id),
  !anyDuplicated(brands$brand),
  all(stations$district_id %in% data_demograph$district_id),
  all(stations$brand %in% brands$brand),
  all(stations$price > 0),
  all(stations$self_service %in% c(0, 1)),
  all(data_demograph$outside_share > 0 & data_demograph$outside_share < 1),
  all(brands$brand_weight > 0)
)

# Identify different markets (each district is a market)
# Average price and share of self-service stations for brand j in each district
markets <- aggregate(
  cbind(avg_price = price, self_service_share = self_service) ~ district_id + brand,
  data = stations,
  FUN = mean
)
counts <- aggregate(station_id ~ district_id + brand, stations, length)
names(counts)[names(counts) == "station_id"] <- "station_count"
markets <- merge(markets, counts, by = c("district_id", "brand"))
markets <- merge(markets, brands, by = "brand")
markets <- merge(markets, data_demograph[c("district_id", "outside_share")], by = "district_id")
# Market shares
markets$availability_weight <- markets$station_count * markets$brand_weight
markets$target_share <- (1 - markets$outside_share) * markets$availability_weight /
  ave(markets$availability_weight, markets$district_id, FUN = sum)
markets <- markets[order(markets$district_id, match(markets$brand, brands$brand)), ]

# Calibrated parameter values for the synthetic demo
theta <- list(
  alpha = -3.6, beta = 0.50,
  Delta_p = 0.12, Sigma_p = -0.30,
  Delta_x = 0.18, Sigma_x = -0.10
)

set.seed(2025)
markup_results <- lapply(split(markets, markets$district_id), function(md) {
  district <- data_demograph[match(md$district_id[1], data_demograph$district_id), ]
  demo <- simulate_households(district, theta)
  fit_market(md, demo)
})
markup_df <- do.call(rbind, markup_results)

write.csv(markup_df, "illustrative_markups.csv", row.names = FALSE)
plot_markups(markup_df, brands$brand, "illustrative-markups.png")

cat(sprintf(
  "Fitted %d brand-district observations across %d districts. Maximum share error: %.2e.\n",
  nrow(markup_df), length(unique(markup_df$district_id)),
  max(abs(markup_df$target_share - markup_df$fitted_share))
))
