# =========================================================
# 2. GRÁFICOS DEL INFORME
# Lee la base final (la misma de la página). Necesita haber corrido 01_armar_base.R
# Exporta JPG y PNG a 9.03 cm de ancho, fuente Poppins, sin títulos.
# =========================================================

library(ggplot2)
library(colorspace)   # color "engamado" del punto
library(ragg)         # lee las fuentes del sistema (sin showtext)
library(patchwork)

if (!exists("base")) source("R/01_armar_base.R", encoding = "UTF-8")

carpeta_graficos <- file.path(carpeta_salida, "graficos")
dir.create(carpeta_graficos, showWarnings = FALSE, recursive = TRUE)

ggplot_nuevo <- utils::packageVersion("ggplot2") >= "3.5.0"

guardar <- function(p, nombre, ancho, alto, fondo_png = "transparent") {
  ggsave(file.path(carpeta_graficos, paste0(nombre, ".jpg")), plot = p, width = ancho,
         height = alto, units = "cm", dpi = 300, device = ragg::agg_jpeg)
  ggsave(file.path(carpeta_graficos, paste0(nombre, ".png")), plot = p, width = ancho,
         height = alto, units = "cm", dpi = 300, bg = fondo_png, device = ragg::agg_png)
}

# ---------------------------------------------------------
# A. BARRA (trimestre actual) + PUNTO (interanual)
# ---------------------------------------------------------
# categorias: las que se grafican (las de la paleta); "Total" solo si está en la paleta.
# orden_manual: orden EXACTO de arriba hacia abajo. Si es NULL, de mayor a menor.

preparar_datos <- function(base, variable_sel, indicador_sel, periodo_act, periodo_ia,
                           categorias, orden_manual = NULL) {

  datos <- base |>
    filter(variable == variable_sel, indicador == indicador_sel, subgrupo == "",
           periodo %in% c(periodo_act, periodo_ia), categoria %in% categorias) |>
    select(categoria, periodo, valor) |>
    pivot_wider(names_from = periodo, values_from = valor)

  faltan <- setdiff(c(periodo_act, periodo_ia), names(datos))
  if (length(faltan) > 0 || anyNA(datos)) {
    stop("Faltan datos de '", variable_sel, "' para ", paste(c(periodo_act, periodo_ia), collapse = " / "))
  }
  datos <- rename(datos, valor_actual = all_of(periodo_act), valor_interanual = all_of(periodo_ia))

  if (is.null(orden_manual)) {
    orden_final <- arrange(datos, desc(valor_actual))$categoria
  } else {
    orden_final <- orden_manual
  }

  # Factor invertido porque coord_flip() dibuja de abajo hacia arriba
  datos$categoria <- factor(datos$categoria, levels = rev(orden_final))
  datos <- arrange(datos, categoria)

  # La etiqueta va a la derecha del mayor entre barra y punto
  margen <- max(c(datos$valor_actual, datos$valor_interanual)) * 0.03
  datos$label_pos <- pmax(datos$valor_actual, datos$valor_interanual) + margen
  datos
}

