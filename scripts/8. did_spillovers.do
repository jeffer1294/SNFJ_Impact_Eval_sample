/*
DiD SPILLOVERS - SNFJ

Spillovers of the SNFJ to related legal areas: family, domestic violence,
and child support. This version includes the Event Study and the basic TWFE
DiD analysis. Callaway & Sant'Anna and other robustness tests are under review.

Required packages: reghdfe, ftools, coefplot
*/

* Load project directories if globals are not set
if "$root" == "" do "_SetDir.do"

*Figure globals
global WTREAT "231 111 81"          // ever-treated cantons (SNFJ)
global WCTRL  "38 70 83"            // never-treated cantons
global WREG   graphregion(color(white) margin(medlarge)) plotregion(color(white) margin(medium)) ysize(4.5) xsize(7.5)

*****************
*Familia


clear
local subj "fam"

cd "$DataDir"

use "familia.dta", clear

collapse (sum) circulanteinicial entrados terminados circulanteentramite (first) begin_year subject, by (canton year)

* 0. SETUP

* Confirm the panel identifier
* Unit = canton (one contravention court per canton in this dataset)
* Time = year

isid canton year, sort
encode canton, gen(code)
xtset code year


* 1. KEY VARIABLE CONSTRUCTION

* Treatment status
* ever_treated = 1 if canton ever gets the program
gen byte ever_treated = (!missing(begin_year))

* post = 1 once treatment is active for this canton
gen byte post = (year >= begin_year) if ever_treated == 1
replace  post = 0                    if ever_treated == 0

* treat_on = interaction term for basic DiD (ever_treated × post)
gen byte treat_on = ever_treated * post

* Relative time (event time, centered on adoption year)
* Omit k = -1 as the baseline (Stata convention)
gen rel_time = year - begin_year if ever_treated == 1

* Cap event time to a symmetric [-10, 10] window
replace rel_time = -10 if rel_time < -10 & !missing(rel_time)
replace rel_time =  10 if rel_time >  10 & !missing(rel_time)


* Log outcomes (add 1 to handle zeros)
foreach v in entrados terminados {
    gen ln_`v' = ln(`v' + 1)
}


* 2A. TABLE 1 — DESCRIPTIVE STATISTICS (FAMILIA)

preserve
    bys canton: keep if _n == 1
    qui count
    local n_cantons = r(N)
    qui count if ever_treated == 1
    local n_treated = r(N)
    qui count if ever_treated == 0
    local n_control = r(N)
    levelsof begin_year if !missing(begin_year), local(cohorts)
    foreach c of local cohorts {
        qui count if begin_year == `c'
        local nc_`c' = r(N)
    }
restore

