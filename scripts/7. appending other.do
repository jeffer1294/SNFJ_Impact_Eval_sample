* Load project directories if globals are not set
if "$root" == "" do "_SetDir.do"

clear
cd "$DataDir/raw data/familia"

local files : dir "." files "*.xlsx"   
tempfile master
local first = 1

foreach f of local files {
    if regexm("`f'", "([0-9]{4})") local year = regexs(1)
    import excel "`f'", firstrow clear  
    gen year = `year'
	if `first' {
        save `master', replace
        local first = 0
    }
    else {
        append using `master', force
        save `master', replace
		
    }
}

use `master', clear

*Cleaning

drop if missing(canton)

keep year A canton circulanteinicial entrados terminados circulanteentramite 

*** Creating variable of year of first implementation of the program

gen begin_year = .

replace begin_year = 2013 if ///
    inlist(canton, "san carlos", "la fortuna", "upala", "los chiles", "guatuso") | ///
    inlist(canton, "pococi", "guacimo", "siquirres")

replace begin_year = 2014 if ///
    inlist(canton, "esparza", "puntarenas", "cobano", "montes de oro", "monteverde") | ///
    inlist(canton, "miramar", "perez zeledon", "buenos aires", "garabito", "sarapiqui")

replace begin_year = 2015 if ///
    inlist(canton, "puriscal", "la cruz", "liberia", "bagaces", "canas") | ///
    inlist(canton, "tilaran", "abangares", "santa cruz", "nicoya", "carrillo") | ///
    inlist(canton, "jicaral", "nandayure", "hojancha")

replace begin_year = 2016 if ///
    inlist(canton, "quepos", "parrita", "golfito", "puerto jimenez") | ///
    inlist(canton, "osa", "corredores", "coto brus")

replace begin_year = 2021 if ///
    inlist(canton, "matina", "limon", "talamanca", "turrialba")

replace begin_year = 2022 if /// careful with this one because these courts don't appear in this dataset because technical issues, I have to add this to master
    inlist(canton, "heredia", "acosta", "tarrazu")

gen subject = "familia"

rename A juzgado

save "familia.dta", replace


********************pensiones

clear
cd "$DataDir/raw data/pensiones alimentarias"

local files : dir "." files "*.xlsx"   
tempfile master
local first = 1

foreach f of local files {
    if regexm("`f'", "([0-9]{4})") local year = regexs(1)
    import excel "`f'", firstrow clear   
    gen year = `year'
	capture destring circulanteinicial, replace force
    capture destring entrados, replace force
    capture destring terminados, replace force
    capture destring circulanteentramite, replace force
	if `first' {
        save `master', replace
        local first = 0
    }
    else {
        append using `master', force
        save `master', replace
		
    }
}

use `master', clear

*Cleaning

drop if missing(canton)

keep year juzgado canton circulanteinicial entrados terminados circulanteentramite 

replace canton = trim(canton)

replace canton = "goicoechea" if canton == "goicochea"
replace canton = "quepos" if canton == "aguirre"
replace canton = "sarchi" if canton == "valverde vega"

collapse (first) juzgado (sum) circulanteinicial entrados terminados circulanteentramite, by (canton year)

*** Creating variable of year of first implementation of the program

gen begin_year = .

replace begin_year = 2013 if ///
    inlist(canton, "san carlos", "la fortuna", "upala", "los chiles", "guatuso") | ///
    inlist(canton, "pococi", "guacimo", "siquirres")

replace begin_year = 2014 if ///
    inlist(canton, "esparza", "puntarenas", "cobano", "montes de oro", "monteverde") | ///
    inlist(canton, "miramar", "perez zeledon", "buenos aires", "garabito", "sarapiqui")

replace begin_year = 2015 if ///
    inlist(canton, "puriscal", "la cruz", "liberia", "bagaces", "canas") | ///
    inlist(canton, "tilaran", "abangares", "santa cruz", "nicoya", "carrillo") | ///
    inlist(canton, "jicaral", "nandayure", "hojancha")

replace begin_year = 2016 if ///
    inlist(canton, "quepos", "parrita", "golfito", "puerto jimenez") | ///
    inlist(canton, "osa", "corredores", "coto brus")

replace begin_year = 2021 if ///
    inlist(canton, "matina", "limon", "talamanca", "turrialba")

replace begin_year = 2022 if /// careful with this one because these courts don't appear in this dataset because technical issues, I have to add this to master
    inlist(canton, "heredia", "acosta", "tarrazu")

gen subject = "pensiones"

save "pensiones.dta", replace


********************violencia

clear
cd "$DataDir/raw data/violencia domestica"

local files : dir "." files "*.xlsx"   
tempfile master
local first = 1

foreach f of local files {
    if regexm("`f'", "([0-9]{4})") local year = regexs(1)
    import excel "`f'", firstrow clear   
    gen year = `year'
	   
    capture destring circulanteinicial, replace force
    capture destring entrados, replace force
    capture destring terminados, replace force
    capture destring circulanteentramite, replace force
	if `first' {
        save `master', replace
        local first = 0
    }
    else {
        append using `master', force
        save `master', replace
		
    }
}

use `master', clear

*Cleaning

drop if missing(canton)

keep year juzgado canton circulanteinicial entrados terminados circulanteentramite 

replace canton = trim(canton)

replace canton = "goicoechea" if canton == "goicochea"
replace canton = "quepos" if canton == "aguirre"
replace canton = "sarchi" if canton == "valverde vega"
replace canton = "la fortuna" if canton == "fortuna"

collapse (first) juzgado (sum) circulanteinicial entrados terminados circulanteentramite, by (canton year)

*** Creating variable of year of first implementation of the program

gen begin_year = .

replace begin_year = 2013 if ///
    inlist(canton, "san carlos", "la fortuna", "upala", "los chiles", "guatuso") | ///
    inlist(canton, "pococi", "guacimo", "siquirres")

replace begin_year = 2014 if ///
    inlist(canton, "esparza", "puntarenas", "cobano", "montes de oro", "monteverde") | ///
    inlist(canton, "miramar", "perez zeledon", "buenos aires", "garabito", "sarapiqui")

replace begin_year = 2015 if ///
    inlist(canton, "puriscal", "la cruz", "liberia", "bagaces", "canas") | ///
    inlist(canton, "tilaran", "abangares", "santa cruz", "nicoya", "carrillo") | ///
    inlist(canton, "jicaral", "nandayure", "hojancha")

replace begin_year = 2016 if ///
    inlist(canton, "quepos", "parrita", "golfito", "puerto jimenez") | ///
    inlist(canton, "osa", "corredores", "coto brus")

replace begin_year = 2021 if ///
    inlist(canton, "matina", "limon", "talamanca", "turrialba")

replace begin_year = 2022 if /// careful with this one because these courts don't appear in this dataset because technical issues, I have to add this to master
    inlist(canton, "heredia", "acosta", "tarrazu")

gen subject = "violencia"


save "violencia.dta", replace