graficar_barra_punto <- function(datos, colores, archivo_salida,
                                 oscurecer_punto = 0.35, legend_ncol = NULL,
                                 alto_max_cm = NULL) {
  n <- nrow(datos)

  categorias_sin_color <- setdiff(as.character(datos$categoria), names(colores))
  if (length(categorias_sin_color) > 0) {
    stop("Faltan colores para: ", paste(categorias_sin_color, collapse = ", "))
  }

  # Color del punto: versión oscurecida del color de su propia barra
  color_punto_categoria <- setNames(colorspace::darken(colores, amount = oscurecer_punto), names(colores))
  datos$color_punto <- unname(color_punto_categoria[as.character(datos$categoria)])

  # Columnas de la leyenda: una fila si entra en 9.03 cm; si no, 1 o 2 columnas
  if (is.null(legend_ncol)) {
    ancho_char_cm   <- 0.14
    ancho_swatch_cm <- 0.9
    ancho_una_fila  <- sum(nchar(as.character(datos$categoria))) * ancho_char_cm + n * ancho_swatch_cm
    max_chars       <- max(nchar(as.character(datos$categoria)))
    legend_ncol <- dplyr::case_when(
      ancho_una_fila <= 9.03 ~ n,
      max_chars > 25         ~ 1,
      TRUE                   ~ 2
    )
  }
  filas_leyenda <- ceiling(n / legend_ncol)

  alto_cm      <- (n * 1.05) + (filas_leyenda * 0.55) + 1.2
  ancho_barra  <- 0.9
  tamano_punto <- 2.5
  stroke_punto <- 0.6
  compacto     <- FALSE

  # Tope de alto: comprime barras y leyenda; el punto ocupa ~60% del grosor de la barra
  if (!is.null(alto_max_cm) && alto_cm > alto_max_cm) {
    compacto        <- TRUE
    alto_cm         <- alto_max_cm
    alto_fila_ley   <- 0.38
    espacio_fijo_cm <- 0.9
    alto_franja_mm  <- (alto_cm - filas_leyenda * alto_fila_ley - espacio_fijo_cm) * 10 / n
    grosor_barra_mm <- alto_franja_mm * ancho_barra
    tamano_punto    <- min(2.5, 0.6 * grosor_barra_mm / 1.07)
    stroke_punto    <- 0.45
  }

  tema_compacto <- if (compacto && ggplot_nuevo) {
    theme(legend.key.spacing.y = unit(0.3, "mm"), legend.box.spacing = unit(2, "mm"))
  } else if (compacto) {
    theme(legend.box.spacing = unit(2, "mm"))
  } else {
    theme()
  }

  p <- ggplot(datos, aes(x = categoria, y = valor_actual, fill = categoria)) +
    geom_col(width = ancho_barra) +
    geom_point(aes(y = valor_interanual), fill = datos$color_punto,
               shape = 21, size = tamano_punto, stroke = stroke_punto, colour = "white") +
    geom_text(aes(y = label_pos, label = formatear_valor(valor_actual), color = categoria),
              family = "Poppins", fontface = "bold", size = pt_to_mm(7), hjust = 0) +
    scale_fill_manual(values = colores) +
    scale_color_manual(values = colores, guide = "none") +
    guides(fill = guide_legend(ncol = legend_ncol, byrow = TRUE, reverse = TRUE)) +
    scale_y_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.12))) +
    coord_flip() +
    theme_minimal(base_family = "Poppins") +
    theme(
      plot.title = element_blank(),
      plot.caption = element_blank(),
      axis.title = element_blank(),
      axis.text.y = element_blank(),
      axis.text.x = element_text(color = "gray40", size = 7),
      panel.grid.major.y = element_blank(),
      panel.grid.major.x = element_line(color = "gray90"),
      panel.grid.minor = element_blank(),
      axis.ticks = element_blank(),
      legend.title = element_blank(),
      legend.position = "bottom",
      legend.text = element_text(family = "Poppins", size = 7),
      legend.key.size = unit(if (compacto) 2.5 else 3, "mm"),
      legend.spacing.x = unit(1, "mm"),
      legend.margin = margin(t = if (compacto) 0 else 2, b = 0),
      plot.margin = margin(if (compacto) 3 else 5, 10, if (compacto) 3 else 5, 5)
    ) +
    tema_compacto

  guardar(p, archivo_salida, 9.03, alto_cm)
  p
}

# Categoría ocupacional usa el último dato trimestral publicado (manual, por ejemplo 2T);
# el resto, el último trimestre de microdatos.
periodo_ocup <- base |>
  filter(variable == "categ_ocupacional", indicador == "incidencia", categoria == "Patrón") |>
  pull(periodo) |> max()

config_graficos <- list(
  ocupacional = list(variable = "categ_ocupacional", periodo_actual = periodo_ocup,
                     orden = c("Patrón", "Asalariado", "Total", "Cuenta propia")),
  genero      = list(variable = "genero"),
  edad        = list(variable = "edad", orden = categorias$edad),
  educacion   = list(variable = "educacion"),
  region      = list(variable = "region"),
  sector      = list(variable = "sector_economico", legend_ncol = 2, alto_max_cm = 7),
  tamano_empresa = list(variable = "tamano_empresa"),
  quintiles   = list(variable = "quintil_ingreso"),
  pobreza_formalidad = list(variable = "formalidad", indicador = "trabajadores_hogares_pobres")
)

