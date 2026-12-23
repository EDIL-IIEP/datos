*******************************************************
*   ARMAR LA BASE DEL TABLERO "PANORAMA DEL EMPLEO"    *
*******************************************************
// Lo llama correr_trimestre.do cuando ARMAR_PAGINA_EMPLEO = 1.
//
// Junta tres fuentes y guarda empleo/data/empleo.csv (la base que lee la página):
//   - empleo_microdatos.csv (carpeta del trimestre): trimestre actual e interanual
//   - serie_tasas.csv (repo): serie larga de tasas; se le suman solas las tasas nuevas
//   - datos_manuales.csv (repo): tasas del informe del INDEC que salen antes que los
//     microdatos. Si un dato está en dos fuentes, MANDA EL MANUAL.
// Antes de guardar controla todo. Si algo no cuadra, lista TODOS los problemas y
// no toca la base de la página.

version 17
local claves "indicador variable categoria subgrupo periodo"


**#------------- programas auxiliares -------------

* Lee un CSV con el formato de la página (todo como texto; valor numérico)
capture program drop leer_csv_pagina
program define leer_csv_pagina
    version 17
    args archivo
    capture confirm file "`archivo'"
    if _rc {
        di as error "No encuentro `archivo'"
        exit 601
    }
    * Sin nombres de variables: así no molesta la marca BOM que agrega Excel
    import delimited using "`archivo'", delimiter(";") varnames(nonames) ///
        stringcols(_all) encoding("utf-8") clear
    forvalues i = 1/8 {
        capture confirm variable v`i'
        if _rc gen str1 v`i' = ""
    }
    keep v1-v8
    drop in 1
    rename (v1 v2 v3 v4 v5 v6 v7 v8) (indicador variable categoria subgrupo periodo valor unidad nota)
    foreach v of varlist _all {
        quietly replace `v' = strtrim(`v')
    }
    * Filas vacías (por ejemplo, las ";;;;;;;" que agrega Excel al final)
    quietly drop if indicador == "" & variable == "" & categoria == "" & periodo == ""
    gen double valor_n = real(subinstr(valor, ",", ".", .))
    drop valor
    rename valor_n valor
    order indicador variable categoria subgrupo periodo valor unidad nota
end

* Guarda con el formato de la página: ; como separador, punto decimal,
* personas sin decimales y el resto con hasta 4 decimales
capture program drop guardar_csv_pagina
program define guardar_csv_pagina
    version 17
    args archivo
    preserve
    gen str30 _v = cond(unidad == "personas", string(round(valor), "%20.0f"), ///
                                             string(round(valor, 0.0001), "%20.4f"))
    replace _v = strtrim(_v)
    forvalues i = 1/4 {
        replace _v = substr(_v, 1, length(_v) - 1) if strpos(_v, ".") & substr(_v, -1, 1) == "0"
    }
    replace _v = substr(_v, 1, length(_v) - 1) if substr(_v, -1, 1) == "."
    drop valor
    rename _v valor
    export delimited indicador variable categoria subgrupo periodo valor unidad nota ///
        using "`archivo'", delimiter(";") replace
    restore
end


**#------------- 1. LEER -------------

tempfile st se ma mi permitidas

leer_csv_pagina "$CARPETA_EMPLEO/empleo_microdatos.csv"
save `st'
quietly levelsof periodo, local(per_stata) clean
local n_stata : word count `per_stata'

