*******************************************************
*   RUTAS COMUNES (las usan empleo e informalidad)     *
*******************************************************
// Lo llama correr_trimestre.do, que antes define DROPBOX y REPO según el usuario.
// Acá solo se cambia algo si se mueven carpetas o se renombran sintaxis.

* Microdatos y sintaxis: viven en Dropbox, no se copian al repo
global BASE     = "$DROPBOX/BASES ORIGINALES AMERICA LATINA/ARGENTINA"
global SINTAXIS = "$DROPBOX/SINTAXIS BASES AMERICA LATINA/ARGENTINA"
global INFORMES = "$DROPBOX/EDIL/Informes"

* Nombre de los archivos de microdatos (TAA = trimestre y dos últimas cifras del año)
global BASE_HASTA_2015 = "Individual_t"       // Individual_t303.dta ... Individual_t415.dta
global BASE_DESDE_2016 = "usu_individual_t"   // usu_individual_t216.dta en adelante

* Sintaxis de creación de variables, por período.
* Si renombran alguna, cambiar SOLO el nombre acá.
global SINT_2003_2011 = "1.1 SINTAXIS CREACIÓN VARIABLES ESTÁTICAS_ARGENTINA_2003-2011.do"
global SINT_2012_2015 = "1.1 SINTAXIS CREACIÓN VARIABLES ESTÁTICAS_ARGENTINA_2012-2015.do"
global SINT_2016_2018 = "1.1 SINTAXIS CREACIÓN VARIABLES ESTÁTICAS_ARGENTINA_2016-2018.do"
global SINT_2019_2020 = "1.1 SINTAXIS CREACIÓN VARIABLES ESTÁTICAS_ARGENTINA_2019-2020.do"
global SINT_2021_T323 = "1.1 SINTAXIS CREACIÓN VARIABLES ESTÁTICAS_ARGENTINA_2021-t323.do"
global SINT_T423_HOY  = "1.1 SINTAXIS CREACIÓN VARIABLES ESTÁTICAS_ARGENTINA_4t23-2026.do"   // 4T 2023 en adelante

* Pobreza (solo informalidad) y conversor de ocupaciones CNO -> CIUO-08 (solo empleo)
global SINT_POBREZA = "$SINTAXIS/1.2 IPC Y VARIABLES Y PARÁMETROS DE POBREZA_ARGENTINA.do"
global CONVERSOR    = "$SINTAXIS/CONVERSOR_CNO-ISCO.do"

* Archivos del tablero de empleo dentro del repo (son datos agregados, no microdatos)
global SERIE_TASAS     = "$REPO/herramientas/empleo/datos/serie_tasas.csv"      // serie larga de tasas
global MANUAL_EMPLEO   = "$REPO/herramientas/empleo/datos/datos_manuales.csv"   // tasas del informe del INDEC
global PAGINA_EMPLEO   = "$REPO/empleo/data/empleo.csv"                         // base que lee la página

* Avisa si falta algo antes de empezar
foreach f in "$SINTAXIS/$SINT_T423_HOY" "$SINT_POBREZA" "$CONVERSOR" {
    capture confirm file "`f'"
    if _rc di as error "OJO: no encuentro `f'"
}
