* Load project directories if globals are not set
if "$root" == "" do "_SetDir.do"

****Merging data from SNFJ to master

cd "$DataDir"
clear

use "master_v2.dta", clear
rename ano year

merge 1:1 canton year using "snfj_1.dta"

*Some cleaning
foreach v in avg_age_juzgado avg_educ_juzgado begin_year {
    bys canton: egen __`v' = max(`v')
    replace `v' = __`v'
    drop __`v'
}

drop _merge


save "master_v3.dta", replace
