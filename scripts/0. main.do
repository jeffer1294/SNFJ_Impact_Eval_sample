/*
MASTER DO FILE - Impact Evaluation of the SNFJ (Costa Rica)
Jefferson Rodriguez-Najera - 07/03/2026

Before running this code, the following 2 steps are necessary:
1. Open _SetDir.do and change the root directory to match your machine.
2. Make sure the folders mentioned in _SetDir.do (scripts, data, logs, figures)
   exist inside your root. Create them if they don't.
*/


* Make sure Stata is in the scripts folder, then load directories.
do _SetDir.do

/*
DATASETS PROVIDED IN THIS REPOSITORY (data/)

master_v3.dta   - Analysis panel for the contravention-court DiD (used by script 6).
familia.dta     - Family-court panel for the spillover analysis (used by script 8).
pensiones.dta   - Child-support (pensiones alimentarias) panel (used by script 8).
violencia.dta   - Domestic-violence panel (used by script 8).

These are cleaned, analysis-ready datasets, so scripts 6 and 8 run directly on them.
Scripts 1-5 and 7 are the data-construction pipeline and are provided FOR REFERENCE
ONLY: they require the raw judicial-statistics and SNFJ source files, which are not
distributed in this repository.
*/

/*
KEY VARIABLES

canton        - Canton (unit of analysis) this is an approximation to the name of the courts to avoid naming convention issues when merging
year          - Calendar year
begin_year    - Year the canton adopts the SNFJ (missing = never treated)
entrados      - New cases filed
terminados    - Cases resolved
ever_treated  - 1 if the canton ever adopts the SNFJ
treat_on      - DiD interaction (ever_treated x post)
*/

******************* Data construction (reference only - requires raw data)

* do "$CodeDir/1. appending outcome data.do"
* do "$CodeDir/2. cleaning data 2021.do"
* do "$CodeDir/3. appending more years.do"
* do "$CodeDir/4. snfj data.do"
* do "$CodeDir/5. merging snfj to master.do"
* do "$CodeDir/7. appending other.do"

******************* Analysis (runs on the provided datasets)

* Baseline TWFE DiD and event study - contravention courts
do "$CodeDir/6. did_analysis.do"

* Spillover TWFE DiD and event study - family, domestic violence, pensiones
do "$CodeDir/8. did_spillovers.do"

/*
Modern staggered-adoption estimators (Callaway & Sant'Anna) and additional robustness tests are part of the ongoing paper and are still under review, so they are not included here.
*/


