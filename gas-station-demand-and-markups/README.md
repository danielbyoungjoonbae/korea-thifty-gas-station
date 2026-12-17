# Korea’s Thrifty Gas Stations

Korea’s Thrifty Gas Stations program motivates an industrial organization question. How might a lower-priced retail alternative affect competition in local gasoline markets? This demo focuses on the first step toward answering it: turning station records into a demand model and using its price derivatives to calculate illustrative markups.

The input data are synthetic. The demo covers 12 fictional districts, four incumbent brands, and a Thrifty alternative available in six districts.

![Illustrative markups by gasoline brand across synthetic districts](illustrative-markups.png)

## Run the demo

From the project folder, run:

```sh
Rscript run_demo.R
```

The main workflow uses base R. It reads the three input CSVs, writes the brand-by-district results to `illustrative_markups.csv`, and regenerates the figure above. The included data can also be regenerated with `Rscript generate_data.R`.

For the Stata version of the data-prep step, run `do prepare_markets.do` from the project folder in Stata 17 or newer. It writes `market_inputs_stata.csv`, with the same market inputs computed by R.

## From station records to markups

1. **Construct local markets.** Aggregate station prices and self-service indicators by brand and district. Multiply each brand’s local station count by a synthetic brand weight, then normalize the weights to the district’s specified inside share. The supplied outside share accounts for the remaining choice probability.
2. **Fit demand.** Simulate household incomes and allocate vehicles using income-weighted draws. In a logit model with household-specific price and self-service slopes, use a contraction mapping to recover brand–district mean utilities that match the constructed shares. The demand slopes are calibrated inputs.
3. **Recover markups.** Compute the model’s share-price Jacobian at the fitted utilities. Treat each brand as a single-product price setter within each district and recover its markup as the negative ratio of its share to its own-price share derivative. The figure shows this markup as a percentage of price. Districts receive equal weight in each brand’s mean.

The CSV reports target and fitted shares, own-price elasticities, illustrative markups, and implied marginal costs. The figure shows the implications of one synthetic baseline under these assumptions. Estimating the program’s impact would require observed sales or a defensible share proxy, identified demand parameters, and an equilibrium counterfactual.

The demand and market-prep scripts retain notation, function names, and comments from the research scripts, including the share inversion, price Jacobian, and markup calculation. The public workflow uses calibrated coefficients, an explicit outside share, and one price setter per brand in each district.

## Project files

| File | Purpose |
|---|---|
| `stations.csv` | Fictional station IDs, districts, brands, per-liter prices, and self-service flags |
| `districts.csv` | Synthetic household counts, income targets, vehicle counts, and outside shares |
| `brand_weights.csv` | Synthetic brand weights used to construct local share proxies |
| `generate_data.R` | Recreates all three synthetic inputs from a fixed seed |
| `run_demo.R`, `demand.R`, and `plot_markups.R` | Main pipeline, demand model, and figure code |
| `prepare_markets.do` | Stata implementation of station aggregation and share construction |
