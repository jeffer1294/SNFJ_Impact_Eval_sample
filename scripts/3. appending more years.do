* Load project directories if globals are not set
if "$root" == "" do "_SetDir.do"

***Appending extra years to master

cd "$DataDir"

use "estadisticasjud_final.dta", clear

*drop 2019 and 2020 because they are already in master
drop if ano==2019 | ano==2020

*append with master
append using "master.dta"
capture drop _merge

*cleaning one wrong name
replace canton = "san joaquin" if canton== "san joaquin de flores"

*uniforming names
* 1) Guardar el dataset actual
tempfile base
save `base', replace

* 2) Crear tabla canton -> juzgado_2025
preserve
keep if ano == 2025
keep canton juzgado
bys canton: keep if _n==1   
rename juzgado juzgado_2025
tempfile map2025
save `map2025', replace
restore

* 3) Traer el juzgado 2025 a todos los años
merge m:1 canton using `map2025', nogen

* 4) Reemplazar el juzgado por el de 2025
replace juzgado = juzgado_2025 if !missing(juzgado_2025)
drop juzgado_2025

*filling missing court codes

bys canton: egen code_canton = max(code)
replace code = code_canton if missing(code)
drop code_canton

**cleaning and filling circuitojudicial

* 0) Asegurar string y limpiar espacios
replace circuitojudicial = strtrim(itrim(circuitojudicial))

* 1) lower (Unicode-safe)
replace circuitojudicial = ustrlower(circuitojudicial)

* 2) quitar acentos/diacríticos:

replace circuitojudicial = ustrnormalize(circuitojudicial, "nfd")
replace circuitojudicial = ustrregexra(circuitojudicial, "\p{M}", "")
replace circuitojudicial = ustrnormalize(circuitojudicial, "nfc")
replace circuitojudicial = subinstr(circuitojudicial, "ñ", "n", .)

sort canton ano

* crear variable auxiliar con el primer valor no-missing por cantón
by canton: gen circuito_fill = circuitojudicial if circuitojudicial != "" & !missing(circuitojudicial)
by canton: replace circuito_fill = circuito_fill[_n-1] if missing(circuito_fill)

* llenar los missing
replace circuitojudicial = circuito_fill if missing(circuitojudicial) | circuitojudicial==""

drop circuito_fill

bys canton: egen cj_mode = mode(circuitojudicial), maxmode
replace circuitojudicial = cj_mode if circuitojudicial==""
drop cj_mode

*dropping one court
drop if missing(juzgado)

save master_v2.dta, replace
