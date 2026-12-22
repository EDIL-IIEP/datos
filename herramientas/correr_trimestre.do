*******************************************************
*        EDIL DATOS: PROCESAMIENTO DE UN TRIMESTRE     *
*          (Panorama del empleo + Informalidad)        *
*******************************************************

// Requiere Stata 17.
//
// Abre cada base de la EPH UNA sola vez y de ahí salen las dos exportaciones:
//   - empleo_microdatos.csv       -> carpeta del trimestre en EMPLEO TOTAL
//   - informalidad_microdatos.csv -> carpeta del informe en EMPLEO INFORMAL
// Empleo: Stata también arma la base de la página (empleo/data/empleo.csv).
// Informalidad: como siempre, después se corre herramientas/informalidad/R/correr_todo.R
// (base de la página, gráficos y cuadro del informe).
//
/// INSTRUCCIONES
/*
0. La primera vez: agregar su usuario en la sección 1 (dónde está su Dropbox y
   dónde clonó el repositorio con GitHub Desktop). El repo NO va dentro de Dropbox.
1. Cada trimestre: cambiar TRIM_ACTUAL y las dos carpetas de salida (sección 2).
2. Elegir qué se procesa con los 0 y 1 de la sección 2.
   Si solo salió el informe del INDEC (todavía sin microdatos): cargar las tasas en
   herramientas/empleo/datos/datos_manuales.csv y correr con todo en 0 salvo
   ARMAR_PAGINA_EMPLEO = 1.
3. Correr todo. Al final aparece cuántas filas se exportaron y dónde.
4. Revisar en la ventana de resultados la "Correspondencia" de cada variable
   de informalidad (cat_ocup, educr, ramab, tam).
*/

version 17
clear all
set more off

**#------------- 1. USUARIOS (agregar un bloque por persona) -------------

local usuario = c(username)

if "`usuario'" == "msolc" {
    global DROPBOX = "C:/Users/msolc/Dropbox"
    global REPO    = "C:/Users/msolc/Documents/GitHub/edil-datos"
}
if "`usuario'" == "alvar" {
    global DROPBOX = "C:/Users/alvar/Dropbox"
    global REPO    = "C:/Users/alvar/Documents/GitHub/edil-datos"
}
if "`usuario'" == "Maria.Catania" {
    global DROPBOX = "C:/Users/maria.catania/Dropbox"
    global REPO    = "C:/Users/maria.catania/Documents/GitHub/edil-datos"
}
if "`usuario'" == "anahi" {
    global DROPBOX = "D:/Dropbox"
    global REPO    = "D:/GitHub/edil-datos"   // revisar dónde lo clonó
}

if "$DROPBOX" == "" | "$REPO" == "" {
    di as error "No reconozco el usuario `usuario'. Agregá tu bloque en la sección 1."
    exit 601
}

**#------------- 2. QUÉ SE PROCESA (cambiar cada trimestre) -------------

* Último trimestre con microdatos. Formato TAA: 326 = 3T 2026.
* El trimestre interanual se calcula solo.
global TRIM_ACTUAL = 326

* 1 = procesar, 0 = no
global HACER_EMPLEO       = 1
global HACER_INFORMALIDAD = 0
global HACER_SERIE_LARGA  = 0   // 1 solo la primera vez o si cambia una definición (tarda: abre todas las bases desde 3T 2003)
global ARMAR_PAGINA_EMPLEO = 1  // junta microdatos + serie larga + datos manuales y guarda empleo/data/empleo.csv

* Carpetas de salida (dentro de Dropbox\EDIL\Informes)
global CARPETA_EMPLEO       = "$DROPBOX/EDIL/Informes/EMPLEO TOTAL/2026T3"
global CARPETA_INFORMALIDAD = "$DROPBOX/EDIL/Informes/EMPLEO INFORMAL/INFORME 10. DIC 2026"


**#------------- 3. RUTAS Y PROGRAMAS (no hace falta tocar) -------------

do "$REPO/herramientas/comun/stata/00_rutas.do"
do "$REPO/herramientas/comun/stata/programas_comunes.do"
do "$REPO/herramientas/empleo/stata/programas_empleo.do"

global TRIM_INTERANUAL = $TRIM_ACTUAL - 1

capture mkdir "$CARPETA_EMPLEO"
capture mkdir "$CARPETA_INFORMALIDAD"
if $HACER_EMPLEO + $ARMAR_PAGINA_EMPLEO > 0 cd "$CARPETA_EMPLEO"
else cd "$CARPETA_INFORMALIDAD"
capture log close
log using "log_trimestre_t$TRIM_ACTUAL.log", replace text


**#------------- 4. PROCESAMIENTO DE CADA TRIMESTRE -------------

if $HACER_EMPLEO + $HACER_INFORMALIDAD > 0 {
foreach t in $TRIM_INTERANUAL $TRIM_ACTUAL {

    * "trim" lo pueden usar las sintaxis de variables y de pobreza
    global trim = `t'
    periodo_eph `t'
    di as result _n "===== Procesando $PERIODO (t`t') ====="

    abrir_base `t'

    * Tasas principales: se calculan sobre las variables originales de la EPH,
    * antes de las sintaxis (que recodifican "estado")
    if $HACER_EMPLEO == 1 {
        capture frame drop res_empleo
        crear_frame res_empleo
        tasas_principales, frame(res_empleo)
    }

    elegir_sintaxis `t'
    do "$SINT_VARIABLES"
    if $HACER_INFORMALIDAD == 1 do "$SINT_POBREZA"
    if $HACER_EMPLEO == 1       do "$CONVERSOR"

    if $HACER_INFORMALIDAD == 1 {
        * Los programas se cargan después de las sintaxis por si alguna limpia la memoria
        do "$REPO/herramientas/informalidad/stata/programas_informalidad.do"
        preparar_variables
        capture frame drop resultados
        crear_frame resultados
        exportar_trimestre
        frame resultados: save "$CARPETA_INFORMALIDAD/resultados_t`t'.dta", replace
    }

    if $HACER_EMPLEO == 1 {
        do "$REPO/herramientas/empleo/stata/programas_empleo.do"
        preparar_empleo
        exportar_empleo, frame(res_empleo)
        frame res_empleo: save "$CARPETA_EMPLEO/empleo_t`t'.dta", replace
    }
}
}


**#------------- 5. EXPORTAR -------------

if $HACER_INFORMALIDAD == 1 {
    exportar_csv, carpeta("$CARPETA_INFORMALIDAD") prefijo(resultados_t) ///
        archivo(informalidad_microdatos.csv)
}
if $HACER_EMPLEO == 1 {
    exportar_csv, carpeta("$CARPETA_EMPLEO") prefijo(empleo_t) ///
        archivo(empleo_microdatos.csv)
}


**#------------- 6. SERIE LARGA DE TASAS (opcional) -------------

if $HACER_SERIE_LARGA == 1 {
    do "$REPO/herramientas/empleo/stata/serie_historica.do"
}


**#------------- 7. BASE DE LA PÁGINA DE EMPLEO -------------

if $ARMAR_PAGINA_EMPLEO == 1 {
    do "$REPO/herramientas/empleo/stata/armar_base_empleo.do"
}

log close