display _newline "=== FAMILIA CLUSTER COUNT: `n_cantons' unique cantons ==="
if `n_cantons' < 40 display as result "NOTE: <40 clusters -> interpret cluster-robust SEs with caution."

qui count
local n_obs = r(N)
qui count if ever_treated == 1
local n_obs_tr = r(N)
qui count if ever_treated == 0
local n_obs_ctrl = r(N)
qui summarize year
local yr_min = r(min)
local yr_max = r(max)

foreach v in entrados terminados {
    qui summarize `v' if ever_treated == 1 & year < begin_year
    local `v'_m_t  = string(r(mean), "%9.1f")
    local `v'_sd_t = string(r(sd),   "%9.1f")
    local `v'_n_t  = string(r(N),    "%9.0fc")
    qui summarize `v' if ever_treated == 0
    local `v'_m_c  = string(r(mean), "%9.1f")
    local `v'_sd_c = string(r(sd),   "%9.1f")
    local `v'_n_c  = string(r(N),    "%9.0fc")
}

tempname tab1
file open `tab1' using "table1_fam.tex", write replace
file write `tab1' "\begin{threeparttable}" _n
file write `tab1' "\begin{tabular}{lccc}" _n
file write `tab1' "\toprule" _n
file write `tab1' " & All cantons & Treated & Never-treated \\" _n
file write `tab1' "\midrule" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Panel A. Sample composition (Familia)}} \\" _n
file write `tab1' "\addlinespace[2pt]" _n
file write `tab1' "Cantons & `n_cantons' & `n_treated' & `n_control' \\" _n
file write `tab1' "Canton--year observations & `n_obs' & `n_obs_tr' & `n_obs_ctrl' \\" _n
file write `tab1' "Years covered & `yr_min'--`yr_max' & `yr_min'--`yr_max' & `yr_min'--`yr_max' \\" _n
file write `tab1' "\addlinespace[6pt]" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Treatment cohorts (canton counts by adoption year):}} \\" _n
foreach c of local cohorts {
    file write `tab1' "\quad Cohort `c' & -- & `nc_`c'' & -- \\" _n
}
file write `tab1' "\addlinespace[6pt]" _n
file write `tab1' "\midrule" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Panel B. Outcomes (pre-treatment for treated; all years for controls)}} \\" _n
file write `tab1' "\addlinespace[2pt]" _n
file write `tab1' "Entrados, mean     & -- & `entrados_m_t'  & `entrados_m_c'  \\" _n
file write `tab1' "\quad SD            & -- & `entrados_sd_t' & `entrados_sd_c' \\" _n
file write `tab1' "\quad N obs         & -- & `entrados_n_t'  & `entrados_n_c'  \\" _n
file write `tab1' "Terminados, mean   & -- & `terminados_m_t'  & `terminados_m_c'  \\" _n
file write `tab1' "\quad SD            & -- & `terminados_sd_t' & `terminados_sd_c' \\" _n
file write `tab1' "\quad N obs         & -- & `terminados_n_t'  & `terminados_n_c'  \\" _n
file write `tab1' "\bottomrule" _n
file write `tab1' "\end{tabular}" _n
file write `tab1' "\begin{tablenotes}[flushleft]" _n
file write `tab1' "\footnotesize" _n
file write `tab1' "\item \textit{Notes:} Treated cantons are those that ever receive the SNFJ. Means and SDs for treated cantons are computed over pre-treatment years (year < begin\_year)." _n
file write `tab1' "\end{tablenotes}" _n
file write `tab1' "\end{threeparttable}" _n
file close `tab1'
display "Table 1 (Familia) written to table1_fam.tex"


* 2B. VISUAL TREND PLOT — Raw means by year, treated vs. never-treated (Familia)

preserve
    collapse (mean) ln_entrados ln_terminados, by(year ever_treated)

    twoway ///
        (connected ln_entrados year if ever_treated == 1, ///
            lcolor("$WTREAT") mcolor("$WTREAT") msymbol(O) msize(medlarge) lwidth(thick)) ///
        (connected ln_entrados year if ever_treated == 0, ///
            lcolor("$WCTRL") mcolor("$WCTRL") msymbol(D) msize(medlarge) lwidth(thick) lpattern(dash)), ///
        xline(2013 2014 2015 2016 2019 2022, lpattern(dot) lcolor(gs13) lwidth(thin)) ///
        title("Family Courts: New Cases", size(large) color("$WCTRL")) ///
        subtitle("Mean log new cases per court, treated vs. control cantons", size(medsmall) color(gs7)) ///
        xtitle("Year", size(medsmall)) ytitle("Mean log new cases", size(medsmall)) ///
        ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
        xlabel(, labsize(medsmall)) ///
        legend(order(1 "Ever-treated cantons" 2 "Never-treated cantons") ///
               rows(1) position(6) region(lcolor(none)) size(medsmall)) ///
        note("Dotted lines mark SNFJ adoption cohorts.", size(small) color(gs8)) ///
        $WREG
    graph export "$FigDir/trend_fam_ln_entrados.png", replace width(2400)

    twoway ///
        (connected ln_terminados year if ever_treated == 1, ///
            lcolor("$WTREAT") mcolor("$WTREAT") msymbol(O) msize(medlarge) lwidth(thick)) ///
        (connected ln_terminados year if ever_treated == 0, ///
            lcolor("$WCTRL") mcolor("$WCTRL") msymbol(D) msize(medlarge) lwidth(thick) lpattern(dash)), ///
        xline(2013 2014 2015 2016 2019 2022, lpattern(dot) lcolor(gs13) lwidth(thin)) ///
        title("Family Courts: Closed Cases", size(large) color("$WCTRL")) ///
        subtitle("Mean log closed cases per court, treated vs. control cantons", size(medsmall) color(gs7)) ///
        xtitle("Year", size(medsmall)) ytitle("Mean log closed cases", size(medsmall)) ///
        ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
        xlabel(, labsize(medsmall)) ///
        legend(order(1 "Ever-treated cantons" 2 "Never-treated cantons") ///
               rows(1) position(6) region(lcolor(none)) size(medsmall)) ///
        note("Dotted lines mark SNFJ adoption cohorts.", size(small) color(gs8)) ///
        $WREG
    graph export "$FigDir/trend_fam_ln_terminados.png", replace width(2400)
restore


* 3B. BASIC TWFE DiD  — National (All Courts)

foreach outcome in ln_entrados ln_terminados {

    display _newline "=== TWFE national: `outcome' ==="

    reghdfe `outcome' treat_on, ///
        absorb(code year) ///
        cluster(code)

    estimates store `subj'_twfe_`outcome'
}