* Serie larga (si todavía no existe, arranca vacía)
capture confirm file "$SERIE_TASAS"
if !_rc leer_csv_pagina "$SERIE_TASAS"
else {
    use `st', clear
    keep if 0
    di as error "OJO: no hay serie larga todavía. Corré con HACER_SERIE_LARGA = 1."
}

* Saca de la serie los trimestres que vienen de Stata y suma las tasas nuevas
merge 1:1 `claves' using `st', keep(master) nogenerate
tempfile vieja
save `vieja'
use `st', clear
keep if inlist(indicador, "actividad", "empleo", "desocupacion", "subocupacion") & ///
        inlist(variable, "total", "15ymas", "15a24", "25a64")
append using `vieja'
sort indicador variable categoria periodo
save `se'
guardar_csv_pagina "$SERIE_TASAS"
quietly levelsof periodo, local(per_serie) clean
local p1 : word 1 of `per_serie'
local pN : word `: word count `per_serie'' of `per_serie'
di as text "Serie larga: " as result "`p1' a `pN'"

* Microdatos: Stata + la parte de la serie que no está en Stata
use `se', clear
merge 1:1 `claves' using `st', keep(master) nogenerate
append using `st'
save `mi'

* Datos manuales
leer_csv_pagina "$MANUAL_EMPLEO"
local np 0
* Filas repetidas: si dicen lo mismo se deja una; si tienen valores distintos, se frena
quietly duplicates tag `claves', gen(_dup)
quietly count if _dup > 0
if r(N) > 0 {
    bysort `claves' (valor): gen byte _distinto = valor[1] != valor[_N]
    quietly count if _distinto
    if r(N) > 0 {
        di as error "- datos_manuales.csv tiene el mismo dato con valores distintos (dejar una sola fila de cada uno):"
        list `claves' valor nota if _distinto, noobs clean
        local ++np
    }
    else di as text "Aviso: datos_manuales.csv tenía filas repetidas con el mismo valor; se usa una sola."
    quietly by `claves': keep if _n == 1
    drop _distinto
}
drop _dup
save `ma'
local n_manual = _N


**#------------- 2. SUPERPOSICIONES (manda el manual) -------------

if `n_manual' > 0 {
    use `mi', clear
    rename (valor unidad nota) (valor_micro unidad_micro nota_micro)
    merge 1:1 `claves' using `ma', keep(match) nogenerate
    if _N > 0 {
        di as text _n "`=_N' datos están en los microdatos y en la base manual; se usa el manual."
        gen double dif = valor - valor_micro
        quietly count if (unidad == "%" & abs(dif) > 0.15) | (unidad == "personas" & abs(dif) / valor_micro > 0.01)
        if r(N) > 0 {
            di as error "OJO: estos difieren más que por redondeo:"
            list `claves' valor_micro valor if (unidad == "%" & abs(dif) > 0.15) | ///
                (unidad == "personas" & abs(dif) / valor_micro > 0.01), noobs clean
        }
    }
}

use `mi', clear
if `n_manual' > 0 {
    merge 1:1 `claves' using `ma', keep(master) nogenerate
    append using `ma'
}


**#------------- 3. CONTROLES -------------
// Junta todos los problemas y los muestra juntos. Si hay alguno, no guarda.

quietly count if missing(valor)
if r(N) > 0 {
    di as error "- Hay `r(N)' valores vacíos o no numéricos."
    local ++np
}
quietly count if !ustrregexm(periodo, "^[0-9]{4}T[1-4]$")
if r(N) > 0 {
    di as error "- Hay `r(N)' períodos sin formato AAAAT#:"
    list periodo if !ustrregexm(periodo, "^[0-9]{4}T[1-4]$"), noobs clean
    local ++np
}
quietly count if !inlist(unidad, "%", "personas", "horas")
if r(N) > 0 {
    di as error "- Hay `r(N)' filas con unidad distinta de %, personas y horas."
    local ++np
}
quietly duplicates report `claves'
if r(unique_value) != r(N) {
    di as error "- Hay filas repetidas."
    local ++np
}

* Tasas y personas: solo las poblaciones del tablero
quietly count if inlist(indicador, "actividad", "empleo", "desocupacion", "subocupacion", ///
        "poblacion", "activos", "desocupados", "subocupados") & ///
        !inlist(variable, "total", "15ymas", "15a24", "25a64")
if r(N) > 0 {
    di as error "- Hay tasas con poblaciones que el tablero no conoce:"
    tab variable if inlist(indicador, "actividad", "empleo", "desocupacion", "subocupacion", ///
        "poblacion", "activos", "desocupados", "subocupados") & ///
        !inlist(variable, "total", "15ymas", "15a24", "25a64")
    local ++np
}

* Nombres de categorías: tienen que coincidir con empleo/config.js
* (las 43 ocupaciones a 2 dígitos no se controlan una por una)
preserve
clear
input str40 variable str120 categoria
"total" "Total"
"total" "Hombres"
"total" "Mujeres"
"15ymas" "Total"
"15ymas" "Hombres"
"15ymas" "Mujeres"
"15a24" "Total"
"15a24" "Hombres"
"15a24" "Mujeres"
"25a64" "Total"
"25a64" "Hombres"
"25a64" "Mujeres"
"pluriempleo" "Total"
"pluriempleo" "Hombres"
"pluriempleo" "Mujeres"
"genero" "Hombres"
"genero" "Mujeres"
"edad" "15 a 24 años"
"edad" "25 a 44 años"
"edad" "45 a 64 años"
"edad" "65 años y más"
"educacion" "Hasta secundario incompleto"
"educacion" "Secundario completo/Universitario incompleto"
"educacion" "Universitario completo"
"region" "GBA"
"region" "NOA"
"region" "NEA"
"region" "Cuyo"
"region" "Pampeana"
"region" "Patagonia"
"categ_ocupacional" "Patrón"
"categ_ocupacional" "Cuenta propia"
"categ_ocupacional" "Asalariado"
"categ_ocupacional" "Trabajador familiar sin remuneración"
"sector_economico" "Industria"
"sector_economico" "Construcción"
"sector_economico" "Comercio"
"sector_economico" "Transporte y comunicaciones"
"sector_economico" "Servicios financ. y prof."
"sector_economico" "Servicios personales"
"sector_economico" "Serv. Doméstico"
"sector_economico" "Sector público"
"sector_economico" "Otros"
"tamano_empresa" "Hasta 5 trabajadores"
"tamano_empresa" "Entre 6 y 40 trabajadores"
"tamano_empresa" "Más de 40 trabajadores"
"ocupacion_ciuo1" "Directores y gerentes"
"ocupacion_ciuo1" "Profesionales científicos e intelectuales"
"ocupacion_ciuo1" "Técnicos y profesionales de nivel medio"
"ocupacion_ciuo1" "Personal de apoyo administrativo"
"ocupacion_ciuo1" "Trabajadores de los servicios y vendedores"
"ocupacion_ciuo1" "Agricultores y trabajadores agropecuarios calificados"
"ocupacion_ciuo1" "Oficiales, operarios y artesanos"
"ocupacion_ciuo1" "Operadores de instalaciones y máquinas"
"ocupacion_ciuo1" "Ocupaciones elementales"
"ocupacion_ciuo1" "Ocupaciones militares"
"ocupacion_ciuo1" "Sin información"
"categoria_formalidad" "Asalariados formales"
"categoria_formalidad" "Asalariados informales"
"categoria_formalidad" "Independientes formales"
"categoria_formalidad" "Independientes informales"
"categoria_formalidad" "Sin información"
"horas_tramo" "Menos de 15 horas"
"horas_tramo" "15 a 34 horas"
"horas_tramo" "35 a 45 horas"
"horas_tramo" "Más de 45 horas"
"edad_genero" "15 a 24 años"
"edad_genero" "25 a 44 años"
"edad_genero" "45 a 64 años"
"edad_genero" "65 años y más"
"horas" "Ocupación principal"
"horas" "Ocupación secundaria"
"horas" "Total de las ocupaciones"
end
* Aglomerados: los mismos nombres que usa informalidad
foreach a in "Gran La Plata" "Bahía Blanca - Cerri" "Gran Rosario" "Gran Santa Fe" ///
    "Gran Paraná" "Posadas" "Gran Resistencia" "Comodoro Rivadavia - Rada Tilly" ///
    "Gran Mendoza" "Corrientes" "Gran Córdoba" "Concordia" "Formosa" ///
    "Neuquén - Plottier" "Santiago del Estero - La Banda" "Jujuy - Palpalá" ///
    "Río Gallegos" "Gran Catamarca" "Gran Salta" "La Rioja" "Gran San Luis" ///
    "Gran San Juan" "Gran Tucumán - Tafí Viejo" "Santa Rosa - Toay" ///
    "Ushuaia - Río Grande" "Ciudad Autónoma de Buenos Aires" "Partidos del GBA" ///
    "Mar del Plata" "Río Cuarto" "San Nicolás - Villa Constitución" ///
    "Rawson - Trelew" "Viedma - Carmen de Patagones" {
    local n = _N + 1
    quietly set obs `n'
    quietly replace variable  = "aglomerado" in `n'
    quietly replace categoria = "`a'" in `n'
}
gen byte ok = 1
save `permitidas'
restore

preserve
keep if variable != "ocupacion_ciuo2"
merge m:1 variable categoria using `permitidas', keep(master match) nogenerate
quietly count if missing(ok)
if r(N) > 0 {
    di as error "- Hay categorías que no están en la lista (revisar nombres):"
    contract variable categoria if missing(ok)
    list variable categoria, noobs clean
    local ++np
}
restore

* Composiciones que tienen que sumar 100
preserve
keep if indicador == "composicion_ocupados"
collapse (sum) suma = valor, by(variable subgrupo periodo)
quietly count if abs(suma - 100) > 0.5
if r(N) > 0 {
    di as error "- Hay composiciones que no suman 100:"
    list if abs(suma - 100) > 0.5, noobs clean
    local ++np
}
restore

* Porcentajes entre 0 y 100, horas razonables
quietly count if unidad == "%" & (valor < 0 | valor > 100)
if r(N) > 0 {
    di as error "- Hay `r(N)' porcentajes fuera de 0-100."
    local ++np
}
quietly count if unidad == "horas" & (valor <= 0 | valor > 100)
if r(N) > 0 {
    di as error "- Hay `r(N)' valores de horas fuera de 0-100."
    local ++np
}

* Los microdatos tienen que traer dos trimestres interanuales
local pa : word 1 of `per_stata'
local pb : word 2 of `per_stata'
local pa_esperado = string(real(substr("`pb'", 1, 4)) - 1) + substr("`pb'", 5, 2)
if `n_stata' != 2 | "`pa'" != "`pa_esperado'" {
    di as error "- empleo_microdatos.csv debería tener dos trimestres interanuales y tiene: `per_stata'"
    local ++np
}

* Datos ilustrativos que quedaron
quietly count if ustrregexm(nota, "ILUSTRATIVO")
if r(N) > 0 {
    di as error "- Quedan `r(N)' datos marcados como ILUSTRATIVO."
    local ++np
}

if `np' > 0 {
    di as error _n "La base tiene problemas (`np'), NO se guardó la base de la página."
    exit 459
}


**#------------- 4. GUARDAR -------------

sort variable indicador periodo categoria subgrupo
guardar_csv_pagina "$PAGINA_EMPLEO"

di as result _n "Base de la página guardada en $PAGINA_EMPLEO: `c(N)' filas."
di as text "Microdatos: `per_stata'. Serie larga: `p1' a `pN'." _c
if `n_manual' > 0 {
    quietly use `ma', clear
    quietly levelsof periodo, local(per_man) clean
    di as text " Datos manuales: `per_man'."
}
else di ""
di as text "Subir a GitHub empleo/data/empleo.csv y herramientas/empleo/datos/serie_tasas.csv."