for (nombre_grafico in names(config_graficos)) {
  cfg <- config_graficos[[nombre_grafico]]
  per_act <- if (!is.null(cfg$periodo_actual)) cfg$periodo_actual else periodo_actual
  colores_cfg <- colores[[cfg$variable]]

  datos <- preparar_datos(
    base,
    variable_sel  = cfg$variable,
    indicador_sel = if (!is.null(cfg$indicador)) cfg$indicador else "incidencia",
    periodo_act   = per_act,
    periodo_ia    = periodo_interanual(per_act),
    categorias    = names(colores_cfg),
    orden_manual  = cfg$orden
  )
  graficar_barra_punto(datos, colores = colores_cfg,
                       archivo_salida = paste0("grafico_", nombre_grafico),
                       legend_ncol = cfg$legend_ncol, alto_max_cm = cfg$alto_max_cm)
  message("Gráfico ", nombre_grafico, ": ", etiqueta_periodo(per_act), " vs ",
          etiqueta_periodo(periodo_interanual(per_act)))
}

# ---------------------------------------------------------
# B. INTENSIDAD DE LA POBREZA (barras apiladas + leyenda agrupada)
# ---------------------------------------------------------
colores_pob <- colores$tramo_linea_pobreza

datos_pob <- base |>
  filter(indicador == "intensidad_pobreza", variable == "tramo_linea_pobreza",
         periodo %in% c(periodo_comparado, periodo_actual)) |>
  mutate(
    grupo_x = paste0(c("Formal" = "Formales", "Informal" = "Informales")[subgrupo], "\n",
                     etiqueta_periodo(periodo)),
    orden_x = paste(periodo, subgrupo),
    categoria = factor(categoria, levels = rev(names(colores_pob)))
  ) |>
  arrange(orden_x)
datos_pob$grupo_x <- factor(datos_pob$grupo_x, levels = unique(datos_pob$grupo_x))

umbral_etiqueta <- 5

p_barras <- ggplot(datos_pob, aes(x = grupo_x, y = valor, fill = categoria)) +
  geom_col(position = "stack", width = 0.6) +
  geom_text(aes(label = ifelse(valor >= umbral_etiqueta, formatear_valor(valor), "")),
            position = position_stack(vjust = 0.5),
            family = "Poppins", fontface = "bold", color = "white", size = pt_to_mm(7)) +
  scale_fill_manual(values = colores_pob) +
  scale_y_continuous(labels = function(x) paste0(x, "%"), expand = expansion(mult = c(0, 0.02))) +
  theme_minimal(base_family = "Poppins") +
  theme(legend.position = "none", axis.title = element_blank(),
        axis.text = element_text(size = 7, color = "gray40", family = "Poppins"),
        panel.grid.minor = element_blank(), panel.grid.major.x = element_blank())

# Leyenda custom: posiciones según el largo de cada texto, corchetes Pobres / No pobres
grupos_leyenda <- c("Pobres", "Pobres", "No pobres", "No pobres")
ancho_por_char <- 0.1; ancho_swatch <- 0.35; gap_item <- 0.55; gap_grupo <- 0.9
ancho_item <- ancho_swatch + nchar(names(colores_pob)) * ancho_por_char
x_start <- numeric(length(colores_pob))
for (i in seq_along(colores_pob)[-1]) {
  gap <- if (grupos_leyenda[i] != grupos_leyenda[i - 1]) gap_grupo else gap_item
  x_start[i] <- x_start[i - 1] + ancho_item[i - 1] + gap
}
leyenda_datos <- data.frame(categoria = names(colores_pob), grupo = grupos_leyenda,
                            x = x_start, x_fin = x_start + ancho_item, y = 1)

corchete <- function(grupo, color, texto) {
  r <- range(c(leyenda_datos$x[leyenda_datos$grupo == grupo], leyenda_datos$x_fin[leyenda_datos$grupo == grupo]))
  list(
    annotate("segment", x = r[1] - 0.05, xend = r[2] + 0.05, y = 1.35, yend = 1.35, linewidth = 0.4, color = color),
    annotate("segment", x = r[1] - 0.05, xend = r[1] - 0.05, y = 1.3, yend = 1.35, linewidth = 0.4, color = color),
    annotate("segment", x = r[2] + 0.05, xend = r[2] + 0.05, y = 1.3, yend = 1.35, linewidth = 0.4, color = color),
    annotate("text", x = mean(r), y = 1.55, label = texto, fontface = "bold",
             family = "Poppins", size = pt_to_mm(7), color = color)
  )
}