* 4A. EVENT STUDY — National (Court + Year FE)

* Create relative-time indicators (never-treated = control)

* Get sorted list of rel_time values (excluding -1 and missing)
levelsof rel_time, local(rel_levels) separate(" ")

* Generate a dummy for each event-time period, omitting k = -1
foreach k of local rel_levels {
    if `k' != -1 {
        local klab = subinstr("`k'", "-", "m", .)   // negative sign → "m" for variable name
        gen D`klab' = (rel_time == `k') if !missing(rel_time)
        replace D`klab' = 0 if missing(rel_time)      // never-treated = 0 for all dummies
    }
}

* Build ordered varlist and labels (skip Dm1 = omitted baseline)

local ordered_dummies ""
local ordered_labels ""

* Pre-treatment: from most negative to -2
forvalues k = -10/0 {
    if `k' == -1 continue   // skip the omitted baseline
    local klab = subinstr("`k'", "-", "m", .)
    capture confirm variable D`klab'
    if !_rc {
        local ordered_dummies `ordered_dummies' D`klab'
        local ordered_labels  `ordered_labels'  D`klab' = "`k'"
    }
}

* Post-treatment: from 1 to max
forvalues k = 1/10 {
    capture confirm variable D`k'
    if !_rc {
        local ordered_dummies `ordered_dummies' D`k'
        local ordered_labels  `ordered_labels'  D`k' = "`k'"
    }
}

display "Ordered dummies: `ordered_dummies'"

