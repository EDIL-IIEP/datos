# =========================================================
# 3. CUADRO DE VARIACIÓN INTERANUAL (el Excel del final del informe)
# Informales e incidencia en los dos trimestres, variación y contribución
# de cada grupo a la variación total. Necesita haber corrido 01_armar_base.R
# =========================================================

library(openxlsx)

if (!exists("base")) source("R/01_armar_base.R", encoding = "UTF-8")

carpeta_cuadros <- file.path(carpeta_salida, "cuadros")
dir.create(carpeta_cuadros, showWarnings = FALSE, recursive = TRUE)

# Bloques del cuadro, en orden
bloques <- c(genero = "Género", edad = "Edad", educacion = "Educación", aglomerado = "Aglomerado",
             region = "Región", sector_economico = "Rama de actividad", tamano_empresa = "Tamaño de empresa")

p0 <- periodo_comparado
p1 <- periodo_actual
et0 <- sub(" ", "", etiqueta_periodo(p0))   # "1T2025"
et1 <- sub(" ", "", etiqueta_periodo(p1))

armar_bloque <- function(v) {
  d <- base |>
    filter(variable == v, subgrupo == "", indicador %in% c("informales", "ocupados"),
           periodo %in% c(p0, p1)) |>
    select(categoria, indicador, periodo, valor) |>
    pivot_wider(names_from = c(indicador, periodo), values_from = valor)

  if (anyNA(d) || ncol(d) != 5) stop("Faltan informales u ocupados de '", v, "' para ", p0, " o ", p1)

  d <- d |>
    mutate(categoria = factor(categoria, levels = categorias[[v]])) |>
    arrange(categoria) |>
    mutate(categoria = as.character(categoria))

  # Fila Total: suma de los grupos (como en el Excel original)
  total <- d |> summarise(across(-categoria, sum)) |> mutate(categoria = "Total")
  d <- bind_rows(d, total)

  d |>
    transmute(
      Grupo = c(bloques[[v]], rep("", n() - 1)),
      Categoría = categoria,
      inf0 = .data[[paste0("informales_", p0)]],
      inf1 = .data[[paste0("informales_", p1)]],
      var_nivel = inf1 - inf0,
      inc0 = inf0 / .data[[paste0("ocupados_", p0)]],
      inc1 = inf1 / .data[[paste0("ocupados_", p1)]],
      var_pp = (inc1 - inc0) * 100,
      contribucion = var_nivel / var_nivel[n()]
    )
}

cuadro <- bind_rows(lapply(names(bloques), armar_bloque))
names(cuadro) <- c("Grupo", "Categoría", paste("Informales", et0), paste("Informales", et1),
                   "Variación nivel (personas)", paste("Incidencia", et0), paste("Incidencia", et1),
                   "Variación (p.p.)", "Contribución de la variación")

# ---------------------------------------------------------
# Excel con formato
# ---------------------------------------------------------
wb <- createWorkbook()
modifyBaseFont(wb, fontSize = 10, fontName = "Poppins")
addWorksheet(wb, "Variación interanual", gridLines = FALSE)
writeData(wb, 1, cuadro, headerStyle = createStyle(textDecoration = "bold", wrapText = TRUE,
                                                   valign = "center", border = "bottom"))

filas <- seq_len(nrow(cuadro)) + 1
addStyle(wb, 1, createStyle(numFmt = "#,##0"), rows = filas, cols = 3:5, gridExpand = TRUE)
addStyle(wb, 1, createStyle(numFmt = "0.0%"),  rows = filas, cols = 6:7, gridExpand = TRUE)
addStyle(wb, 1, createStyle(numFmt = "0.0"),   rows = filas, cols = 8,   gridExpand = TRUE)
addStyle(wb, 1, createStyle(numFmt = "0.0%"),  rows = filas, cols = 9,   gridExpand = TRUE)

filas_total <- which(cuadro$Categoría == "Total") + 1
addStyle(wb, 1, createStyle(textDecoration = "bold", border = "bottom"),
         rows = filas_total, cols = 1:9, gridExpand = TRUE, stack = TRUE)
addStyle(wb, 1, createStyle(textDecoration = "bold"), rows = filas, cols = 1, stack = TRUE)

setColWidths(wb, 1, cols = 1:9, widths = c(18, 40, 14, 14, 14, 13, 13, 11, 14))
setRowHeights(wb, 1, rows = 1, heights = 30)
freezePane(wb, 1, firstRow = TRUE)

archivo_cuadro <- file.path(carpeta_cuadros, paste0("variacion_interanual_", p1, ".xlsx"))
saveWorkbook(wb, archivo_cuadro, overwrite = TRUE)
message("Cuadro guardado en ", normalizePath(archivo_cuadro))
