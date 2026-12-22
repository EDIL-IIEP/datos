*******************************************************
*   PROGRAMAS PARA EL INFORME DE INFORMALIDAD (EDIL)   *
*******************************************************
// Lo llama "informe_informalidad.do". No hace falta abrirlo ni correrlo aparte.
// Requiere Stata 17 (usa frames).
//
// Hay cuatro programas:
//   etiquetar_orden    pone a una variable los nombres EXACTOS que usan la página y los gráficos
//   preparar_variables arma todas las variables de corte con esos nombres
//   calcular           calcula los indicadores de un corte y los guarda en el frame "resultados"
//   exportar_trimestre llama a calcular para todos los cortes del informe

**#------------- etiquetar_orden -------------
// Crea una copia de la variable y le pone los nombres en el orden de sus valores
// (de menor a mayor, igual que el orden de filas de un "tab").
// Muestra en pantalla la correspondencia para poder revisarla.
// Si la cantidad de valores no coincide con la cantidad de nombres, se detiene.

capture program drop etiquetar_orden
program define etiquetar_orden
    version 17
    syntax varname, GENerate(name) Nombres(string asis)

    quietly levelsof `varlist' if i_ocupado == 1 & !missing(i_informal), local(niveles)
    local k : word count `niveles'
    local j : word count `nombres'
    if `k' != `j' {
        di as error "`varlist' tiene `k' valores entre los ocupados y se esperaban `j' nombres."
        tab `varlist' if i_ocupado == 1, missing
        exit 459
    }

    capture label drop lb_`generate'
    clonevar `generate' = `varlist'
    local i 0
    di as text _n "Correspondencia `varlist' -> `generate' (revisar):"
    foreach v of local niveles {
        local ++i
        local nom : word `i' of `nombres'
        local orig : label (`varlist') `v'
        label define lb_`generate' `v' `"`nom'"', add
        di as text "   `v' (`orig')  ->  " as result `"`nom'"'
    }
    label values `generate' lb_`generate'
end


**#------------- preparar_variables -------------
capture program drop preparar_variables
program define preparar_variables
    version 17

    * Universo: ocupados de 15 años y más (igual que la sintaxis anterior)
    gen byte i_ocupado = (estado == 1 & edad > 14)

    * Informalidad 0/1
    capture assert inlist(einformal, 0, 1, .)
    if _rc {
        di as error "einformal tiene valores distintos de 0 y 1:"
        tab einformal, missing
        exit 459
    }
    gen byte i_informal = einformal
    gen byte i_uno = 1

    label define lb_formalidad 0 "Formal" 1 "Informal", replace
    gen byte i_formalidad = einformal
    label values i_formalidad lb_formalidad

    gen byte i_total = 1
    label define lb_total 1 "Total", replace
    label values i_total lb_total

    * Género (sexo: 0 mujer, 1 varón, como en la sintaxis anterior)
    label define lb_genero 0 "Mujeres" 1 "Hombres", replace
    gen byte i_genero = sexo
    label values i_genero lb_genero

    * Tramos de edad (para mujeres, 45-59 y 60 y más)
    gen byte i_edad = .
    replace i_edad = 1 if inrange(edad, 16, 24)
    replace i_edad = 2 if inrange(edad, 25, 44)
    replace i_edad = 3 if (inrange(edad, 45, 59) & sexo == 0) | (inrange(edad, 45, 64) & sexo == 1)
    replace i_edad = 4 if (inrange(edad, 60, 99) & sexo == 0) | (inrange(edad, 65, 99) & sexo == 1)
    label define lb_edad 1 "Entre 16 y 24 años" 2 "Entre 25 y 44 años" ///
                         3 "Entre 45 y 64 años" 4 "65 años y más", replace
    label values i_edad lb_edad

    * Región (códigos de la EPH)
    label define lb_region 1 "GBA" 40 "NOA" 41 "NEA" 42 "Cuyo" 43 "Pampeana" 44 "Patagonia", replace
    gen byte i_region = region
    label values i_region lb_region

    * Aglomerado (códigos de la EPH)
    label define lb_aglo 2 "Gran La Plata" 3 "Bahía Blanca - Cerri" 4 "Gran Rosario" ///
        5 "Gran Santa Fe" 6 "Gran Paraná" 7 "Posadas" 8 "Gran Resistencia" ///
        9 "Comodoro Rivadavia - Rada Tilly" 10 "Gran Mendoza" 12 "Corrientes" ///
        13 "Gran Córdoba" 14 "Concordia" 15 "Formosa" 17 "Neuquén - Plottier" ///
        18 "Santiago del Estero - La Banda" 19 "Jujuy - Palpalá" 20 "Río Gallegos" ///
        22 "Gran Catamarca" 23 "Gran Salta" 25 "La Rioja" 26 "Gran San Luis" ///
        27 "Gran San Juan" 29 "Gran Tucumán - Tafí Viejo" 30 "Santa Rosa - Toay" ///
        31 "Ushuaia - Río Grande" 32 "Ciudad Autónoma de Buenos Aires" ///
        33 "Partidos del GBA" 34 "Mar del Plata" 36 "Río Cuarto" ///
        38 "San Nicolás - Villa Constitución" 91 "Rawson - Trelew" ///
        93 "Viedma - Carmen de Patagones", replace
    gen int i_aglo = aglomerado
    label values i_aglo lb_aglo

    * Variables que vienen de "1.1 SINTAXIS CREACIÓN VARIABLES ESTÁTICAS".
    * Se etiquetan por orden de valores, igual que salían las filas del "tab".
    etiquetar_orden cat_ocup, gen(i_categ) nombres("Patrón" "Cuenta propia" ///
        "Asalariado" "Trabajador familiar sin remuneración")
    etiquetar_orden educr, gen(i_educ) nombres("Hasta secundario incompleto" ///
        "Secundario completo/Universitario incompleto" "Universitario completo")
    etiquetar_orden ramab, gen(i_rama) nombres("Industria" "Construcción" "Comercio" ///
        "Transporte y comunicaciones" "Servicios financ. y prof." "Servicios personales" ///
        "Serv. Doméstico" "Sector público" "Otros")
    etiquetar_orden tam, gen(i_tamano) nombres("Hasta 5 trabajadores" ///
        "Entre 6 y 40 trabajadores" "Más de 40 trabajadores")

    * Independientes (patrones + cuenta propia) y asalariados
    tempvar categ_txt
    decode i_categ, gen(`categ_txt')
    gen byte i_indep = 1 if inlist(`categ_txt', "Patrón", "Cuenta propia")
    label define lb_indep 1 "Independientes", replace
    label values i_indep lb_indep
    gen byte i_asal = (`categ_txt' == "Asalariado")

    * Quintiles del ingreso de la ocupación principal, ASALARIADOS
    * (misma semilla y mismo método que la sintaxis anterior)
    set seed 123
    gen double i_zp21_asal = p21 * 10000 + uniform() if p21 != . & i_asal == 1
    xtile i_quintil = i_zp21_asal if i_ocupado == 1 & i_asal == 1 [fw = pondera], nq(5)
    label define lb_quintil 1 "Quintil 1" 2 "Quintil 2" 3 "Quintil 3" 4 "Quintil 4" 5 "Quintil 5", replace
    label values i_quintil lb_quintil

    * Pobreza: hogar pobre (zpobre 0/1)
    capture assert inlist(zpobre, 0, 1, .)
    if _rc {
        di as error "zpobre tiene valores distintos de 0 y 1:"
        tab zpobre, missing
        exit 459
    }
    gen byte i_pobre = zpobre

    * Tramos según líneas de pobreza (ingreso total familiar / línea)
    gen double i_ratio_lp = zitf / lp
    gen byte i_tramo_pob = .
    replace i_tramo_pob = 1 if i_ratio_lp >= 0   & i_ratio_lp < 0.5
    replace i_tramo_pob = 2 if i_ratio_lp >= 0.5 & i_ratio_lp < 1
    replace i_tramo_pob = 3 if i_ratio_lp >= 1   & i_ratio_lp < 1.5
    replace i_tramo_pob = 4 if i_ratio_lp >= 1.5 & i_ratio_lp != .
    label define lb_tramo_pob 1 "Menos del 50% de la LP" 2 "Entre el 50% y 99% de la LP" ///
                              3 "Entre 1 y 1.5 líneas" 4 "Más de 1.5 líneas", replace
    label values i_tramo_pob lb_tramo_pob
end


**#------------- calcular -------------
// Para un corte (y opcionalmente un segundo corte, "subgrupo"), calcula:
//   incid  = % del grupo que cumple "objetivo" (por defecto: % de informales)
//   inf    = personas que cumplen "objetivo" (por defecto: informales)
//   ocup   = personas del grupo (ocupados)
//   compo  = % del total de "objetivo" que aporta el grupo (dentro de cada subgrupo)
// y guarda una fila por dato en el frame "resultados".
//
// medidas(): qué guardar y con qué nombre de indicador. Por defecto:
//   "incidencia informales ocupados composicion_informales"
// Para usar otro nombre: nombre=medida, por ejemplo "trabajadores_hogares_pobres=incid".

capture program drop calcular
program define calcular
    version 17
    syntax varname [if], Nombre(string) ///
        [ Subgrupo(varname) Objetivo(varname) Peso(varname) Medidas(string) ]

    if "`objetivo'" == "" local objetivo i_informal
    if "`peso'"     == "" local peso pondera
    if `"`medidas'"' == "" local medidas "incidencia informales ocupados composicion_informales"

    marksample touse
    markout `touse' `objetivo' `subgrupo'
    quietly count if `touse'
    if r(N) == 0 {
        di as error "calcular `nombre': no hay observaciones"
        exit 2000
    }

    preserve
    quietly {
        keep if `touse'
        gen double _uno = 1
        gen double _obj = `objetivo'
        collapse (sum) _ocup = _uno _inf = _obj [fw = `peso'], by(`varlist' `subgrupo')

        gen double _incid = 100 * _inf / _ocup
        if "`subgrupo'" != "" bysort `subgrupo': egen double _tot = total(_inf)
        else egen double _tot = total(_inf)
        gen double _compo = 100 * _inf / _tot

        decode `varlist', gen(_cat)
        if "`subgrupo'" != "" decode `subgrupo', gen(_sub)
        else gen str1 _sub = ""
    }

    capture assert _cat != ""
    if _rc {
        di as error "calcular `nombre': hay valores de `varlist' sin nombre (etiqueta)."
        list `varlist' _cat if _cat == ""
        exit 459
    }
    if "`subgrupo'" != "" {
        capture assert _sub != ""
        if _rc {
            di as error "calcular `nombre': hay valores de `subgrupo' sin nombre (etiqueta)."
            list `subgrupo' _sub if _sub == ""
            exit 459
        }
    }

    local n = _N
    foreach m of local medidas {
        gettoken salida resto : m, parse("=")
        local medida = subinstr(`"`resto'"', "=", "", 1)
        if "`medida'" == "" {
            if "`salida'" == "incidencia"             local medida incid
            if "`salida'" == "informales"             local medida inf
            if "`salida'" == "ocupados"               local medida ocup
            if "`salida'" == "composicion_informales" local medida compo
        }
        if !inlist("`medida'", "incid", "inf", "ocup", "compo") {
            di as error "calcular `nombre': no entiendo la medida '`m''"
            exit 198
        }
        local unidad = cond(inlist("`medida'", "incid", "compo"), "%", "personas")

        forvalues i = 1/`n' {
            frame post resultados ("`salida'") ("`nombre'") (_cat[`i']) (_sub[`i']) ///
                ("$PERIODO") (_`medida'[`i']) ("`unidad'") ("")
        }
    }
    restore
end


**#------------- exportar_trimestre -------------
// Todos los cortes del informe. Para sumar uno nuevo, agregar una línea acá
// (y sus nombres de categorías en informalidad/config.js de la página).

capture program drop exportar_trimestre
program define exportar_trimestre
    version 17
    local univ "if i_ocupado == 1"

    * Cortes simples: incidencia, informales, ocupados y composición
    calcular i_genero      `univ', nombre(genero)
    calcular i_edad        `univ', nombre(edad)
    calcular i_educ        `univ', nombre(educacion)
    calcular i_region      `univ', nombre(region)
    calcular i_aglo        `univ', nombre(aglomerado)
    calcular i_rama        `univ', nombre(sector_economico)
    calcular i_tamano      `univ', nombre(tamano_empresa)
    calcular i_categ       `univ', nombre(categ_ocupacional)
    calcular i_quintil     `univ' & i_asal == 1, nombre(quintil_ingreso)

    * Total e independientes dentro de categoría ocupacional
    calcular i_total       `univ', nombre(categ_ocupacional) medidas(incidencia informales ocupados)
    calcular i_indep       `univ', nombre(categ_ocupacional) medidas(incidencia informales ocupados)

    * Cruces (mapa de calor): categoria = fila, subgrupo = columna
    local m "incidencia informales ocupados"
    calcular i_edad        `univ', nombre(edad_genero)      subgrupo(i_genero)     medidas(`m')
    calcular i_educ        `univ', nombre(educacion_genero) subgrupo(i_genero)     medidas(`m')
    calcular i_educ        `univ', nombre(educacion_tamano) subgrupo(i_tamano)     medidas(`m')
    calcular i_educ        `univ', nombre(educacion_region) subgrupo(i_region) medidas(`m')

    * Pobreza (ponderador de ingresos)
    calcular i_formalidad  `univ', nombre(formalidad) objetivo(i_pobre) peso(pondih) ///
        medidas(trabajadores_hogares_pobres=incid)
    calcular i_total       `univ' & !missing(i_informal), nombre(formalidad) objetivo(i_pobre) peso(pondih) ///
        medidas(trabajadores_hogares_pobres=incid)
    calcular i_tramo_pob   `univ', nombre(tramo_linea_pobreza) subgrupo(i_formalidad) ///
        objetivo(i_uno) peso(pondih) medidas(intensidad_pobreza=compo)
end
