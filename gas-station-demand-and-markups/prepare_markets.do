* Run from the project root: do prepare_markets.do
version 17.0
clear
set more off

tempfile stations weights districts

import delimited using "stations.csv", clear asdouble
isid station_id
assert price > 0 & price < .
assert inlist(self_service, 0, 1)
* Average price of brand j in each district.
bysort district_id brand: egen double avg_price = mean(price)

* Share of stations that are self-service.
bysort district_id brand: egen double count_self = total(self_service)
bysort district_id brand: egen long count_total = count(self_service)
generate double self_service_share = count_self / count_total
bysort district_id brand: keep if _n == 1
rename count_total station_count
keep district_id brand avg_price self_service_share station_count
save `stations'

import delimited using "brand_weights.csv", clear asdouble
isid brand
assert brand_weight > 0 & brand_weight < .
save `weights'

import delimited using "districts.csv", clear asdouble
isid district_id
assert outside_share > 0 & outside_share < 1
keep district_id outside_share
save `districts'

use `stations', clear
merge m:1 brand using `weights', assert(match) nogen
merge m:1 district_id using `districts', assert(match) nogen

* Market shares. Reserve the supplied outside share before normalizing.
generate double numer = station_count * brand_weight
bysort district_id (brand): generate double denom = sum(numer)
by district_id: replace denom = denom[_N]
generate double target_share = (1 - outside_share) * numer / denom
rename numer availability_weight
drop denom

sort district_id brand
export delimited using "market_inputs_stata.csv", replace