* Run event study for each outcome - national (court + year FE)
foreach outcome in ln_entrados ln_terminados {

    display _newline "=== Event study (national): `outcome' ==="

    reghdfe `outcome' `ordered_dummies', ///
        absorb(code year) ///
        cluster(code)

    estimates store `subj'_es_`outcome'

* Outcome label for the title
    local oname "`outcome'"
    if "`outcome'" == "ln_entrados"   local oname "New Cases"
    if "`outcome'" == "ln_terminados" local oname "Closed Cases"

	coefplot `subj'_es_`outcome', ///
    vertical                                                  ///
    order(`ordered_dummies')                                  ///
    coeflabels(`ordered_labels')                              ///
    mcolor("$WTREAT") msymbol(O) msize(medium)                ///
    ciopts(recast(rcap) lcolor("$WCTRL") lwidth(medthin))     ///
    yline(0, lpattern(dash) lcolor(gs9))                      ///
    xline(10, lpattern(solid) lcolor("$WTREAT") lwidth(thin)) ///
    title("Family Courts — `oname': Event Study (National)", size(large) color("$WCTRL")) ///
    subtitle("Dynamic effect by years relative to SNFJ adoption", size(medsmall) color(gs7)) ///
    xtitle("Years relative to SNFJ adoption", size(medsmall)) ///
    ytitle("Coefficient (log points)", size(medsmall))        ///
    ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
    xlabel(, angle(45) labsize(small))                        ///
    note("Omitted period k = -1. Court & year FE; cluster-robust SE (court). Bars = 95% CI.", size(small) color(gs8)) ///
    $WREG                                                     ///
    drop(_cons)


    graph export "$FigDir/es_fam_`outcome'.png", replace width(2400)
}
*****************
*Violencia


clear   
local subj "viol"   // subject prefix for estimate names
cd "$DataDir"

use "violencia.dta", clear

collapse (sum) circulanteinicial entrados terminados circulanteentramite (first) begin_year subject, by (canton year)

* 0. SETUP

* Confirm the panel identifier
* Unit = canton (one contravention court per canton in this dataset)
* Time = year

isid canton year, sort
encode canton, gen(code)
xtset code year


* 1. KEY VARIABLE CONSTRUCTION

* Treatment status
* ever_treated = 1 if canton ever gets the program
gen byte ever_treated = (!missing(begin_year))

* post = 1 once treatment is active for this canton
gen byte post = (year >= begin_year) if ever_treated == 1
replace  post = 0                    if ever_treated == 0

* treat_on = interaction term for basic DiD (ever_treated × post)
gen byte treat_on = ever_treated * post

* Relative time (event time, centered on adoption year)
* Omit k = -1 as the baseline (Stata convention)
gen rel_time = year - begin_year if ever_treated == 1

* Cap event time to a symmetric [-10, 10] window
replace rel_time = -10 if rel_time < -10 & !missing(rel_time)
replace rel_time =  10 if rel_time >  10 & !missing(rel_time)


* Log outcomes (add 1 to handle zeros)
foreach v in entrados terminados {
    gen ln_`v' = ln(`v' + 1)
}


* 2A. TABLE 1 - DESCRIPTIVE STATISTICS (VIOLENCIA DOMESTICA)

preserve
    bys canton: keep if _n == 1
    qui count
    local n_cantons = r(N)
    qui count if ever_treated == 1
    local n_treated = r(N)
    qui count if ever_treated == 0
    local n_control = r(N)
    levelsof begin_year if !missing(begin_year), local(cohorts)
    foreach c of local cohorts {
        qui count if begin_year == `c'
        local nc_`c' = r(N)
    }
restore

display _newline "=== VIOLENCIA CLUSTER COUNT: `n_cantons' unique cantons ==="
if `n_cantons' < 40 display as result "NOTE: <40 clusters -> interpret cluster-robust SEs with caution."

qui count
local n_obs = r(N)
qui count if ever_treated == 1
local n_obs_tr = r(N)
qui count if ever_treated == 0
local n_obs_ctrl = r(N)
qui summarize year
local yr_min = r(min)
local yr_max = r(max)

foreach v in entrados terminados {
    qui summarize `v' if ever_treated == 1 & year < begin_year
    local `v'_m_t  = string(r(mean), "%9.1f")
    local `v'_sd_t = string(r(sd),   "%9.1f")
    local `v'_n_t  = string(r(N),    "%9.0fc")
    qui summarize `v' if ever_treated == 0
    local `v'_m_c  = string(r(mean), "%9.1f")
    local `v'_sd_c = string(r(sd),   "%9.1f")
    local `v'_n_c  = string(r(N),    "%9.0fc")
}

tempname tab1
file open `tab1' using "table1_viol.tex", write replace
file write `tab1' "\begin{threeparttable}" _n
file write `tab1' "\begin{tabular}{lccc}" _n
file write `tab1' "\toprule" _n
file write `tab1' " & All cantons & Treated & Never-treated \\" _n
file write `tab1' "\midrule" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Panel A. Sample composition (Violencia Dom\'estica)}} \\" _n
file write `tab1' "\addlinespace[2pt]" _n
file write `tab1' "Cantons & `n_cantons' & `n_treated' & `n_control' \\" _n
file write `tab1' "Canton--year observations & `n_obs' & `n_obs_tr' & `n_obs_ctrl' \\" _n
file write `tab1' "Years covered & `yr_min'--`yr_max' & `yr_min'--`yr_max' & `yr_min'--`yr_max' \\" _n
file write `tab1' "\addlinespace[6pt]" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Treatment cohorts (canton counts by adoption year):}} \\" _n
foreach c of local cohorts {
    file write `tab1' "\quad Cohort `c' & -- & `nc_`c'' & -- \\" _n
}
file write `tab1' "\addlinespace[6pt]" _n
file write `tab1' "\midrule" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Panel B. Outcomes (pre-treatment for treated; all years for controls)}} \\" _n
file write `tab1' "\addlinespace[2pt]" _n
file write `tab1' "Entrados, mean     & -- & `entrados_m_t'  & `entrados_m_c'  \\" _n
file write `tab1' "\quad SD            & -- & `entrados_sd_t' & `entrados_sd_c' \\" _n
file write `tab1' "\quad N obs         & -- & `entrados_n_t'  & `entrados_n_c'  \\" _n
file write `tab1' "Terminados, mean   & -- & `terminados_m_t'  & `terminados_m_c'  \\" _n
file write `tab1' "\quad SD            & -- & `terminados_sd_t' & `terminados_sd_c' \\" _n
file write `tab1' "\quad N obs         & -- & `terminados_n_t'  & `terminados_n_c'  \\" _n
file write `tab1' "\bottomrule" _n
file write `tab1' "\end{tabular}" _n
file write `tab1' "\begin{tablenotes}[flushleft]" _n
file write `tab1' "\footnotesize" _n
file write `tab1' "\item \textit{Notes:} Treated cantons are those that ever receive the SNFJ. Means and SDs for treated cantons are computed over pre-treatment years (year < begin\_year)." _n
file write `tab1' "\end{tablenotes}" _n
file write `tab1' "\end{threeparttable}" _n
file close `tab1'
display "Table 1 (Violencia) written to table1_viol.tex"


* 2B. VISUAL TREND PLOT - Raw means by year, treated vs. never-treated (Violencia)

preserve
    collapse (mean) ln_entrados ln_terminados, by(year ever_treated)

    twoway ///
        (connected ln_entrados year if ever_treated == 1, ///
            lcolor("$WTREAT") mcolor("$WTREAT") msymbol(O) msize(medlarge) lwidth(thick)) ///
        (connected ln_entrados year if ever_treated == 0, ///
            lcolor("$WCTRL") mcolor("$WCTRL") msymbol(D) msize(medlarge) lwidth(thick) lpattern(dash)), ///
        xline(2013 2014 2015 2016 2019 2022, lpattern(dot) lcolor(gs13) lwidth(thin)) ///
        title("Domestic Violence Courts: New Cases", size(large) color("$WCTRL")) ///
        subtitle("Mean log new cases per court, treated vs. control cantons", size(medsmall) color(gs7)) ///
        xtitle("Year", size(medsmall)) ytitle("Mean log new cases", size(medsmall)) ///
        ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
        xlabel(, labsize(medsmall)) ///
        legend(order(1 "Ever-treated cantons" 2 "Never-treated cantons") ///
               rows(1) position(6) region(lcolor(none)) size(medsmall)) ///
        note("Dotted lines mark SNFJ adoption cohorts.", size(small) color(gs8)) ///
        $WREG
    graph export "$FigDir/trend_viol_ln_entrados.png", replace width(2400)

    twoway ///
        (connected ln_terminados year if ever_treated == 1, ///
            lcolor("$WTREAT") mcolor("$WTREAT") msymbol(O) msize(medlarge) lwidth(thick)) ///
        (connected ln_terminados year if ever_treated == 0, ///
            lcolor("$WCTRL") mcolor("$WCTRL") msymbol(D) msize(medlarge) lwidth(thick) lpattern(dash)), ///
        xline(2013 2014 2015 2016 2019 2022, lpattern(dot) lcolor(gs13) lwidth(thin)) ///
        title("Domestic Violence Courts: Closed Cases", size(large) color("$WCTRL")) ///
        subtitle("Mean log closed cases per court, treated vs. control cantons", size(medsmall) color(gs7)) ///
        xtitle("Year", size(medsmall)) ytitle("Mean log closed cases", size(medsmall)) ///
        ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
        xlabel(, labsize(medsmall)) ///
        legend(order(1 "Ever-treated cantons" 2 "Never-treated cantons") ///
               rows(1) position(6) region(lcolor(none)) size(medsmall)) ///
        note("Dotted lines mark SNFJ adoption cohorts.", size(small) color(gs8)) ///
        $WREG
    graph export "$FigDir/trend_viol_ln_terminados.png", replace width(2400)
restore


* 3B. BASIC TWFE DiD  - National (All Courts)

foreach outcome in ln_entrados ln_terminados {

    display _newline "=== TWFE national: `outcome' ==="

    reghdfe `outcome' treat_on, ///
        absorb(code year) ///
        cluster(code)

    estimates store `subj'_twfe_`outcome'
}

