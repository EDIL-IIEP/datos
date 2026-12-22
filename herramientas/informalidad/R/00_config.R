# =========================================================
# CONFIGURACIÓN DEL INFORME DE INFORMALIDAD
# Lo único que hay que tocar cada trimestre es la sección 1.
# =========================================================

library(dplyr)
library(tidyr)
library(readr)

# ---------------------------------------------------------
# 1. RUTAS (cambiar cada trimestre)
# ---------------------------------------------------------
# Carpeta del informe en Dropbox: ahí deja Stata "informalidad_microdatos.csv"
# y ahí se guardan los gráficos y el cuadro.
carpeta_informe <- "C:/Users/msolc/Dropbox/EDIL/Informes/EMPLEO INFORMAL/INFORME 10. DIC 2026"

archivo_stata   <- file.path(carpeta_informe, "informalidad_microdatos.csv")
carpeta_salida  <- file.path(carpeta_informe, "salidas_R")

# Estas rutas son relativas a la carpeta herramientas/informalidad del repositorio
archivo_manual  <- "datos/datos_manuales.csv"                 # lo que se carga a mano
archivo_pagina  <- "../../informalidad/data/informalidad.csv" # base que lee la página

# ---------------------------------------------------------
# 2. NOMBRES Y ORDEN DE LAS CATEGORÍAS
# ---------------------------------------------------------
# Tienen que coincidir con los de Stata (programas_informalidad.do) y con
# informalidad/config.js de la página. El control de la base avisa si no coinciden.
categorias <- list(
  genero            = c("Hombres", "Mujeres"),
  edad              = c("Entre 16 y 24 años", "Entre 25 y 44 años", "Entre 45 y 64 años", "65 años y más"),
  educacion         = c("Hasta secundario incompleto", "Secundario completo/Universitario incompleto",
                        "Universitario completo"),
  region            = c("GBA", "NOA", "NEA", "Cuyo", "Pampeana", "Patagonia"),
  sector_economico  = c("Industria", "Construcción", "Comercio", "Transporte y comunicaciones",
                        "Servicios financ. y prof.", "Servicios personales", "Serv. Doméstico",
                        "Sector público", "Otros"),
  tamano_empresa    = c("Hasta 5 trabajadores", "Entre 6 y 40 trabajadores", "Más de 40 trabajadores"),
  categ_ocupacional = c("Total", "Asalariado", "Independientes", "Patrón", "Cuenta propia",
                        "Trabajador familiar sin remuneración"),
  quintil_ingreso   = paste("Quintil", 1:5),
  aglomerado        = c("Gran La Plata", "Bahía Blanca - Cerri", "Gran Rosario", "Gran Santa Fe",
                        "Gran Paraná", "Posadas", "Gran Resistencia", "Comodoro Rivadavia - Rada Tilly",
                        "Gran Mendoza", "Corrientes", "Gran Córdoba", "Concordia", "Formosa",
                        "Neuquén - Plottier", "Santiago del Estero - La Banda", "Jujuy - Palpalá",
                        "Río Gallegos", "Gran Catamarca", "Gran Salta", "La Rioja", "Gran San Luis",
                        "Gran San Juan", "Gran Tucumán - Tafí Viejo", "Santa Rosa - Toay",
                        "Ushuaia - Río Grande", "Ciudad Autónoma de Buenos Aires", "Partidos del GBA",
                        "Mar del Plata", "Río Cuarto", "San Nicolás - Villa Constitución",
                        "Rawson - Trelew", "Viedma - Carmen de Patagones"),
  formalidad          = c("Formal", "Informal", "Total"),
  tramo_linea_pobreza = c("Menos del 50% de la LP", "Entre el 50% y 99% de la LP",
                          "Entre 1 y 1.5 líneas", "Más de 1.5 líneas")
)

# Cruces: qué lista usan las filas (categoria) y las columnas (subgrupo)
cruces <- list(
  edad_genero      = c(fila = "edad",      columna = "genero"),
  educacion_genero = c(fila = "educacion", columna = "genero"),
  educacion_tamano = c(fila = "educacion", columna = "tamano_empresa"),
  educacion_region = c(fila = "educacion", columna = "region")
)