p_leyenda <- ggplot(leyenda_datos, aes(x = x, y = y)) +
  geom_point(aes(color = categoria), shape = 15, size = 4) +
  geom_text(aes(label = categoria), hjust = 0, nudge_x = 0.2,
            family = "Poppins", size = pt_to_mm(7), color = "#333333") +
  scale_color_manual(values = colores_pob, guide = "none") +
  corchete("Pobres", colores_pob[[1]], "POBRES") +
  corchete("No pobres", colores_pob[[4]], "NO POBRES") +
  xlim(-0.2, max(leyenda_datos$x_fin) + 0.2) + ylim(0.8, 1.8) +
  theme_void()

p_pobreza <- p_barras / p_leyenda + plot_layout(heights = c(5, 1.3))
guardar(p_pobreza, "grafico_niveles_pobreza", 16, 11, fondo_png = "white")
message("Gráfico niveles_pobreza: ", etiqueta_periodo(periodo_comparado), " y ", etiqueta_periodo(periodo_actual))

# ---------------------------------------------------------
# C. TREEMAP: COMPOSICIÓN DE LA INFORMALIDAD (Anexo I)
# ---------------------------------------------------------
if (requireNamespace("treemapify", quietly = TRUE)) {

  dimensiones <- c(genero = "Género", edad = "Tramos de edad", educacion = "Nivel educativo",
                   region = "Región", sector_economico = "Rama de actividad",
                   tamano_empresa = "Tamaño de empresa")
  abreviar <- c("Hasta secundario incompleto" = "HSI",
                "Secundario completo/Universitario incompleto" = "SC/UI",
                "Universitario completo" = "UC")
  colores_treemap <- unlist(unname(colores[names(dimensiones)]))
  names(colores_treemap) <- ifelse(names(colores_treemap) %in% names(abreviar),
                                   abreviar[names(colores_treemap)], names(colores_treemap))

  graficar_treemap <- function(periodo_sel) {
    datos <- base |>
      filter(indicador == "composicion_informales", periodo == periodo_sel,
             variable %in% names(dimensiones)) |>
      mutate(dimension = factor(dimensiones[variable], levels = dimensiones),
             categoria = ifelse(categoria %in% names(abreviar), abreviar[categoria], categoria))

    p <- ggplot(datos, aes(area = valor, fill = categoria,
                           label = paste0(categoria, "\n", formatear_valor(valor)))) +
      treemapify::geom_treemap(color = "white", size = 1.5) +
      treemapify::geom_treemap_text(family = "Poppins", colour = "white", place = "centre",
                                    grow = FALSE, reflow = TRUE, size = 11, min.size = 4,
                                    fontface = "bold") +
      scale_fill_manual(values = colores_treemap, guide = "none", na.value = "grey50") +
      facet_wrap(~dimension, ncol = 2) +
      labs(title = "Composición de la informalidad laboral", subtitle = etiqueta_periodo(periodo_sel)) +
      theme_minimal(base_family = "Poppins", base_size = 14) +
      theme(strip.text = element_text(face = "bold", size = 15, hjust = 0, color = "black"),
            strip.background = element_blank(),
            plot.title = element_text(face = "bold", size = 18, color = "#1E6281", margin = margin(b = 10)),
            plot.subtitle = element_text(size = 14, color = "grey30", margin = margin(b = 20)),
            panel.spacing = unit(1.5, "lines"))

    guardar(p, paste0("treemap_composicion_", periodo_sel), 21, 29.7, fondo_png = "white")
  }

  for (per in c(periodo_comparado, periodo_actual)) graficar_treemap(per)
  message("Treemaps de composición: ", etiqueta_periodo(periodo_comparado), " y ", etiqueta_periodo(periodo_actual))
} else {
  message("No está instalado treemapify: no se hizo el treemap (install.packages('treemapify')).")
}

message("\nGráficos guardados en ", normalizePath(carpeta_graficos))
