*******************************************************
*     PROGRAMAS COMUNES (empleo, informalidad, serie)  *
*******************************************************
// Lo llama correr_trimestre.do. No hace falta abrirlo ni correrlo aparte.
//
//   periodo_eph       126 -> global PERIODO "2026T1", ANIO 2026, TRIM 1
//   abrir_base        abre la base del trimestre (cambia el nombre desde 2016)
//   elegir_sintaxis   deja en SINT_VARIABLES la sintaxis 1.1 que corresponde
//   crear_frame       frame vacío con las columnas de la base de la página
//   tasas_principales actividad, empleo, desocupación y subocupación (definiciones INDEC)
//   exportar_csv      junta los .dta de los dos trimestres y guarda el CSV

**#------------- periodo_eph -------------
capture program drop periodo_eph
program define periodo_eph
    version 17
    args t
    local tt = floor(`t' / 100)
    local aa = mod(`t', 100)
    global ANIO    = 2000 + `aa'
    global TRIM    = `tt'
    global PERIODO = "20" + string(`aa', "%02.0f") + "T" + string(`tt')
end


**#------------- abrir_base -------------
capture program drop abrir_base
program define abrir_base
    version 17
    args t
    periodo_eph `t'
    if $ANIO <= 2015 local archivo "$BASE/${BASE_HASTA_2015}`t'.dta"
    else             local archivo "$BASE/${BASE_DESDE_2016}`t'.dta"
    capture confirm file "`archivo'"
    if _rc {
        di as error "No encuentro la base `archivo'"
        exit 601
    }
    use "`archivo'", clear
    rename *, lower
end


**#------------- elegir_sintaxis -------------
capture program drop elegir_sintaxis
program define elegir_sintaxis
    version 17
    args t
    periodo_eph `t'
    local k = $ANIO * 10 + $TRIM
    if      `k' <= 20114 local s "$SINT_2003_2011"
    else if `k' <= 20154 local s "$SINT_2012_2015"
    else if `k' <= 20184 local s "$SINT_2016_2018"
    else if `k' <= 20204 local s "$SINT_2019_2020"
    else if `k' <= 20233 local s "$SINT_2021_T323"
    else                 local s "$SINT_T423_HOY"
    global SINT_VARIABLES = "$SINTAXIS/`s'"
    di as text "Sintaxis de variables para $PERIODO: " as result "`s'"
end


**#------------- crear_frame -------------
capture program drop crear_frame
program define crear_frame
    version 17
    args nombre
    frame create `nombre' str40 indicador str40 variable str120 categoria ///
        str100 subgrupo str6 periodo double valor str10 unidad str100 nota
end


**#------------- tasas_principales -------------
// Se corre sobre la base ORIGINAL, antes de la sintaxis 1.1.
// Variables EPH: estado (1 ocupado, 2 desocupado), ch04 (sexo), ch06 (edad),
// intensi (1 = subocupado, demandante o no), pondera.
// Definiciones del INDEC:
//   actividad    = activos / población           empleo       = ocupados / población
//   desocupación = desocupados / activos          subocupación = subocupados / activos
// Poblaciones: total (como publica el INDEC), 15 y más, 15 a 24 y 25 a 64 años.
// sinpersonas: solo tasas (lo usa la serie larga).

capture program drop tasas_principales
program define tasas_principales
    version 17
    syntax, Frame(name) [SINPERsonas]

    preserve
    * Algunas bases viejas traen variables como texto: se pasan a número
    foreach v in estado ch04 ch06 pondera intensi {
        capture confirm string variable `v'
        if !_rc quietly destring `v', replace force
    }
    capture confirm numeric variable pondera
    if _rc {
        di as error "$PERIODO: la base no tiene la variable pondera; no se calculan las tasas"
        restore
        exit
    }
    quietly summarize pondera, meanonly
    if r(N) == 0 | r(sum) == 0 {
        di as error "$PERIODO: la base no tiene un ponderador (pondera) válido; no se calculan las tasas"
        restore
        exit
    }
    quietly {
        * Variables ya multiplicadas por el ponderador: la suma da personas
        gen double _pob = pondera
        gen double _ocu = (estado == 1) * pondera
        gen double _des = (estado == 2) * pondera
        gen double _act = inlist(estado, 1, 2) * pondera
        capture confirm variable intensi
        local hay_sub = (_rc == 0)
        if `hay_sub' gen double _sub = (estado == 1 & intensi == 1) * pondera
        else         gen double _sub = .
        gen byte _sexo = cond(ch04 == 1, 1, cond(ch04 == 2, 2, .))
        gen _edad = ch06
    }
    if !`hay_sub' di as error "$PERIODO: la base no tiene intensi; no se calcula la subocupación"

    local pobs "total 15ymas 15a24 25a64"
    local c_total  "1"
    local c_15ymas "_edad >= 15 & _edad < ."
    local c_15a24  "inrange(_edad, 15, 24)"
    local c_25a64  "inrange(_edad, 25, 64)"

    foreach p of local pobs {
        foreach s in 0 1 2 {
            local cat = cond(`s' == 0, "Total", cond(`s' == 1, "Hombres", "Mujeres"))
            local cs = cond(`s' == 0, "1", "_sexo == `s'")
            quietly {
                foreach x in pob act ocu des sub {
                    summarize _`x' if `c_`p'' & `cs', meanonly
                    local `x' = r(sum)
                }
                if !`hay_sub' local sub = .
            }
            if `pob' == 0 | `act' == 0 {
                di as error "$PERIODO: sin casos para `p' / `cat' (población `pob', activos `act'); no se calculan sus tasas"
                continue
            }
            frame post `frame' ("actividad")    ("`p'") ("`cat'") ("") ("$PERIODO") (100 * `act' / `pob') ("%") ("")
            frame post `frame' ("empleo")       ("`p'") ("`cat'") ("") ("$PERIODO") (100 * `ocu' / `pob') ("%") ("")
            frame post `frame' ("desocupacion") ("`p'") ("`cat'") ("") ("$PERIODO") (100 * `des' / `act') ("%") ("")
            if `hay_sub' frame post `frame' ("subocupacion") ("`p'") ("`cat'") ("") ("$PERIODO") (100 * `sub' / `act') ("%") ("")
            if "`sinpersonas'" == "" {
                frame post `frame' ("poblacion")   ("`p'") ("`cat'") ("") ("$PERIODO") (`pob') ("personas") ("")
                frame post `frame' ("activos")     ("`p'") ("`cat'") ("") ("$PERIODO") (`act') ("personas") ("")
                frame post `frame' ("ocupados")    ("`p'") ("`cat'") ("") ("$PERIODO") (`ocu') ("personas") ("")
                frame post `frame' ("desocupados") ("`p'") ("`cat'") ("") ("$PERIODO") (`des') ("personas") ("")
                if `hay_sub' frame post `frame' ("subocupados") ("`p'") ("`cat'") ("") ("$PERIODO") (`sub') ("personas") ("")
            }
        }
    }
    restore
end


**#------------- exportar_csv -------------
capture program drop exportar_csv
program define exportar_csv
    version 17
    syntax, Carpeta(string) Prefijo(string) Archivo(string)

    use "`carpeta'/`prefijo'$TRIM_INTERANUAL.dta", clear
    append using "`carpeta'/`prefijo'$TRIM_ACTUAL.dta"

    * Controles rápidos
    assert !missing(valor)
    assert valor >= 0
    assert inlist(unidad, "%", "personas", "horas")
    duplicates report indicador variable categoria subgrupo periodo
    assert r(unique_value) == r(N)

    replace valor = round(valor, 0.000001)
    format valor %20.10g
    sort variable indicador periodo categoria subgrupo
    export delimited using "`carpeta'/`archivo'", delimiter(";") datafmt replace

    di as result _n "Listo: `c(N)' filas en `carpeta'/`archivo'"
    tab variable periodo

    erase "`carpeta'/`prefijo'$TRIM_INTERANUAL.dta"
    erase "`carpeta'/`prefijo'$TRIM_ACTUAL.dta"
end
