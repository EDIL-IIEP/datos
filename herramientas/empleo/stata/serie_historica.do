*******************************************************
*   SERIE LARGA DE LAS TASAS PRINCIPALES (desde 3T 2003)
*******************************************************
// Lo llama correr_trimestre.do cuando HACER_SERIE_LARGA = 1.
// Solo hace falta correrlo una vez (o si cambia una definición): después,
// cada trimestre nuevo se suma solo desde R (herramientas/empleo/R/01_armar_base.R).
//
// Usa las variables originales de la EPH (no las sintaxis 1.1), así que funciona
// igual para todos los años. Los trimestres sin base (por ejemplo 3T 2007) quedan
// como cortes en la serie y se listan al final.
//
// Guarda: herramientas/empleo/datos/serie_tasas.csv (dentro del repo)

capture frame drop res_serie
crear_frame res_serie

local faltan ""
periodo_eph $TRIM_ACTUAL
local k_fin = $ANIO * 10 + $TRIM

forvalues anio = 2003/$ANIO {
    forvalues tr = 1/4 {
        local k = `anio' * 10 + `tr'
        if `k' < 20033 | `k' > `k_fin' continue
        local t = `tr' * 100 + mod(`anio', 100)

        capture noisily abrir_base `t'
        if _rc {
            local faltan "`faltan' `tr'T`anio'"
            continue
        }
        di as text "Serie: $PERIODO"
        tasas_principales, frame(res_serie) sinpersonas
    }
}

frame res_serie {
    * Tasas sin valor (denominador en cero): se informan y quedan afuera
    quietly count if missing(valor)
    if r(N) > 0 {
        di as error _n "OJO: `r(N)' tasas quedaron sin valor y no entran en la serie. Por trimestre e indicador:"
        tab periodo indicador if missing(valor)
        drop if missing(valor)
    }
    duplicates report indicador variable categoria subgrupo periodo
    assert r(unique_value) == r(N)
    replace valor = round(valor, 0.000001)
    format valor %20.10g
    sort indicador variable categoria periodo
    export delimited using "$SERIE_TASAS", delimiter(";") datafmt replace
    di as result _n "Serie larga: `c(N)' filas en $SERIE_TASAS"
}
if "`faltan'" != "" di as error "Trimestres sin base (quedan como cortes):`faltan'"
