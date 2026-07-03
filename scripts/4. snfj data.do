* Load project directories if globals are not set
if "$root" == "" do "_SetDir.do"

*Cleaning and merging SNFJ data


cd "$DataDir"

***********Facilitadores dataset

*I found a dataset of judicial facilitators. This one has information from 2019 to 2025. It shows how many facilitators are there in each court, and a monthly report of their activities divided into: advisories, educational talks, orientations, and conciliations. This dataset will be useful to: create the treatment variable and include some controls, like number of facilitators, education level, profession, etc. However, this dataset is not complete. The information of 2016, 2017 and 2018, is in Excel dataframes that I will need to clean and append to have the full sample.

*Judicial facilitators data
import delimited "PJCROD_Facilitadores_V1.csv"

*Checking dates
gen date = date(feccreacion, "YMD")
format date %td
gen year = year(date)
gen month = month(date)

*Generating an ID for each different facilitator
egen fac_id = group(provincia profesion canton distrito año_de_nacimiento escolaridad nom_despacho_adscrito)

*Save dataset
save "facilitadores.dta", replace

*Cleaning facilitadores

use facilitadores.dta, clear

**Creating age variables
gen age = year(today()) - año_de_nacimiento

**Creating years_education
gen years_education = .
replace years_education = 0 if escolaridad == "Sin Escolaridad"
replace years_education = 3 if escolaridad == "Primaria Incompleta"
replace years_education = 6 if escolaridad == "Primaria Completa"
replace years_education = 9 if escolaridad == "Secundaria Incompleta"
replace years_education = 12 if escolaridad == "Secundaria Completa"
replace years_education = 13 if escolaridad == "Técnico Completo"
replace years_education = 10 if escolaridad == "Técnico Incompleto"
replace years_education = 17 if escolaridad == "Universidad Completa"
replace years_education = 15 if escolaridad == "Universidad Incompleta"

bys nom_despacho_adscrito: egen avg_educ_juzgado = mean(years_education)
bys nom_despacho_adscrito: egen avg_age_juzgado = mean(age)

*Correcting naming issues
replace nom_despacho_adscrito = "JUZGADO CONTRAVENCIONAL DE GUÁCIMO (CONTRAVENCIONAL)" if nom_despacho_adscrito == "JUZGADO CONTRAVENCIONAL DE GUÁCIMO (PENSIÓN ALIMENTARIA)"
replace nom_despacho_adscrito = "JUZGADO CONTRAVENCIONAL DE LA CRUZ (CONTRAVENCIONAL)" if nom_despacho_adscrito == "JUZGADO CONTRAVENCIONAL DE LA CRUZ (PENSIÓN ALIMENTARIA)"
replace nom_despacho_adscrito = "JUZGADO CONTRAVENCIONAL Y TRÁNSITO DEL II CIRCUITO JUDICIAL DE GUANACASTE (CONTRAVENCIONAL)" if nom_despacho_adscrito == "JUZGADO DE PENSIONES ALIMENTARIAS DEL II CIRCUITO JUDICIAL DE GUANACASTE"


collapse (sum) totalmediaciones mediconacuerdo medisinacuerdo totalmedimujer totalmedihombre totalpersonasmedi totalacomp acomppj acompotros totalacompmujer totalacomphombre totalpersonasacomp totalcharlas totalcharlasmujer totalcharlashombre totalpersonascharlas totalorient totalorientmujer totalorienthombre totalpersonasorient totaldiligencias diligenjuzgado diligenvecino diligenotro totalapoyosfp (first) canton avg_age_juzgado avg_educ_juzgado, by (nom_despacho_adscrito year)

*Extra cleaning
* 1) lower
replace canton = ustrlower(canton)

* 2) quitar acentos/diacríticos:
replace canton = ustrnormalize(canton, "nfd")
replace canton = ustrregexra(canton, "\p{M}", "")
replace canton = ustrnormalize(canton, "nfc")
replace canton = subinstr(canton, "ñ", "n", .)


*fixing location issues
replace canton = "garabito" if canton == "turrubares"
replace canton = "la fortuna" if nom_despacho_adscrito == "JUZGADO CONTRAVENCIONAL DE LA FORTUNA (PENSIÓN ALIMENTARIA)"
replace canton = "puerto jimenez" if nom_despacho_adscrito == "JUZGADO CONTRAVENCIONAL DE PUERTO JIMÉNEZ (CONTRAVENCIONAL)"
replace canton = "cobano" if nom_despacho_adscrito == "JUZGADO CONTRAVENCIONAL DE CÓBANO (CONTRAVENCIONAL)"
replace canton = "jicaral" if nom_despacho_adscrito == "JUZGADO CONTRAVENCIONAL DE JICARAL (PENSIÓN ALIMENTARIA)"
replace canton = "monteverde" if nom_despacho_adscrito == "JUZGADO CONTRAVENCIONAL DE MONTEVERDE (CONTRAVENCIONAL)"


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

drop nom_despacho_adscrito

*changing name talamanca to bribri to correctly match master
replace canton = "bribri" if canton == "talamanca"

* Collapse to canton-year level 
collapse (sum) totalmediaciones mediconacuerdo medisinacuerdo totalmedimujer totalmedihombre totalpersonasmedi totalacomp acomppj acompotros totalacompmujer totalacomphombre totalpersonasacomp totalcharlas totalcharlasmujer totalcharlashombre totalpersonascharlas totalorient totalorientmujer totalorienthombre totalpersonasorient totaldiligencias diligenjuzgado diligenvecino diligenotro totalapoyosfp (mean) avg_age_juzgado avg_educ_juzgado (first) begin_year, by(canton year)

save "snfj_1.dta", replace
