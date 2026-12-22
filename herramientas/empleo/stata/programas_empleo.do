*******************************************************
*   PROGRAMAS DEL TABLERO "PANORAMA DEL EMPLEO" (EDIL) *
*******************************************************
// Lo llama correr_trimestre.do después de la sintaxis 1.1 y del conversor.
// Requiere Stata 17 (usa frames).
//
//   preparar_empleo  arma las variables de corte (prefijo e_) con los nombres EXACTOS
//                    que usan la página (empleo/config.js) y R (herramientas/empleo/R/00_config.R)
//   emp_calc         tasa de empleo, ocupados y composición de un corte
//   emp_horas        horas promedio y mediana (solo horas positivas)
//   exportar_empleo  llama a los anteriores para todos los cortes del tablero
//
// Universo de los cortes: población y ocupados de 15 años y más.
// Las tasas principales (con las poblaciones del INDEC) salen de tasas_principales,
// en programas_comunes.do.

**#------------- preparar_empleo -------------
capture program drop preparar_empleo
program define preparar_empleo
    version 17

    gen byte e_pob   = (edad >= 15 & edad < .)
    gen byte e_ocup  = (estado == 1) if e_pob == 1
    gen byte e_uno   = 1

    * Sexo (sexo: 0 mujer, 1 varón, como en la sintaxis 1.1)
    label define lb_e_genero 0 "Mujeres" 1 "Hombres", replace
    gen byte e_genero = sexo
    label values e_genero lb_e_genero

    * Tramos de edad
    gen byte e_edad = .
    replace e_edad = 1 if inrange(edad, 15, 24)
    replace e_edad = 2 if inrange(edad, 25, 44)
    replace e_edad = 3 if inrange(edad, 45, 64)
    replace e_edad = 4 if edad >= 65 & edad < .
    label define lb_e_edad 1 "15 a 24 años" 2 "25 a 44 años" 3 "45 a 64 años" 4 "65 años y más", replace
    label values e_edad lb_e_edad

    * Nivel educativo (educr de la sintaxis 1.1, mismos nombres que informalidad)
    gen byte e_educ = educr
    label define lb_e_educ 1 "Hasta secundario incompleto" ///
        2 "Secundario completo/Universitario incompleto" 3 "Universitario completo", replace
    label values e_educ lb_e_educ

    * Región y aglomerado (códigos de la EPH)
    label define lb_e_region 1 "GBA" 40 "NOA" 41 "NEA" 42 "Cuyo" 43 "Pampeana" 44 "Patagonia", replace
    gen byte e_region = region
    label values e_region lb_e_region

    label define lb_e_aglo 2 "Gran La Plata" 3 "Bahía Blanca - Cerri" 4 "Gran Rosario" ///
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
    gen int e_aglo = aglomerado
    label values e_aglo lb_e_aglo

    * Categoría ocupacional (cat_ocup de la sintaxis 1.1)
    label define lb_e_categ 1 "Patrón" 2 "Cuenta propia" 3 "Asalariado" ///
        4 "Trabajador familiar sin remuneración", replace
    gen byte e_categ = cat_ocup if e_ocup == 1
    label values e_categ lb_e_categ

    * Rama: las mismas 9 de informalidad (ramab)
    label define lb_e_rama 1 "Industria" 2 "Construcción" 3 "Comercio" ///
        4 "Transporte y comunicaciones" 5 "Servicios financ. y prof." 6 "Servicios personales" ///
        7 "Serv. Doméstico" 8 "Sector público" 9 "Otros", replace
    gen byte e_rama = ramab if e_ocup == 1
    label values e_rama lb_e_rama

    * Tamaño del establecimiento (tam)
    label define lb_e_tamano 1 "Hasta 5 trabajadores" 2 "Entre 6 y 40 trabajadores" ///
        3 "Más de 40 trabajadores", replace
    gen byte e_tamano = tam if e_ocup == 1
    label values e_tamano lb_e_tamano

    * Ocupación CIUO-08 a 2 dígitos (del conversor). Sin código -> "Sin información"
    gen int e_ciuo2 = isco082dn if e_ocup == 1
    replace e_ciuo2 = 99 if e_ocup == 1 & missing(e_ciuo2)
    label define lb_e_ciuo2 ///
        1 "Oficiales de las fuerzas armadas" 2 "Suboficiales de las fuerzas armadas" ///
        3 "Otros miembros de las fuerzas armadas" ///
        11 "Directores ejecutivos, administración pública y legisladores" ///
        12 "Directores administradores y comerciales" ///
        13 "Directores y gerentes de producción y operaciones" ///
        14 "Gerentes de hoteles, restaurantes, comercios y otros servicios" ///
        21 "Profesionales de las ciencias y de la ingeniería" ///
        22 "Profesionales de la salud" 23 "Profesionales de la enseñanza" ///
        24 "Especialistas en organización de la administración pública y de empresas" ///
        25 "Profesionales de tecnología de la información y las comunicaciones" ///
        26 "Profesionales en derecho, ciencias sociales y culturales" ///
        31 "Profesionales de las ciencias y la ingeniería de nivel medio" ///
        32 "Profesionales de nivel medio de la salud" ///
        33 "Profesionales de nivel medio en operaciones financieras y administrativas" ///
        34 "Profesionales de nivel medio de servicios jurídicos, sociales y culturales" ///
        35 "Técnicos de la tecnología de la información y las comunicaciones" ///
        41 "Oficinistas" 42 "Empleados en trato directo con el público" ///
        43 "Empleados contables y encargados del registro de materiales" ///
        44 "Otro personal de apoyo administrativo" ///
        51 "Trabajadores de los servicios personales" 52 "Vendedores" ///
        53 "Trabajadores de los cuidados personales" 54 "Personal de los servicios de protección" ///
        61 "Agricultores y trabajadores agropecuarios calificados" ///
        62 "Trabajadores forestales calificados, pescadores y cazadores" ///
        63 "Trabajadores agropecuarios, pescadores y recolectores de subsistencia" ///
        71 "Oficiales y operarios de la construcción, excepto electricistas" ///
        72 "Oficiales y operarios de la metalurgia y la construcción mecánica" ///
        73 "Artesanos y operarios de las artes gráficas" ///
        74 "Trabajadores especializados en electricidad y electrotecnología" ///
        75 "Operarios de alimentos, confección, ebanistería y otros oficios" ///
        81 "Operadores de instalaciones fijas y máquinas" 82 "Ensambladores" ///
        83 "Conductores de vehículos y operadores de equipos pesados móviles" ///
        91 "Limpiadores y asistentes" 92 "Peones agropecuarios, pesqueros y forestales" ///
        93 "Peones de la minería, la construcción, la industria y el transporte" ///
        94 "Ayudantes de preparación de alimentos" ///
        95 "Vendedores ambulantes de servicios y afines" ///
        96 "Recolectores de desechos y otras ocupaciones elementales" ///
        99 "Sin información", replace
    label values e_ciuo2 lb_e_ciuo2

    * Gran grupo CIUO-08 (1 dígito)
    gen byte e_ciuo1 = floor(e_ciuo2 / 10) if e_ciuo2 < 99
    replace e_ciuo1 = 0 if inrange(e_ciuo2, 1, 3)
    replace e_ciuo1 = 99 if e_ciuo2 == 99
    label define lb_e_ciuo1 0 "Ocupaciones militares" 1 "Directores y gerentes" ///
        2 "Profesionales científicos e intelectuales" 3 "Técnicos y profesionales de nivel medio" ///
        4 "Personal de apoyo administrativo" 5 "Trabajadores de los servicios y vendedores" ///
        6 "Agricultores y trabajadores agropecuarios calificados" ///
        7 "Oficiales, operarios y artesanos" 8 "Operadores de instalaciones y máquinas" ///
        9 "Ocupaciones elementales" 99 "Sin información", replace
    label values e_ciuo1 lb_e_ciuo1

    * Categoría ocupacional cruzada con informalidad (einformal: definición INDEC, desde 4T 2023).
    * Los trabajadores familiares sin remuneración van con los independientes informales.
    gen byte e_catinf = .
    capture confirm variable einformal
    if !_rc {
        replace e_catinf = 1 if e_ocup == 1 & cat_ocup == 3 & einformal == 0
        replace e_catinf = 2 if e_ocup == 1 & cat_ocup == 3 & einformal == 1
        replace e_catinf = 3 if e_ocup == 1 & inlist(cat_ocup, 1, 2) & einformal == 0
        replace e_catinf = 4 if e_ocup == 1 & (inlist(cat_ocup, 1, 2) & einformal == 1 | cat_ocup == 4)
        replace e_catinf = 9 if e_ocup == 1 & missing(e_catinf)
    }
    else di as error "$PERIODO: la base no tiene einformal (existe desde 4T 2023); no se arma la variación por formalidad"
    label define lb_e_catinf 1 "Asalariados formales" 2 "Asalariados informales" ///
        3 "Independientes formales" 4 "Independientes informales" 9 "Sin información", replace
    label values e_catinf lb_e_catinf

    * Horas trabajadas en la semana de referencia: solo horas positivas
    *   horas (ocupación principal) y horas_sec (secundaria) vienen de la sintaxis 1.1
    gen double e_h_principal  = horas     if e_ocup == 1 & horas > 0 & horas < .
    gen double e_h_secundaria = horas_sec if e_ocup == 1 & horas_sec > 0 & horas_sec < .
    gen double e_h_total = horas + cond(missing(horas_sec), 0, horas_sec) if e_ocup == 1 & horas < .
    replace e_h_total = . if e_h_total <= 0

    * Tramos de horas semanales en el total de las ocupaciones (solo horas positivas)
    gen byte e_htramo = .
    replace e_htramo = 1 if e_h_total < 15
    replace e_htramo = 2 if e_h_total >= 15 & e_h_total < 35
    replace e_htramo = 3 if e_h_total >= 35 & e_h_total <= 45
    replace e_htramo = 4 if e_h_total > 45 & e_h_total < .
    label define lb_e_htramo 1 "Menos de 15 horas" 2 "15 a 34 horas" 3 "35 a 45 horas" 4 "Más de 45 horas", replace
    label values e_htramo lb_e_htramo

    * Pluriempleo: más de una ocupación (pp03c == 2) entre los ocupados
    gen byte e_pluri = .
    replace e_pluri = 0 if e_ocup == 1 & pp03c == 1
    replace e_pluri = 1 if e_ocup == 1 & pp03c == 2

    gen byte e_total = 1
    label define lb_e_total 1 "Total", replace
    label values e_total lb_e_total