# Notas que se agregan solas a la base de la página (Stata deja la nota vacía)
notas_fijas <- tribble(
  ~indicador,   ~variable,     ~subgrupo, ~nota,
  "incidencia", "edad_genero", "Mujeres", "En mujeres, los tramos son 45 a 59 años y 60 años y más"
)

# ---------------------------------------------------------
# 3. PALETA (hoja "Colores" de Datos_tTAA.xlsx)
# ---------------------------------------------------------
paleta <- c(
  coral = "#FF8161", bittersweet = "#EE6362", bittersweet_shimmer = "#BD5050",
  mustard = "#FFD65F", sandy_brown = "#F1A960", tangerine = "#F18827",
  blue_munsell = "#488A97", lapis = "#1E6281", indigo = "#1B536F",
  hookers_green = "#3E6E55", avocado = "#61893B", forest_green = "#3D8940",
  lavender = "#8869AF", amarillo_edad = "#F1A927"
)

colores <- list(
  genero = c("Hombres" = "#1E6281", "Mujeres" = "#BD5050"),
  edad = c("Entre 16 y 24 años" = "#1E6281", "Entre 25 y 44 años" = "#BD5050",
           "Entre 45 y 64 años" = "#61893B", "65 años y más" = "#F1A927"),
  educacion = c("Hasta secundario incompleto" = "#1E6281",
                "Secundario completo/Universitario incompleto" = "#BD5050",
                "Universitario completo" = "#F1A927"),
  region = c("GBA" = "#1E6281", "NOA" = "#61893B", "NEA" = "#F1A927",
             "Cuyo" = "#F18827", "Pampeana" = "#BD5050", "Patagonia" = "#488A97"),
  sector_economico = c("Industria" = "#F1A960", "Construcción" = "#EE6362", "Comercio" = "#FFD65F",
                       "Transporte y comunicaciones" = "#BD5050", "Servicios financ. y prof." = "#F18827",
                       "Servicios personales" = "#3E6E55", "Serv. Doméstico" = "#1B536F",
                       "Sector público" = "#1E6281", "Otros" = "#488A97"),
  tamano_empresa = c("Hasta 5 trabajadores" = "#1E6281", "Entre 6 y 40 trabajadores" = "#BD5050",
                     "Más de 40 trabajadores" = "#F1A927"),
  categ_ocupacional = c("Patrón" = "#1E6281", "Asalariado" = "#61893B",
                        "Cuenta propia" = "#F1A927", "Total" = "#BD5050"),
  quintil_ingreso = c("Quintil 1" = "#1B536F", "Quintil 2" = "#F18827", "Quintil 3" = "#BD5050",
                      "Quintil 4" = "#FFD65F", "Quintil 5" = "#3E6E55"),
  formalidad = c("Informal" = "#BD5050", "Formal" = "#1E6281", "Total" = "#3E6E55"),
  tramo_linea_pobreza = c("Menos del 50% de la LP" = "#BD5050", "Entre el 50% y 99% de la LP" = "#EE6362",
                          "Entre 1 y 1.5 líneas" = "#488A97", "Más de 1.5 líneas" = "#1B536F")
)

# ---------------------------------------------------------
# 4. FUNCIONES COMPARTIDAS
# ---------------------------------------------------------
leer_base <- function(ruta) {
  if (!file.exists(ruta)) stop("No encuentro el archivo: ", ruta)
  read_delim(ruta, delim = ";", col_types = cols(.default = col_character()),
             na = character(), locale = locale(encoding = "UTF-8"), progress = FALSE) |>
    mutate(across(everything(), ~ trimws(.x)),
           valor = as.numeric(valor))
}

# "2026T1" -> "1T 2026"
etiqueta_periodo <- function(p) paste0(substr(p, 6, 6), "T ", substr(p, 1, 4))

# Mismo trimestre del año anterior: "2026T1" -> "2025T1"
periodo_interanual <- function(p) paste0(as.integer(substr(p, 1, 4)) - 1, substr(p, 5, 6))

# geom_text() usa mm y theme() usa pt
pt_to_mm <- function(pt) pt / 2.845276

# 23.9% queda igual, 34.0% se muestra 34%
formatear_valor <- function(v) sub("\\.0%$", "%", sprintf("%.1f%%", v))
