/*
DiD ANALYSIS - SNFJ

This version only includes the Event Study and the basic TWFE DiD analysis.
Callaway & Sant'Anna and other robustness tests are under review.

Required packages: reghdfe, ftools, coefplot, estout
*/

* Load project directories if globals are not set
if "$root" == "" do "_SetDir.do"

clear all
set more off

log using "$LogDir/did_analysis", replace

cd "$DataDir"
use "master_v3.dta", clear


* 0. Setup

* Unit = canton (one contravention court per canton); time = year
isid canton year, sort
xtset code year


* 1. Key variable construction

* ever_treated = 1 if canton ever gets the program
gen byte ever_treated = (!missing(begin_year))

* post = 1 once treatment is active for this canton
gen byte post = (year >= begin_year) if ever_treated == 1
replace  post = 0                    if ever_treated == 0

* DiD interaction (ever_treated x post)
gen byte treat_on = ever_treated * post

* Relative time (event time, centered on adoption year), baseline k = -1
gen rel_time = year - begin_year if ever_treated == 1

* Cap event time to a symmetric [-10, 10] window
replace rel_time = -10 if rel_time < -10 & !missing(rel_time)
replace rel_time =  10 if rel_time >  10 & !missing(rel_time)

* Log outcomes (add 1 to handle zeros)
foreach v in entrados terminados {
    gen ln_`v' = ln(`v' + 1)
}

* Standardized facilitator education (for reference only)
qui sum avg_educ_juzgado
gen z_educ = (avg_educ_juzgado - r(mean)) / r(sd)

label var ever_treated "Ever treated (canton has SNFJ)"
label var post         "Post treatment (year >= begin_year)"
label var treat_on     "DiD interaction (ever_treated x post)"
label var rel_time     "Relative time (year - begin_year)"
label var ln_entrados       "Log new cases"
label var ln_terminados     "Log resolved cases"


* 2. Descriptive checks

* Treatment cohorts: cantons per begin_year
tab begin_year ever_treated, miss

* Panel balance
tabstat entrados terminados, by(year) stat(mean n)

* Pre-treatment means by ever_treated
tabstat entrados terminados if post == 0 | ever_treated == 0, ///
    by(ever_treated) stat(mean sd n)


* 2A. Descriptive statistics table (Table 1)

* Unique-canton counts (including by cohort)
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

display _newline "=== CLUSTER COUNT: `n_cantons' unique cantons ==="
display "    Ever-treated : `n_treated'"
display "    Never-treated: `n_control'"

* Panel dimensions
qui count
local n_obs = r(N)
qui count if ever_treated == 1
local n_obs_tr = r(N)
qui count if ever_treated == 0
local n_obs_ctrl = r(N)
qui summarize year
local yr_min = r(min)
local yr_max = r(max)

* Panel B: outcomes (pre-treatment for treated; all years for controls)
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

* Panel C: facilitator variables (treated only)
capture confirm variable avg_educ_juzgado
if _rc == 0 {
    qui summarize avg_educ_juzgado if ever_treated == 1
    local educ_m  = string(r(mean), "%9.2f")
    local educ_sd = string(r(sd),   "%9.2f")
}
else {
    local educ_m "--"
    local educ_sd "--"
}

capture confirm variable avg_age_juzgado
if _rc == 0 {
    qui summarize avg_age_juzgado if ever_treated == 1
    local age_m  = string(r(mean), "%9.1f")
    local age_sd = string(r(sd),   "%9.1f")
}
else {
    local age_m  "--"
    local age_sd "--"
}

* Write Table 1 (.tex)
tempname tab1
file open `tab1' using "table1_descriptives.tex", write replace

file write `tab1' "\begin{threeparttable}" _n
file write `tab1' "\begin{tabular}{lccc}" _n
file write `tab1' "\toprule" _n
file write `tab1' " & All cantons & Treated & Never-treated \\" _n
file write `tab1' "\midrule" _n

