# =========================================================
# 1. ARMAR LA BASE FINAL (la que lee la página y usan los gráficos)
# Junta la salida de Stata con los datos que se cargan a mano,
# controla que todo esté bien y guarda informalidad/data/informalidad.csv
# =========================================================

source("R/00_config.R")

stata  <- leer_base(archivo_stata)  |> mutate(origen = "microdatos")
manual <- leer_base(archivo_manual) |> mutate(origen = "manual")

clave <- c("indicador", "variable", "categoria", "subgrupo", "periodo")

# ---------------------------------------------------------
# Superposiciones: si un dato está en las dos bases, manda el manual
# (por ejemplo, la serie de categoría ocupacional, que sale de otro proceso)
# ---------------------------------------------------------
superpuestos <- inner_join(stata, manual, by = clave, suffix = c("_stata", "_manual")) |>
  mutate(diferencia = valor_manual - valor_stata)

if (nrow(superpuestos) > 0) {
  message("\n", nrow(superpuestos), " datos están en Stata y en la base manual; se usa el manual.")
  grandes <- superpuestos |>
    filter((unidad_manual == "%" & abs(diferencia) > 0.15) |
           (unidad_manual == "personas" & abs(diferencia) / valor_stata > 0.01))
  if (nrow(grandes) > 0) {
    message("OJO: estos difieren más que por redondeo:")
    print(as.data.frame(select(grandes, all_of(clave), valor_stata, valor_manual)), row.names = FALSE)
  }
}

base <- bind_rows(manual, anti_join(stata, manual, by = clave))

# Notas fijas (solo donde la nota está vacía)
base <- base |>
  left_join(rename(notas_fijas, nota_fija = nota), by = c("indicador", "variable", "subgrupo")) |>
  mutate(nota = if_else(nota == "" & !is.na(nota_fija), nota_fija, nota)) |>
  select(-nota_fija)

# ---------------------------------------------------------
# CONTROLES: junta todos los problemas y los muestra juntos
# ---------------------------------------------------------
problemas <- character()
avisar <- function(...) problemas <<- c(problemas, paste0(...))

# Formato general
if (any(is.na(base$valor)))                       avisar("Hay valores vacíos o no numéricos.")
if (any(!grepl("^\\d{4}T[1-4]$", base$periodo)))  avisar("Hay períodos que no tienen formato AAAAT#.")
if (any(!base$unidad %in% c("%", "personas")))    avisar("Hay unidades distintas de % y personas.")
dup <- base |> count(across(all_of(clave))) |> filter(n > 1)
if (nrow(dup) > 0) avisar("Hay ", nrow(dup), " filas repetidas.")

# Nombres de categorías
for (v in intersect(names(categorias), unique(base$variable))) {
  raras <- setdiff(unique(base$categoria[base$variable == v]), categorias[[v]])
  if (length(raras) > 0)
    avisar("'", v, "' tiene categorías que no están en la lista: ", paste(raras, collapse = " | "))
}
for (cr in names(cruces)) {
  d <- filter(base, variable == cr)
  raras <- c(setdiff(unique(d$categoria), categorias[[cruces[[cr]]["fila"]]]),
             setdiff(unique(d$subgrupo),  categorias[[cruces[[cr]]["columna"]]]))
  if (length(raras) > 0)
    avisar("El cruce '", cr, "' tiene categorías que no están en la lista: ", paste(raras, collapse = " | "))
}

# Composiciones que tienen que sumar 100
sumas <- base |>
  filter(indicador %in% c("composicion_informales", "intensidad_pobreza")) |>
  group_by(indicador, variable, subgrupo, periodo) |>
  summarise(suma = sum(valor), .groups = "drop") |>
  filter(abs(suma - 100) > 0.5)
if (nrow(sumas) > 0) {
  avisar("Hay composiciones que no suman 100:")
  print(as.data.frame(sumas), row.names = FALSE)
}

# Incidencias entre 0 y 100
if (any(base$unidad == "%" & base$indicador != "brecha_salarial" & (base$valor < 0 | base$valor > 100)))
  avisar("Hay porcentajes fuera de 0-100.")

# Los dos trimestres de microdatos tienen que estar completos
periodos_stata <- sort(unique(stata$periodo))
if (length(periodos_stata) != 2 || periodo_interanual(periodos_stata[2]) != periodos_stata[1]) {
  avisar("La salida de Stata debería tener dos trimestres interanuales y tiene: ",
         paste(periodos_stata, collapse = ", "))
}

# Datos ilustrativos que quedaron
n_ilus <- sum(grepl("ILUSTRATIVO", base$nota))
if (n_ilus > 0) avisar("Quedan ", n_ilus, " datos marcados como ILUSTRATIVO.")

if (length(problemas) > 0) {
  stop("\n\nLa base tiene problemas, no se guardó:\n- ", paste(problemas, collapse = "\n- "),
       call. = FALSE)
}

# ---------------------------------------------------------
# GUARDAR
# ---------------------------------------------------------
formatear_numero <- function(x, unidad) {
  texto <- ifelse(unidad == "personas",
                  formatC(round(x), format = "f", digits = 0),
                  formatC(x, format = "f", digits = 4))
  texto <- sub("(\\.\\d*?)0+$", "\\1", texto)   # 45.9000 -> 45.9
  sub("\\.$", "", texto)                         # 45.     -> 45
}

base_final <- base |>
  mutate(valor = formatear_numero(valor, unidad)) |>
  select(indicador, variable, categoria, subgrupo, periodo, valor, unidad, nota) |>
  arrange(variable, indicador, periodo)

dir.create(dirname(archivo_pagina), showWarnings = FALSE, recursive = TRUE)
write.table(base_final, archivo_pagina, sep = ";", quote = FALSE, row.names = FALSE,
            na = "", fileEncoding = "UTF-8")

message("\nBase guardada en ", normalizePath(archivo_pagina), ": ", nrow(base_final), " filas.")
message("Trimestres de microdatos: ", paste(periodos_stata, collapse = " y "),
        ". Último dato manual: ", max(manual$periodo), ".")

# Para los scripts que siguen
base <- base |> select(-origen)
periodo_actual     <- periodos_stata[2]
periodo_comparado  <- periodos_stata[1]