* 4A. EVENT STUDY — National (Court + Year FE)

* Create relative-time indicators (never-treated = control)

* Get sorted list of rel_time values (excluding -1 and missing)
levelsof rel_time, local(rel_levels) separate(" ")

* Generate a dummy for each event-time period, omitting k = -1
foreach k of local rel_levels {
    if `k' != -1 {
        local klab = subinstr("`k'", "-", "m", .)   // negative sign → "m" for variable name
        gen D`klab' = (rel_time == `k') if !missing(rel_time)
        replace D`klab' = 0 if missing(rel_time)      // never-treated = 0 for all dummies
    }
}

* Build ordered varlist and labels (skip Dm1 = omitted baseline)

local ordered_dummies ""
local ordered_labels ""

* Pre-treatment: from most negative to -2
forvalues k = -10/0 {
    if `k' == -1 continue   // skip the omitted baseline
    local klab = subinstr("`k'", "-", "m", .)
    capture confirm variable D`klab'
    if !_rc {
        local ordered_dummies `ordered_dummies' D`klab'
        local ordered_labels  `ordered_labels'  D`klab' = "`k'"
    }
}

* Post-treatment: from 1 to max
forvalues k = 1/10 {
    capture confirm variable D`k'
    if !_rc {
        local ordered_dummies `ordered_dummies' D`k'
        local ordered_labels  `ordered_labels'  D`k' = "`k'"
    }
}

display "Ordered dummies: `ordered_dummies'"