file write `tab1' "\multicolumn{4}{l}{\textit{Panel A. Sample composition}} \\" _n
file write `tab1' "\addlinespace[2pt]" _n
file write `tab1' "Cantons & `n_cantons' & `n_treated' & `n_control' \\" _n
file write `tab1' "Canton--year observations & `n_obs' & `n_obs_tr' & `n_obs_ctrl' \\" _n
file write `tab1' "Years covered & `yr_min'--`yr_max' & `yr_min'--`yr_max' & `yr_min'--`yr_max' \\" _n
file write `tab1' "\addlinespace[6pt]" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Treatment cohorts (canton counts by adoption year):}} \\" _n
file write `tab1' "\addlinespace[2pt]" _n
foreach c of local cohorts {
    file write `tab1' "\quad Cohort `c' & -- & `nc_`c'' & -- \\" _n
}
file write `tab1' "\addlinespace[6pt]" _n

file write `tab1' "\midrule" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Panel B. Outcomes (pre-treatment for treated; all years for controls)}} \\" _n
file write `tab1' "\addlinespace[2pt]" _n
file write `tab1' "Entrados (new cases), mean     & -- & `entrados_m_t'  & `entrados_m_c'  \\" _n
file write `tab1' "\quad SD                       & -- & `entrados_sd_t' & `entrados_sd_c' \\" _n
file write `tab1' "\quad N (canton--year)         & -- & `entrados_n_t'  & `entrados_n_c'  \\" _n
file write `tab1' "Terminados (resolved), mean    & -- & `terminados_m_t'  & `terminados_m_c'  \\" _n
file write `tab1' "\quad SD                       & -- & `terminados_sd_t' & `terminados_sd_c' \\" _n
file write `tab1' "\quad N (canton--year)         & -- & `terminados_n_t'  & `terminados_n_c'  \\" _n
file write `tab1' "\addlinespace[6pt]" _n

file write `tab1' "\midrule" _n
file write `tab1' "\multicolumn{4}{l}{\textit{Panel C. Facilitator characteristics (treated cantons only)}} \\" _n
file write `tab1' "\addlinespace[2pt]" _n
file write `tab1' "Avg. years of education, mean (SD) & -- & `educ_m' (`educ_sd') & n/a \\" _n
file write `tab1' "Avg. age (years), mean (SD)         & -- & `age_m' (`age_sd')   & n/a \\" _n

file write `tab1' "\bottomrule" _n
file write `tab1' "\end{tabular}" _n
file write `tab1' "\begin{tablenotes}[flushleft]" _n
file write `tab1' "\footnotesize" _n
file write `tab1' "\item \textit{Notes:} Treated cantons are those that ever receive the SNFJ. Means and SDs for treated cantons are computed over pre-treatment years (year < begin\_year). Facilitator characteristics are reported only for treated cantons." _n
file write `tab1' "\end{tablenotes}" _n
file write `tab1' "\end{threeparttable}" _n
file close `tab1'

display _newline "Table 1 written to table1_descriptives.tex"


* 2B. Trend plots (treated vs never-treated, unadjusted)

*Globals for colors and dimensions of graphs and charts
global WTREAT "231 111 81"          // ever-treated cantons (SNFJ)
global WCTRL  "38 70 83"            // never-treated cantons
global WREG   graphregion(color(white) margin(medlarge)) plotregion(color(white) margin(medium)) ysize(4.5) xsize(7.5)

preserve

    collapse (mean) ln_entrados ln_terminados, by(year ever_treated)

    * New cases
    twoway ///
        (connected ln_entrados year if ever_treated == 1, ///
            lcolor("$WTREAT") mcolor("$WTREAT") msymbol(O) msize(medlarge) lwidth(thick)) ///
        (connected ln_entrados year if ever_treated == 0, ///
            lcolor("$WCTRL") mcolor("$WCTRL") msymbol(D) msize(medlarge) lwidth(thick) lpattern(dash)), ///
        xline(2013 2014 2015 2016 2019 2022, lpattern(dot) lcolor(gs13) lwidth(thin)) ///
        title("New Cases", size(large) color("$WCTRL")) ///
        subtitle("Mean log new cases per court, treated vs. control cantons", size(medsmall) color(gs7)) ///
        xtitle("Year", size(medsmall)) ytitle("Mean log new cases", size(medsmall)) ///
        ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
        xlabel(, labsize(medsmall)) ///
        legend(order(1 "Ever-treated cantons" 2 "Never-treated cantons") ///
               rows(1) position(6) region(lcolor(none)) size(medsmall)) ///
        note("Dotted lines mark SNFJ adoption cohorts (2013-2016, 2019, 2022).", size(small) color(gs8)) ///
        $WREG
    graph export "$FigDir/trend_ln_entrados.png", replace width(2400)

    * Closed cases
    twoway ///
        (connected ln_terminados year if ever_treated == 1, ///
            lcolor("$WTREAT") mcolor("$WTREAT") msymbol(O) msize(medlarge) lwidth(thick)) ///
        (connected ln_terminados year if ever_treated == 0, ///
            lcolor("$WCTRL") mcolor("$WCTRL") msymbol(D) msize(medlarge) lwidth(thick) lpattern(dash)), ///
        xline(2013 2014 2015 2016 2019 2022, lpattern(dot) lcolor(gs13) lwidth(thin)) ///
        title("Closed Cases", size(large) color("$WCTRL")) ///
        subtitle("Mean log closed cases per court, treated vs. control cantons", size(medsmall) color(gs7)) ///
        xtitle("Year", size(medsmall)) ytitle("Mean log closed cases", size(medsmall)) ///
        ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
        xlabel(, labsize(medsmall)) ///
        legend(order(1 "Ever-treated cantons" 2 "Never-treated cantons") ///
               rows(1) position(6) region(lcolor(none)) size(medsmall)) ///
        note("Dotted lines mark SNFJ adoption cohorts (2013-2016, 2019, 2022).", size(small) color(gs8)) ///
        $WREG
    graph export "$FigDir/trend_ln_terminados.png", replace width(2400)

restore


* 3A. TWFE DiD - within-circuit (court FE + circuit x year FE)

encode circuitojudicial, gen(circuit_id)

foreach outcome in ln_entrados ln_terminados {

    display _newline "=== TWFE within-circuit: `outcome' ==="

    reghdfe `outcome' treat_on, ///
        absorb(code circuit_id#year) ///
        cluster(code)

    estimates store twfe_wc_`outcome'
}


* 3B. TWFE DiD - national (court FE + year FE)

foreach outcome in ln_entrados ln_terminados {

    display _newline "=== TWFE national: `outcome' ==="

    reghdfe `outcome' treat_on, ///
        absorb(code year) ///
        cluster(code)

    estimates store twfe_nat_`outcome'
}


* 4A. Event study - national (court + year FE, omit k = -1)

* Get sorted list of rel_time values
levelsof rel_time, local(rel_levels) separate(" ")

* Generate a dummy for each event-time period, omitting k = -1
foreach k of local rel_levels {
    if `k' != -1 {
        local klab = subinstr("`k'", "-", "m", .)
        gen D`klab' = (rel_time == `k') if !missing(rel_time)
        replace D`klab' = 0 if missing(rel_time)
    }
}

* Build ordered varlist and label mapping (skip Dm1 = omitted baseline)
local ordered_dummies ""
local ordered_labels ""

forvalues k = -10/0 {
    if `k' == -1 continue
    local klab = subinstr("`k'", "-", "m", .)
    capture confirm variable D`klab'
    if !_rc {
        local ordered_dummies `ordered_dummies' D`klab'
        local ordered_labels  `ordered_labels'  D`klab' = "`k'"
    }
}