end


**#------------- emp_calc -------------
// Para un corte calcula, con el ponderador PONDERA:
//   tasa  = % del grupo que cumple "objetivo" (por defecto: % de ocupados = tasa de empleo)
//   obj   = personas que cumplen "objetivo" (ocupados)
//   comp  = % del total de "objetivo" que aporta el grupo (composición)
// medidas(): "salida=medida", por ejemplo "tasa_empleo=tasa ocupados=obj composicion_ocupados=comp"

capture program drop emp_calc
program define emp_calc
    version 17
    syntax varname [if], Nombre(string) Frame(name) Medidas(string) ///
        [ Objetivo(varname) Subgrupo(varname) ]

    if "`objetivo'" == "" local objetivo e_ocup

    marksample touse
    markout `touse' `objetivo' `subgrupo'
    quietly count if `touse'
    if r(N) == 0 {
        di as error "emp_calc `nombre': no hay observaciones"
        exit 2000
    }

    preserve
    quietly {
        keep if `touse'
        gen double _uno = 1
        gen double _obj = `objetivo'
        collapse (sum) _pob = _uno _obj [fw = pondera], by(`varlist' `subgrupo')
        gen double _tasa = 100 * _obj / _pob
        if "`subgrupo'" != "" bysort `subgrupo': egen double _tot = total(_obj)
        else egen double _tot = total(_obj)
        gen double _comp = 100 * _obj / _tot
        decode `varlist', gen(_cat)
        if "`subgrupo'" != "" decode `subgrupo', gen(_sub)
        else gen str1 _sub = ""
    }
    * (sin subgrupo, _sub queda vacío a propósito: solo se controla si hay subgrupo)
    capture assert _cat != "" & ("`subgrupo'" == "" | _sub != "")
    if _rc {
        di as error "emp_calc `nombre': hay valores sin nombre (etiqueta)."
        list `varlist' `subgrupo' _cat _sub if _cat == "" | ("`subgrupo'" != "" & _sub == "")
        exit 459
    }

    local n = _N
    foreach m of local medidas {
        gettoken salida medida : m, parse("=")
        local medida = subinstr("`medida'", "=", "", 1)
        if !inlist("`medida'", "tasa", "obj", "comp") {
            di as error "emp_calc `nombre': no entiendo la medida '`m''"
            exit 198
        }
        local unidad = cond("`medida'" == "obj", "personas", "%")
        forvalues i = 1/`n' {
            frame post `frame' ("`salida'") ("`nombre'") (_cat[`i']) (_sub[`i']) ///
                ("$PERIODO") (_`medida'[`i']) ("`unidad'") ("")
        }
    }
    restore