* Run event study for each outcome — national (court + year FE)
foreach outcome in ln_entrados ln_terminados {

    display _newline "=== Event study (national): `outcome' ==="

    reghdfe `outcome' `ordered_dummies', ///
        absorb(code year) ///
        cluster(code)

    estimates store `subj'_es_`outcome'

* Outcome label for the title
    local oname "`outcome'"
    if "`outcome'" == "ln_entrados"   local oname "New Cases"
    if "`outcome'" == "ln_terminados" local oname "Closed Cases"

	coefplot `subj'_es_`outcome', ///
    vertical                                                  ///
    order(`ordered_dummies')                                  ///
    coeflabels(`ordered_labels')                              ///
    mcolor("$WTREAT") msymbol(O) msize(medium)                ///
    ciopts(recast(rcap) lcolor("$WCTRL") lwidth(medthin))     ///
    yline(0, lpattern(dash) lcolor(gs9))                      ///
    xline(10, lpattern(solid) lcolor("$WTREAT") lwidth(thin)) ///
    title("Domestic Violence Courts — `oname': Event Study (National)", size(large) color("$WCTRL")) ///
    subtitle("Dynamic effect by years relative to SNFJ adoption", size(medsmall) color(gs7)) ///
    xtitle("Years relative to SNFJ adoption", size(medsmall)) ///
    ytitle("Coefficient (log points)", size(medsmall))        ///
    ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
    xlabel(, angle(45) labsize(small))                        ///
    note("Omitted period k = -1. Court & year FE; cluster-robust SE (court). Bars = 95% CI.", size(small) color(gs8)) ///
    $WREG                                                     ///
    drop(_cons)


    graph export "$FigDir/es_viol_`outcome'.png", replace width(2400)
}

***********************
*Pensiones


clear   
local subj "pens"   // subject prefix for estimate names
cd "$DataDir"

use "pensiones.dta", clear

collapse (sum) circulanteinicial entrados terminados circulanteentramite (first) begin_year subject, by (canton year)

* 0. SETUP

* Confirm the panel identifier
* Unit = canton (one contravention court per canton in this dataset)
* Time = year

isid canton year, sort
encode canton, gen(code)
xtset code year


* 1. KEY VARIABLE CONSTRUCTION

* Treatment status
* ever_treated = 1 if canton ever gets the program
gen byte ever_treated = (!missing(begin_year))

* post = 1 once treatment is active for this canton
gen byte post = (year >= begin_year) if ever_treated == 1
replace  post = 0                    if ever_treated == 0

* treat_on = interaction term for basic DiD (ever_treated × post)
gen byte treat_on = ever_treated * post

* Relative time (event time, centered on adoption year)
* Omit k = -1 as the baseline (Stata convention)
gen rel_time = year - begin_year if ever_treated == 1

* Cap event time to a symmetric [-10, 10] window
replace rel_time = -10 if rel_time < -10 & !missing(rel_time)
replace rel_time =  10 if rel_time >  10 & !missing(rel_time)


* Log outcomes (add 1 to handle zeros)
foreach v in entrados terminados {
    gen ln_`v' = ln(`v' + 1)
}


* 2A. TABLE 1 - DESCRIPTIVE STATISTICS (PENSIONES ALIMENTARIAS)

preserve
    bys canton: keep if _n == 1
    qui count
    local n_cantons = r(N)
    qui count if ever_treated == 1
    local n_treated = r(N)
    qui count if ever_treated == 0
    local n_control = r(N)
    levelsof begin_year if !missing(begin_year), local(cohorts)
    foreach c of local cohorts {
        qui count if begin_year == `c'
        local nc_`c' = r(N)
    }
restore

display _newline "=== PENSIONES CLUSTER COUNT: `n_cantons' unique cantons ==="
if `n_cantons' < 40 display as result "NOTE: <40 clusters -> interpret cluster-robust SEs with caution."

qui count
local n_obs = r(N)
qui count if ever_treated == 1
local n_obs_tr = r(N)
qui count if ever_treated == 0
local n_obs_ctrl = r(N)
qui summarize year
local yr_min = r(min)
local yr_max = r(max)

foreach v in entrados terminados {
    qui summarize `v' if ever_treated == 1 & year < begin_year
    local `v'_m_t  = string(r(mean), "%9.1f")
    local `v'_sd_t = string(r(sd),   "%9.1f")
    local `v'_n_t  = string(r(N),    "%9.0fc")
    qui summarize `v' if ever_treated == 0
    local `v'_m_c  = string(r(mean), "%9.1f")
    local `v'_sd_c = string(r(sd),   "%9.1f")
    local `v'_n_c  = string(r(N),    "%9.0fc")
}

tempname tab1
file open `tab1' using "table1_pens.tex", write replace
file write `tab1' "\begin{threeparttable}" _n
file write `tab1' "\begin{tabular}{lccc}" _n
file write `tab1' "\toprule" _n
file write `tab1' " & All cantons & Treated & Never-treated \\" _n
file write `tab1' "\midrule" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Panel A. Sample composition (Pensiones Alimentarias)}} \\" _n
file write `tab1' "\addlinespace[2pt]" _n
file write `tab1' "Cantons & `n_cantons' & `n_treated' & `n_control' \\" _n
file write `tab1' "Canton--year observations & `n_obs' & `n_obs_tr' & `n_obs_ctrl' \\" _n
file write `tab1' "Years covered & `yr_min'--`yr_max' & `yr_min'--`yr_max' & `yr_min'--`yr_max' \\" _n
file write `tab1' "\addlinespace[6pt]" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Treatment cohorts (canton counts by adoption year):}} \\" _n
foreach c of local cohorts {
    file write `tab1' "\quad Cohort `c' & -- & `nc_`c'' & -- \\" _n
}
file write `tab1' "\addlinespace[6pt]" _n
file write `tab1' "\midrule" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Panel B. Outcomes (pre-treatment for treated; all years for controls)}} \\" _n
file write `tab1' "\addlinespace[2pt]" _n
file write `tab1' "Entrados, mean     & -- & `entrados_m_t'  & `entrados_m_c'  \\" _n
file write `tab1' "\quad SD            & -- & `entrados_sd_t' & `entrados_sd_c' \\" _n
file write `tab1' "\quad N obs         & -- & `entrados_n_t'  & `entrados_n_c'  \\" _n
file write `tab1' "Terminados, mean   & -- & `terminados_m_t'  & `terminados_m_c'  \\" _n
file write `tab1' "\quad SD            & -- & `terminados_sd_t' & `terminados_sd_c' \\" _n
file write `tab1' "\quad N obs         & -- & `terminados_n_t'  & `terminados_n_c'  \\" _n
file write `tab1' "\bottomrule" _n
file write `tab1' "\end{tabular}" _n
file write `tab1' "\begin{tablenotes}[flushleft]" _n
file write `tab1' "\footnotesize" _n
file write `tab1' "\item \textit{Notes:} Treated cantons are those that ever receive the SNFJ. Means and SDs for treated cantons are computed over pre-treatment years (year < begin\_year)." _n
file write `tab1' "\end{tablenotes}" _n
file write `tab1' "\end{threeparttable}" _n
file close `tab1'
display "Table 1 (Pensiones) written to table1_pens.tex"


* 2B. VISUAL TREND PLOT - Raw means by year, treated vs. never-treated (Pensiones)

preserve
    collapse (mean) ln_entrados ln_terminados, by(year ever_treated)

    twoway ///
        (connected ln_entrados year if ever_treated == 1, ///
            lcolor("$WTREAT") mcolor("$WTREAT") msymbol(O) msize(medlarge) lwidth(thick)) ///
        (connected ln_entrados year if ever_treated == 0, ///
            lcolor("$WCTRL") mcolor("$WCTRL") msymbol(D) msize(medlarge) lwidth(thick) lpattern(dash)), ///
        xline(2013 2014 2015 2016 2019 2022, lpattern(dot) lcolor(gs13) lwidth(thin)) ///
        title("Child Support Courts: New Cases", size(large) color("$WCTRL")) ///
        subtitle("Mean log new cases per court, treated vs. control cantons", size(medsmall) color(gs7)) ///
        xtitle("Year", size(medsmall)) ytitle("Mean log new cases", size(medsmall)) ///
        ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
        xlabel(, labsize(medsmall)) ///
        legend(order(1 "Ever-treated cantons" 2 "Never-treated cantons") ///
               rows(1) position(6) region(lcolor(none)) size(medsmall)) ///
        note("Dotted lines mark SNFJ adoption cohorts.", size(small) color(gs8)) ///
        $WREG
    graph export "$FigDir/trend_pens_ln_entrados.png", replace width(2400)

    twoway ///
        (connected ln_terminados year if ever_treated == 1, ///
            lcolor("$WTREAT") mcolor("$WTREAT") msymbol(O) msize(medlarge) lwidth(thick)) ///
        (connected ln_terminados year if ever_treated == 0, ///
            lcolor("$WCTRL") mcolor("$WCTRL") msymbol(D) msize(medlarge) lwidth(thick) lpattern(dash)), ///
        xline(2013 2014 2015 2016 2019 2022, lpattern(dot) lcolor(gs13) lwidth(thin)) ///
        title("Child Support Courts: Closed Cases", size(large) color("$WCTRL")) ///
        subtitle("Mean log closed cases per court, treated vs. control cantons", size(medsmall) color(gs7)) ///
        xtitle("Year", size(medsmall)) ytitle("Mean log closed cases", size(medsmall)) ///
        ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
        xlabel(, labsize(medsmall)) ///
        legend(order(1 "Ever-treated cantons" 2 "Never-treated cantons") ///
               rows(1) position(6) region(lcolor(none)) size(medsmall)) ///
        note("Dotted lines mark SNFJ adoption cohorts.", size(small) color(gs8)) ///
        $WREG
    graph export "$FigDir/trend_pens_ln_terminados.png", replace width(2400)
restore


* 3B. BASIC TWFE DiD  - National (All Courts)

foreach outcome in ln_entrados ln_terminados {

    display _newline "=== TWFE national: `outcome' ==="

    reghdfe `outcome' treat_on, ///
        absorb(code year) ///
        cluster(code)

    estimates store `subj'_twfe_`outcome'
}