forvalues k = 1/10 {
    capture confirm variable D`k'
    if !_rc {
        local ordered_dummies `ordered_dummies' D`k'
        local ordered_labels  `ordered_labels'  D`k' = "`k'"
    }
}

display "Ordered dummies: `ordered_dummies'"

foreach outcome in ln_entrados ln_terminados {

    display _newline "=== Event study (national): `outcome' ==="

    reghdfe `outcome' `ordered_dummies', ///
        absorb(code year) ///
        cluster(code)

    estimates store es_nat_`outcome'

* Outcome label for the title
    local oname "`outcome'"
    if "`outcome'" == "ln_entrados"   local oname "New Cases"
    if "`outcome'" == "ln_terminados" local oname "Closed Cases"

    coefplot es_nat_`outcome', ///
        vertical                                                  ///
        order(`ordered_dummies')                                  ///
        coeflabels(`ordered_labels')                              ///
        mcolor("$WTREAT") msymbol(O) msize(medium)                ///
        ciopts(recast(rcap) lcolor("$WCTRL") lwidth(medthin))     ///
        yline(0, lpattern(dash) lcolor(gs9))                      ///
        xline(10, lpattern(solid) lcolor("$WTREAT") lwidth(thin)) ///
        title("`oname': Event Study (National)", size(large) color("$WCTRL")) ///
        subtitle("Dynamic effect by years relative to SNFJ adoption", size(medsmall) color(gs7)) ///
        xtitle("Years relative to SNFJ adoption", size(medsmall)) ///
        ytitle("Coefficient (log points)", size(medsmall))        ///
        ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
        xlabel(, angle(45) labsize(small))                        ///
        note("Omitted period k = -1. Court & year FE; cluster-robust SE (court). Bars = 95% CI.", size(small) color(gs8)) ///
        $WREG drop(_cons)

    graph export "$FigDir/es_nat_`outcome'.png", replace width(2400)
}


* 4B. Event study - within-circuit (court + circuit x year FE)

foreach outcome in ln_entrados ln_terminados {

    display _newline "=== Event study (within-circuit): `outcome' ==="

    reghdfe `outcome' `ordered_dummies', ///
        absorb(code circuit_id#year) ///
        cluster(code)

    estimates store es_wc_`outcome'

* Outcome label for the title
    local oname "`outcome'"
    if "`outcome'" == "ln_entrados"   local oname "New Cases"
    if "`outcome'" == "ln_terminados" local oname "Closed Cases"

    coefplot es_wc_`outcome', ///
        vertical                                                  ///
        order(`ordered_dummies')                                  ///
        coeflabels(`ordered_labels')                              ///
        mcolor("$WTREAT") msymbol(O) msize(medium)                ///
        ciopts(recast(rcap) lcolor("$WCTRL") lwidth(medthin))     ///
        yline(0, lpattern(dash) lcolor(gs9))                      ///
        xline(10, lpattern(solid) lcolor("$WTREAT") lwidth(thin)) ///
        title("`oname': Event Study (Within Circuit)", size(large) color("$WCTRL")) ///
        subtitle("Dynamic within-circuit effect by years relative to SNFJ adoption", size(medsmall) color(gs7)) ///
        xtitle("Years relative to SNFJ adoption", size(medsmall)) ///
        ytitle("Coefficient (log points)", size(medsmall))        ///
        ylabel(, angle(0) grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
        xlabel(, angle(45) labsize(small))                        ///
        note("Omitted period k = -1. Court & circuit-by-year FE; cluster-robust SE (court). Bars = 95% CI.", size(small) color(gs8)) ///
        $WREG drop(_cons)

    graph export "$FigDir/es_wc_`outcome'.png", replace width(2400)
}


* 5. Summary coefplot (TWFE estimates across specifications)

coefplot ///
    (twfe_nat_ln_entrados,       label("New Cases - National"))        ///
    (twfe_wc_ln_entrados,        label("New Cases - Within circuit"))  ///
    (twfe_nat_ln_terminados,     label("Closed Cases - National"))     ///
    (twfe_wc_ln_terminados,      label("Closed Cases - Within circuit")), ///
    keep(treat_on) ///
    msymbol(O) msize(large) ///
    ciopts(recast(rcap) lwidth(medthin)) ///
    xline(0, lpattern(dash) lcolor(gs9)) ///
    title("TWFE DiD Estimates: Effect of SNFJ", size(large) color("$WCTRL")) ///
    subtitle("SNFJ x Post coefficient, by outcome and comparison", size(medsmall) color(gs7)) ///
    xtitle("Coefficient (log points)", size(medsmall)) ///
    xlabel(, grid glcolor(gs15) glwidth(vthin) labsize(medsmall)) ///
    ylabel(, labsize(medsmall)) ///
    legend(col(1) region(lcolor(none)) size(medsmall) position(6)) ///
    note("Bars = 95% CI. Cluster-robust SE (court).", size(small) color(gs8)) ///
    $WREG

graph export "$FigDir/twfe_summary.png", replace width(2400)


* 6. Main results table - TWFE DiD (Table 2)

* Console
esttab twfe_wc_ln_entrados   twfe_nat_ln_entrados   ///
       twfe_wc_ln_terminados twfe_nat_ln_terminados, ///
    keep(treat_on) coeflabels(treat_on "SNFJ x Post") ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N, fmt(%9.0fc) labels("Observations")) ///
    mtitles("WC" "Nat" "WC" "Nat") ///
    mgroups("Log new cases" "Log resolved cases", pattern(1 0 1 0)) ///
    title("Table 2. TWFE DiD - effect of SNFJ on contravention courts") ///
    nonumbers ///
    addnotes("WC = canton FE + circuit x year FE. Nat = canton FE + year FE." ///
             "Cluster-robust SEs (canton) in parentheses. * .10, ** .05, *** .01.")

* Overleaf-ready .tex
esttab twfe_wc_ln_entrados   twfe_nat_ln_entrados   ///
       twfe_wc_ln_terminados twfe_nat_ln_terminados ///
    using "table2_twfe.tex", replace booktabs label ///
    keep(treat_on) coeflabels(treat_on "SNFJ $\times$ Post") ///
    b(3) se(3) star(* 0.10 ** 0.05 *** 0.01) ///
    stats(N, fmt(%9.0fc) labels("Observations")) ///
    mtitles("Within-circuit" "National" "Within-circuit" "National") ///
    mgroups("$\ln(\text{entrados}+1)$" "$\ln(\text{terminados}+1)$", ///
            pattern(1 0 1 0) span prefix(\multicolumn{@span}{c}{) suffix(}) ///
            erepeat(\cmidrule(lr){@span})) ///
    nonumbers compress ///
    prehead("\begin{threeparttable}" "\begin{tabular}{l*{4}{c}}" "\toprule") ///
    postfoot("\bottomrule" ///
             "\end{tabular}" ///
             "\begin{tablenotes}[flushleft]" ///
             "\footnotesize" ///
             "\item \textit{Notes:} WC columns absorb canton FE and circuit-by-year FE; National columns absorb canton FE and year FE. Cluster-robust standard errors in parentheses (canton level). * \$p<0.10\$; ** \$p<0.05\$; *** \$p<0.01\$." ///
             "\end{tablenotes}" ///
             "\end{threeparttable}")


log close