end


**#------------- emp_horas -------------
// Horas promedio y mediana de cada ocupación, total y por sexo (subgrupo).
capture program drop emp_horas
program define emp_horas
    version 17
    syntax, Frame(name)

    local lab_principal  "Ocupación principal"
    local lab_secundaria "Ocupación secundaria"
    local lab_total      "Total de las ocupaciones"

    foreach h in principal secundaria total {
        foreach s in 9 0 1 {
            local sub = cond(`s' == 9, "", cond(`s' == 1, "Hombres", "Mujeres"))
            local cs  = cond(`s' == 9, "1", "e_genero == `s'")
            quietly count if e_h_`h' < . & `cs'
            if r(N) == 0 continue
            preserve
            quietly {
                keep if e_h_`h' < . & `cs'
                collapse (mean) _m = e_h_`h' (median) _md = e_h_`h' [fw = pondera]
            }
            frame post `frame' ("horas_promedio") ("horas") ("`lab_`h''") ("`sub'") ///
                ("$PERIODO") (_m[1]) ("horas") ("")
            frame post `frame' ("horas_mediana")  ("horas") ("`lab_`h''") ("`sub'") ///
                ("$PERIODO") (_md[1]) ("horas") ("")
            restore
        }
    }
end


**#------------- exportar_empleo -------------
// Todos los cortes del tablero. Para sumar uno nuevo, agregar una línea acá
// (y sus nombres en empleo/config.js y en herramientas/empleo/R/00_config.R).

capture program drop exportar_empleo
program define exportar_empleo
    version 17
    syntax, Frame(name)

    local pob "if e_pob == 1"
    local ocu "if e_ocup == 1"
    local mp  "tasa_empleo=tasa ocupados=obj"
    local mo  "ocupados=obj composicion_ocupados=comp"

    * Tasa de empleo por grupo (sobre la población de 15 y más del grupo) y ocupados
    foreach v in genero edad educacion region aglomerado {
        local var = cond("`v'" == "educacion", "e_educ", cond("`v'" == "aglomerado", "e_aglo", "e_`v'"))
        emp_calc `var' `pob', nombre(`v') frame(`frame') medidas(`mp')
    }

    * Cruce edad por sexo (mapa de calor): categoria = edad, subgrupo = sexo
    emp_calc e_edad `pob', nombre(edad_genero) frame(`frame') subgrupo(e_genero) medidas(`mp')

    * Composición de los ocupados según características de las personas
    emp_calc e_genero `ocu', nombre(genero)    frame(`frame') objetivo(e_uno) medidas(composicion_ocupados=comp)
    emp_calc e_edad   `ocu', nombre(edad)      frame(`frame') objetivo(e_uno) medidas(composicion_ocupados=comp)
    emp_calc e_educ   `ocu', nombre(educacion) frame(`frame') objetivo(e_uno) medidas(composicion_ocupados=comp)
    emp_calc e_region `ocu', nombre(region)    frame(`frame') objetivo(e_uno) medidas(composicion_ocupados=comp)

    * Composición del empleo
    emp_calc e_categ  `ocu', nombre(categ_ocupacional) frame(`frame') objetivo(e_uno) medidas(`mo')
    emp_calc e_rama   `ocu', nombre(sector_economico)  frame(`frame') objetivo(e_uno) medidas(`mo')
    emp_calc e_tamano `ocu', nombre(tamano_empresa)    frame(`frame') objetivo(e_uno) medidas(`mo')
    emp_calc e_ciuo1  `ocu', nombre(ocupacion_ciuo1)   frame(`frame') objetivo(e_uno) medidas(`mo')
    emp_calc e_ciuo2  `ocu', nombre(ocupacion_ciuo2)   frame(`frame') objetivo(e_uno) medidas(`mo')

    * Variación del empleo: ocupados por categoría ocupacional y formalidad
    quietly count if e_catinf < .
    if r(N) > 0 emp_calc e_catinf `ocu', nombre(categoria_formalidad) frame(`frame') objetivo(e_uno) medidas(ocupados=obj)

    * Pluriempleo (% de ocupados con más de una ocupación), total y por sexo
    emp_calc e_total  `ocu', nombre(pluriempleo) frame(`frame') objetivo(e_pluri) medidas(pluriempleo=tasa)
    emp_calc e_genero `ocu', nombre(pluriempleo) frame(`frame') objetivo(e_pluri) medidas(pluriempleo=tasa)

    * Horas trabajadas: promedio y mediana, y tramos de horas (total y por sexo)
    emp_horas, frame(`frame')
    emp_calc e_htramo `ocu', nombre(horas_tramo) frame(`frame') objetivo(e_uno) medidas(`mo')
    emp_calc e_htramo `ocu', nombre(horas_tramo) frame(`frame') objetivo(e_uno) subgrupo(e_genero) medidas(`mo')
end