* 4A. EVENT STUDY - National (Court + Year FE)

* Create relative-time indicators (never-treated = control)

* Get sorted list of rel_time values (excluding -1 and missing)
levelsof rel_time, local(rel_levels) separate(" ")

* Generate a dummy for each event-time period, omitting k = -1
foreach k of local rel_levels {
    if `k' != -1 {
        local klab = subinstr("`k'", "-", "m", .)   // negative sign → "m" for variable name
        gen D`klab' = (rel_time == `k') if !missing(rel_time)
        replace D`klab' = 0 if missing(rel_time)      // never-treated = 0 for all dummies
    }
}

* Build ordered varlist and labels (skip Dm1 = omitted baseline)

local ordered_dummies ""
local ordered_labels ""

* Pre-treatment: from most negative to -2
forvalues k = -10/0 {
    if `k' == -1 continue   // skip the omitted baseline
    local klab = subinstr("`k'", "-", "m", .)
    capture confirm variable D`klab'
    if !_rc {
        local ordered_dummies `ordered_dummies' D`klab'
        local ordered_labels  `ordered_labels'  D`klab' = "`k'"
    }
}

* Post-treatment: from 1 to max
forvalues k = 1/10 {
    capture confirm variable D`k'
    if !_rc {
        local ordered_dummies `ordered_dummies' D`k'
        local ordered_labels  `ordered_labels'  D`k' = "`k'"
    }
}

