# =========================================================
# CORRER TODO: base de la página + gráficos + cuadro
# Antes: correr informe_informalidad.do en Stata y revisar las rutas en R/00_config.R
# =========================================================

# Se para en la carpeta herramientas/informalidad (la que contiene R/ y datos/)
if (requireNamespace("rstudioapi", quietly = TRUE) && rstudioapi::isAvailable()) {
  setwd(dirname(dirname(rstudioapi::getActiveDocumentContext()$path)))
}

remove(list = ls(all.names = TRUE))

source("R/01_armar_base.R",       encoding = "UTF-8")
source("R/02_graficos.R",         encoding = "UTF-8")
source("R/03_cuadro_variacion.R", encoding = "UTF-8")

message("\nListo. Revisar los gráficos y el cuadro en ", normalizePath(carpeta_salida),
        "\ny subir informalidad/data/informalidad.csv a GitHub.")
