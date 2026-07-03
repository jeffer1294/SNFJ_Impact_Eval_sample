* Load project directories if globals are not set
if "$root" == "" do "_SetDir.do"

*****Cleaning estadisticasjudiciales

*-ESTADISTICAS JUDICIALES
cd "$DataDir"

clear

*Appending files

local filelist : dir . files "EstadisticasJudiciales*.xlsx"

local first = 1

foreach f of local filelist {
    display "Importing file: `f'"

    if `first' {
        import excel using "`f'", first clear
        save estadisticasjud.dta, replace
        local first = 0
    }
    else {
        import excel using "`f'", first clear
        append using estadisticasjud.dta
        save estadisticasjud.dta, replace
    }
}

use estadisticasjud.dta, clear

***conserving variables only of contraventional courts

keep if strpos(lower(NombredeOficina), "contravencional") > 0

rename NombredeOficina juzgado

levelsof juzgado, local(lista_juzgado)

**renaming

* Normalizar texto: mayúsculas, sin tildes, sin espacios dobles
gen strL juzgado_norm = ustrupper(juzgado)
replace juzgado_norm = ustrnormalize(juzgado_norm, "nfd")
replace juzgado_norm = ustrregexra(juzgado_norm, "\p{Mark}+", "")
replace juzgado_norm = ustrregexra(juzgado_norm, "[[:space:]]+", " ")
replace juzgado_norm = strtrim(juzgado_norm)

* Todo lo que está antes del primer paréntesis
gen strL juzgado_base = ustrregexra(juzgado_norm, "\s*\(.*$", "")
replace juzgado_base = strtrim(juzgado_base)

***Keeping just contraventional data

* Extraer texto dentro del paréntesis
gen strL materia = ""
replace materia = ustrregexs(1) if ustrregexm(juzgado_norm, "\((.*)\)")
replace materia = strtrim(materia)

gen byte flag_contrav = ///
    regexm(materia, "MATERIA FALTAS Y CONTRAVENCIONES") | ///
    regexm(materia, "CONTRAVENCIONAL")
replace flag_contrav=1 if missing(materia)

*dropping not contraventional offices
destring CódigodeOficina, gen(code)
drop CódigodeOficina


foreach c in 0171 0316 0626 0680 0771 0805 0806 0807 0847 0860 0872 0876 0881 0891 0917 0926 0934 0943 1005 1097 1116 1126 1149 1289 1315 1334 1424 1428 1439 1444 1450 1451 1456 1460 1465 1470 1474 1479 1483 1487 1491 1496 1501 1506 1511 1535 1540 1544 1558 1562 1567 1572 1577 1582 1594 1599 1604 1689 1692 1697 1701 1705 1710 1715 1718 1725 1730 1733 1736 1740 1744 1749 1753 1757 1778 2020 2056 {
    replace flag_contrav = 1 if code == `c'
}


*dropping data unuseful
drop if flag_contrav==0
drop if code==0318
drop if code==2056


**naming conventions
replace juzgado_base = "JUZGADO CONTRAVENCIONAL DEL II CIRCUITO JUDICIAL DE ALAJUELA" if juzgado_base == "JUZGADO CONTRAVENCIONAL Y PENSIONES ALIMENTARIAS DEL II CIRCUITO JUDICIAL DE ALAJUELA" | juzgado_base== "JUZGADO CONTRAVENCIONAL Y TRANSITO DEL II CIRCUITO JUDICIAL DE ALAJUELA"
replace juzgado_base = "JUZGADO CONTRAVENCIONAL DE SANTA CRUZ" if juzgado_base == "JUZGADO CONTRAVENCIONAL Y PENSIONES ALIMENTARIAS DE SANTA CRUZ"
replace juzgado_base = "JUZGADO CONTRAVENCIONAL DEL I CIRCUITO JUDICIAL DE LA ZONA ATLANTICA" if code == 0860
replace juzgado_base = "JUZGADO CONTRAVENCIONAL DEL III CIRCUITO JUDICIAL DE ALAJUELA" if code==0316
replace juzgado_base = "JUZGADO CONTRAVENCIONAL DEL II CIRCUITO JUDICIAL DE GUANACASTE" if code==0872
replace juzgado_base = "JUZGADO CONTRAVENCIONAL DEL I CIRCUITO JUDICIAL DE LA ZONA SUR" if code==1126
replace juzgado_base = "JUZGADO CONTRAVENCIONAL DEL II CIRCUITO JUDICIAL DE ALAJUELA" if code==1289
replace juzgado_base = "JUZGADO CONTRAVENCIONAL DEL II CIRCUITO JUDICIAL DE LA ZONA SUR" if code==1428

drop juzgado LegajosdeEjecución Reactivados Testimoniodepiezas juzgado_norm materia flag_contrav Inactivos
rename juzgado_base juzgado
rename Año ano
rename Mes month
rename CirculanteInicial circulanteinicial
rename CirculanteFinal circulanteentramite
rename Nuevos entrados
rename Reentrados reentrados
rename Resueltos terminados

sort code ano month

collapse (firstnm) circulanteinicial (lastnm) circulanteentramite (sum) entrados reentrados terminados (first) juzgado, by(ano code)

gen str244 juzgado_key = juzgado
replace juzgado_key = strtrim(itrim(juzgado_key))
drop juzgado
rename juzgado_key juzgado

save estadisticasjud.dta, replace

preserve
clear
import excel "juzgados_unicos_con_canton.xlsx", first
replace canton = lower(canton)
gen str244 juzgado_key = juzgado
replace juzgado_key = strtrim(itrim(juzgado_key))
drop juzgado
rename juzgado_key juzgado
save juzgados_unicos_con_canton.dta, replace
restore

merge m:1 juzgado using "juzgados_unicos_con_canton.dta"

drop _merge
save estadisticasjud_final.dta, replace