display "Ordered dummies: `ordered_dummies'"

* Run event study for each outcome - national (court + year FE)
foreach outcome in ln_entrados ln_terminados {

    display _newline "=== Event study (national): `outcome' ==="

    reghdfe `outcome' `ordered_dummies', ///
        absorb(code year) ///
        cluster(code)

    estimates store `subj'_es_`outcome'

* Outcome label for the title
    local oname "`outcome'"
    if "`outcome'" == "ln_entrados"   local oname "New Cases"
    if "`outcome'" == "ln_terminados" local oname "Closed Cases"

	coefplot `subj'_es_`outcome', ///
    vertical                                                  ///
    order(`ordered_dummies')                                  ///
    coeflabels(`ordered_labels')                              ///
    mcolor("$WTREAT") msymbol(O) msize(medium)                ///
    ciopts(recast(rcap) lcolor("$WCTRL") lwidth(medthin))     ///
    yline(0, lpattern(dash) lcolor(gs9))                      ///
    xline(10, lpattern(solid) lcolor("$WTREAT") lwidth(thin)) ///
    title("Child Support Courts — `oname': Event Study (National)", size(large) color("$WCTRL")) ///
    subtitle("Dynamic effect by years relative to SNFJ adoption", size(medsmall) color(gs7)) ///
    xtitle("Years relative to SNFJ adoption", size(medsmall)) ///
    ytitle("Coefficient (log points)", size(medsmall))        ///
    ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
    xlabel(, angle(45) labsize(small))                        ///
    note("Omitted period k = -1. Court & year FE; cluster-robust SE (court). Bars = 95% CI.", size(small) color(gs8)) ///
    $WREG                                                     ///
    drop(_cons)


    graph export "$FigDir/es_pens_`outcome'.png", replace width(2400)
}
