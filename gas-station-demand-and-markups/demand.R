# Simulate consumers by district
simulate_households <- function(district, theta) {
  # National-level Gini coefficient and implied sigma for log-normal income
  gini <- 0.39
  sigma <- sqrt(2) * qnorm((gini + 1) / 2)
  avg_income <- district$mean_income
  N <- district$household_count

  # Target log-normal mean
  mu_i <- log(avg_income) - sigma^2 / 2
  earnings_i <- rlnorm(N, meanlog = mu_i, sdlog = sigma)

  # Allocate cars by income share
  C <- district$vehicle_count
  car_i <- as.vector(rmultinom(1, size = C, prob = earnings_i))
  relative_income <- log(earnings_i / 45000)

  # Consumer-specific slopes. The price slope stays negative for every draw.
  beta_p <- theta$alpha * exp(theta$Sigma_p * relative_income + theta$Delta_p * (car_i > 0))
  beta_x <- theta$beta + theta$Delta_x * (car_i > 0) + theta$Sigma_x * relative_income
  data.frame(beta_p = beta_p, beta_x = beta_x)
}

choice_probabilities <- function(delta, price, x, demo) {
  util <- outer(demo$beta_p, price) + outer(demo$beta_x, x)
  util <- cbind(0, sweep(util, 2, delta, "+")) # Outside-option utility is zero.

  # Log-sum-exp for numerical stability
  maxu <- apply(util, 1, max)
  expu <- exp(util - maxu)
  probs <- expu / rowSums(expu)
  probs[, -1, drop = FALSE]
}

# Predicted shares: random coefficients on price and self-service share
predicted_shares <- function(delta, price, x, demo) {
  colMeans(choice_probabilities(delta, price, x, demo))
}

# Contraction mapping to invert shares
invert_shares <- function(delta_init, s_obs, price, x, demo,
                          tol = 1e-10, max_iter = 2000L) {
  delta <- delta_init
  for (iter in seq_len(max_iter)) {
    s_pred <- predicted_shares(delta, price, x, demo)
    if (max(abs(s_obs - s_pred)) < tol) {
      return(list(delta = delta, s_pred = s_pred, iterations = iter))
    }
    delta <- delta + log(s_obs) - log(s_pred)
  }
  stop("Share inversion did not converge in ", max_iter, " iterations")
}

# Share-price Jacobian ds_j/dp_k. Hold fitted mean utilities fixed.
compute_jacobian <- function(probs, demo) {
  weighted <- probs * demo$beta_p
  own_term <- diag(colMeans(weighted), nrow = ncol(probs))
  own_term - crossprod(probs, weighted) / nrow(demo)
}

fit_market <- function(md, demo) {
  s_obs <- md$target_share
  price <- md$avg_price
  x <- md$self_service_share
  s_outside <- 1 - sum(s_obs)
  stopifnot(all(s_obs > 0), s_outside > 0)

  # STEP 1: Invert shares to get delta for each market
  delta0 <- log(s_obs) - log(s_outside)
  demand <- invert_shares(delta0, s_obs, price, x, demo)
  probs <- choice_probabilities(demand$delta, price, x, demo)

  # STEP 2: Compute markups under Bertrand competition
  D <- compute_jacobian(probs, demo)
  own_derivative <- diag(D)

  # Each brand is a single-product firm within a district.
  # The first-order condition is s_j + (p_j - c_j) ds_j/dp_j = 0.
  mu <- -s_obs / own_derivative
  implied_cost <- price - mu
  stopifnot(all(own_derivative < 0), all(implied_cost > 0))

  # Attach the markup and Lerner index
  transform(
    md,
    fitted_share = demand$s_pred,
    fitted_mean_utility = demand$delta,
    own_price_elasticity = own_derivative * price / demand$s_pred,
    illustrative_markup = mu,
    implied_marginal_cost = implied_cost,
    markup_percent = 100 * mu / price,
    inversion_iterations = demand$iterations
  )
}
