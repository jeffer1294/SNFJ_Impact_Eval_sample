* Load project directories if globals are not set
if "$root" == "" do "_SetDir.do"

/* Appending and cleaning data
*/

cd "$DataDir"

import excel using "dataframe.xlsx", firstrow clear
save "master.dta", replace

*** Appending courts data from 2000 to 2020 

tempfile flows_all
cd "$DataDir\raw data\contravencional"
local files : dir . files "20*.xlsx"
local first = 1
foreach f of local files {
    local yr = real(substr("`f'", 1, 4))
    import excel using "`f'", firstrow clear
    * Evitar nombres reservados IF/IN
    capture rename IF IF_
    capture rename IN IN_
    * Homogeneizar nombres
    rename *, lower
    capture rename if if_
    capture rename in in_
    foreach v of varlist _all {
        local new = subinstr("`v'"," ","_",.)
        capture rename `v' `new'
    }
    gen int ano = `yr'
    foreach x in circulanteinicial entrados reentrados terminados circulanteentramite conciliaciones {
        capture confirm variable `x'
        if !_rc {
            capture destring `x', replace ignore(" ,") force
        }
        else {
            gen `x' = .
        }
    }
    keep canton ano circulanteinicial entrados reentrados terminados ///
        circulanteentramite conciliaciones
    if `first' {
        save `flows_all', replace
        local first = 0
    }
    else {
        append using `flows_all'
        save `flows_all', replace
    }
}

drop if missing(canton)
save raw_contrav.dta, replace

use raw_contrav.dta, clear
merge m:1 canton using "$DataDir\master.dta"

drop _merge

cd "$DataDir"

save master.dta, replace
