# EDIL Datos

Portal de tableros interactivos de los informes de EDIL (IIEP UBA-CONICET). Es un sitio estático: no necesita servidor ni base de datos y se publica gratis con GitHub Pages.

## Guía paso a paso

Esta guía va desde el zip hasta tener los datos publicados. Las secciones de más abajo explican cada parte con más detalle.

### A. La primera vez (una sola vez por persona)

1. **Tener el repositorio en la compu.** Instalar [GitHub Desktop](https://desktop.github.com), iniciar sesión y, en *File > Clone repository*, elegir `edil-datos`. Dejarlo en la carpeta que propone (`Documentos\GitHub\edil-datos`). **No** clonarlo dentro de Dropbox.
2. **Copiar el contenido del zip.** El zip trae el repositorio completo (los tres tableros y las herramientas) en la carpeta `edil-datos`, y aparte la carpeta `para_dropbox`.
   1. Antes de tocar nada, copiar a un lugar seguro `herramientas\informalidad\datos\datos_manuales.csv` de tu repositorio actual: es lo único de informalidad que no viene en el zip.
   2. En la carpeta del repositorio, borrar todo **menos la carpeta oculta `.git`** (si no ves las carpetas ocultas, en el Explorador de Windows: *Vista > Mostrar > Elementos ocultos*).
   3. Pegar ahí todo lo que hay dentro de la carpeta `edil-datos` del zip (incluido el archivo `.nojekyll`).
   4. Volver a poner `herramientas\informalidad\datos\datos_manuales.csv` en su lugar.
   5. En GitHub Desktop vas a ver la lista de cambios. Es normal que figuren como borrados `herramientas/armar_base_informalidad.py` y `herramientas/informalidad/stata/informe_informalidad.do`: los reemplaza `herramientas/correr_trimestre.do`.
3. **Poner el conversor en Dropbox.** Copiar `para_dropbox/CONVERSOR_CNO-ISCO.do` (viene en el zip) en `Dropbox\SINTAXIS BASES AMERICA LATINA\ARGENTINA\` (reemplaza al anterior; guardar el viejo por las dudas).
4. **Agregar tu usuario.** En Stata, escribir `display c(username)` para ver tu nombre de usuario. Abrir `herramientas\correr_trimestre.do` y, en la sección 1, copiar uno de los bloques que empiezan con ``if "`usuario'" == ...`` y cambiar el nombre de usuario, la ruta de tu Dropbox (`DROPBOX`) y la del repositorio (`REPO`). Usar barras `/` en las rutas.
5. **Revisar los nombres de las sintaxis.** En `herramientas\comun\stata\00_rutas.do` están los nombres exactos de las sintaxis 1.1 de Dropbox. Si alguno no coincide, Stata avisa al empezar con "OJO: no encuentro…".
6. **Primera corrida (con la serie larga).** En la sección 2 de `correr_trimestre.do`:
   - `TRIM_ACTUAL` = último trimestre con microdatos (por ejemplo `326` para 3T 2026),
   - `HACER_EMPLEO = 1`, `HACER_SERIE_LARGA = 1`, `ARMAR_PAGINA_EMPLEO = 1`, `HACER_INFORMALIDAD = 0`,
   - `CARPETA_EMPLEO` = la carpeta del trimestre (por ejemplo `.../EMPLEO TOTAL/2026T3`; si no existe, Stata la crea).

   Correr todo el do-file (*Do*). Tarda un rato porque abre todas las bases desde 3T 2003. Al final tiene que decir "Base de la página guardada en …". Si en cambio dice "La base tiene problemas", arriba de ese mensaje está la lista de qué corregir (ver la tabla de problemas más abajo).
7. **Mirar el tablero en la compu antes de publicar.** Abrir una terminal en la carpeta del repositorio (en GitHub Desktop: *Repository > Open in Command Prompt*), escribir `python -m http.server 8000` y abrir `http://localhost:8000/empleo/` en el navegador. El aviso de "Datos ilustrativos" ya no tiene que aparecer.
8. **Publicar.** En GitHub Desktop aparecen los archivos cambiados. Escribir un resumen (por ejemplo "Empleo: primera versión"), *Commit to main* y después *Push origin*. En uno o dos minutos se actualiza el sitio.

### B. Cada trimestre: cuando sale el informe de mercado de trabajo del INDEC

1. Abrir `herramientas\empleo\datos\datos_manuales.csv` con un editor de texto (el Bloc de notas sirve) y agregar cuatro filas con las tasas del trimestre nuevo (actividad, empleo, desocupación y subocupación de la población total). El formato está en la sección "Cómo actualizar" de Panorama del empleo.
2. En `correr_trimestre.do`, poner todo en 0 salvo `ARMAR_PAGINA_EMPLEO = 1`. `CARPETA_EMPLEO` sigue apuntando al último trimestre con microdatos.
3. Correrlo. No abre bases: solo junta y controla. Tiene que terminar con "Base de la página guardada".
4. Mirar el tablero en la compu (paso A.7) y publicar (paso A.8), con un resumen como "Empleo: tasas INDEC 4T 2026".

### C. Cada trimestre: cuando salen los microdatos de la EPH

1. **Base nueva en Dropbox.** Guardar la base de personas en `BASES ORIGINALES AMERICA LATINA\ARGENTINA\` con el nombre `usu_individual_tTAA.dta` (por ejemplo `usu_individual_t426.dta`).
2. **Carpeta del trimestre.** No hace falta crearla: Stata crea `CARPETA_EMPLEO` si no existe (la carpeta `EMPLEO TOTAL` sí tiene que existir).
3. **En `correr_trimestre.do`**, sección 2:
   - `TRIM_ACTUAL` = el trimestre nuevo (`426`),
   - `HACER_EMPLEO = 1` y `ARMAR_PAGINA_EMPLEO = 1`,
   - `HACER_INFORMALIDAD = 1` si en el mismo trimestre se hace el informe de informalidad (así cada base se abre una sola vez),
   - `HACER_SERIE_LARGA = 0` (la serie se actualiza sola),
   - `CARPETA_EMPLEO` y, si corresponde, `CARPETA_INFORMALIDAD`.
4. **Correrlo.** Al final:
   - empleo: "Base de la página guardada en …/empleo/data/empleo.csv";
   - informalidad: "Listo: … filas en …/informalidad_microdatos.csv".
   El registro completo queda en `log_trimestre_tTAA.log`, dentro de la carpeta del trimestre.
5. **Informalidad, como siempre:** en `herramientas\informalidad\R\00_config.R` cambiar `carpeta_informe` y correr `R\correr_todo.R` en RStudio (base de la página, gráficos y cuadro del informe).
6. **Mirar y publicar** (pasos A.7 y A.8). Archivos que tienen que aparecer cambiados en GitHub Desktop: `empleo/data/empleo.csv`, `herramientas/empleo/datos/serie_tasas.csv` y, si se hizo informalidad, `informalidad/data/informalidad.csv`.

### D. Si algo sale mal

| Mensaje de Stata | Qué significa | Qué hacer |
|---|---|---|
| No reconozco el usuario … | Falta tu bloque en la sección 1 | Paso A.4 |
| No encuentro la base … | El archivo del trimestre no está o tiene otro nombre | Revisar el nombre (`usu_individual_tTAA.dta`, o `Individual_tTAA.dta` hasta 2015) |
| OJO: no encuentro … sintaxis | Cambió el nombre de una sintaxis en Dropbox | Corregirlo en `comun/stata/00_rutas.do` |
| … tiene … valores entre los ocupados y se esperaban … nombres | (informalidad) cambió una categoría | Revisar la "Correspondencia" que muestra Stata |
| La base tiene problemas … NO se guardó | Algún control falló; la página no se tocó | Leer la lista de arriba del mensaje: dice qué categoría, composición o trimestre no cuadra |
| Quedan … datos marcados como ILUSTRATIVO | Todavía hay datos de prueba | Pasa solo la primera vez si falta la serie larga o los microdatos: correr con `HACER_EMPLEO = 1` |

Si algo se publicó mal, en GitHub Desktop, pestaña *History*, clic derecho sobre el último cambio y *Revert changes in commit*; después *Push origin*. El sitio vuelve a la versión anterior.

### E. Qué va al repositorio y qué no

- **Sí:** el código (`herramientas/`), las páginas y las bases agregadas (`empleo/data/`, `informalidad/data/`, `formal/data/`, `serie_tasas.csv`, `datos_manuales.csv`).
- **No:** microdatos, logs, salidas de Stata (`empleo_microdatos.csv`, `informalidad_microdatos.csv`) ni gráficos del informe. Todo eso queda en Dropbox.

## Datos manuales: qué cargar cada trimestre

Cada tablero tiene un `datos_manuales.csv` con lo que **no** sale de los microdatos. Al lado hay una `plantilla_datos_manuales.csv` con las filas necesarias para un trimestre: copiar esas filas al final de `datos_manuales.csv`, reemplazar `AAAAT#` por el trimestre, con la letra T escrita (por ejemplo `2026T4`, **no** `20264` ni `20264#`) y completar `valor` (punto decimal; porcentajes como `45.9`, personas sin puntos de miles). Si un valor queda vacío, el control no deja guardar la base.

**Empleo** (`herramientas/empleo/datos/`), cuando sale el informe de mercado de trabajo del INDEC: 4 filas, las tasas de la población total (actividad, empleo, desocupación y subocupación). Cuando después llegan los microdatos, Stata calcula lo mismo; las filas manuales se pueden dejar (mandan ellas) o borrar.

**Informalidad** (`herramientas/informalidad/datos/`), con el trimestre general del informe (el más reciente, por ejemplo 2T):

| Bloque | Filas | Para qué |
|---|---|---|
| Serie por categoría ocupacional | `incidencia` (Total, Asalariado, Independientes, Patrón, Cuenta propia) e `informales` y `ocupados` (Total, Asalariado) | Serie larga, portada y gráfico de categoría ocupacional |
| Composición de los informales | `composicion_informales` por categoría (4 filas, suman 100) | Composición en la portada |
| Variación interanual | `variacion_informales` (Total, Asalariado, Independientes, Patrón, Cuenta propia), en personas; en `nota`, qué trimestres compara | Cascada de la portada |
| Brecha salarial | `brecha_salarial` Total, con el trimestre de los microdatos (por ejemplo 1T) | Sección de ingresos |
| América Latina | `incidencia` por `pais` (10 países). Solo cuando hay datos nuevos; si un país tiene un dato más viejo, aclararlo en `nota` (por ejemplo "Dato de 4T 2025") | Mapa de América Latina |

Las filas de `composicion_empleo` y `tasa_empleo` que tenía la base original hoy no las usa el tablero: no hace falta seguir cargándolas.

Copiar las filas tal cual están en la plantilla: mismas mayúsculas (`Total`, no `TOTAL`), indicadores sin tilde (`desocupacion`, no `desocupación`) y la columna `subgrupo` vacía (los dos `;;` seguidos).

**Transiciones laborales** (`informalidad/data/transiciones.csv`): este archivo lo lee la página directamente, sin pasar por Stata ni R. Ver "Transiciones laborales" en la sección de informalidad.

## Estructura

```
index.html            portada del portal (toma el último dato de cada tablero)
assets/edil.css       diseño compartido por todos los tableros
assets/fonts/         tipografías Figtree y Schibsted Grotesk
assets/vendor/        librerías (d3, html-to-image)
empleo/               tablero trimestral "Panorama del empleo" (EPH)
informalidad/         tablero del informe trimestral de empleo informal
formal/               tablero del informe mensual de empleo formal
herramientas/         todo lo que arma las bases (ver "Cómo se organiza el procesamiento")
```

Cada tablero tiene su color de pastilla del logo: empleo, siena; informalidad, coral; empleo formal, azul petróleo. En la portada y en el encabezado van en ese orden.

## Cómo se organiza el procesamiento

El **código** vive en un solo lugar, este repositorio. Los **datos** viven en Dropbox y no se copian:

```
Dropbox/  (en la compu de cada persona)
  BASES ORIGINALES AMERICA LATINA/ARGENTINA/   microdatos de la EPH (Individual_tTAA.dta hasta 2015, usu_individual_tTAA.dta desde 2016)
  SINTAXIS BASES AMERICA LATINA/ARGENTINA/     sintaxis 1.1 por período, 1.2 de pobreza y CONVERSOR_CNO-ISCO.do
  EDIL/Informes/
    EMPLEO TOTAL/2026T3/                       salidas del tablero de empleo (una carpeta por trimestre)
    EMPLEO INFORMAL/INFORME 10. DIC 2026/      salidas del informe de informalidad, como siempre
    EMPLEO FORMAL/...

Documentos/GitHub/edil-datos/  (este repositorio, FUERA de Dropbox)
  herramientas/
    correr_trimestre.do        lo único que se corre en Stata cada trimestre (empleo + informalidad)
    comun/stata/00_rutas.do    carpetas y nombres de las sintaxis de Dropbox
    comun/stata/programas_comunes.do   abrir base, elegir sintaxis, tasas principales, exportar
    empleo/       stata/ datos/       todo en Stata (procesa y arma la base de la página)
    informalidad/ stata/ R/ datos/    Stata procesa; R arma la base, los gráficos y el cuadro del informe
    armar_base_formal.py       empleo formal (desde los Excel)
```

Reglas:

1. **Las carpetas de informe no se renombran.** Los scripts solo usan las rutas que se escriben en `correr_trimestre.do` (y, para informalidad, en `herramientas/informalidad/R/00_config.R`).
2. **Cada base se abre una sola vez por trimestre.** `correr_trimestre.do` abre la base, corre la sintaxis 1.1 que corresponde al período y de ahí salen las dos exportaciones (empleo e informalidad). Una definición que cambia, cambia en un solo lugar.
3. **Los microdatos no van al repositorio.** Solo código y bases agregadas.
4. **El repositorio no puede estar dentro de Dropbox, Drive ni OneDrive**: la sincronización rompe la carpeta oculta de Git.
5. **Un commit por actualización**, con nombres como "Empleo 3T 2026" o "Informalidad 2T 2026".

La primera vez, cada persona agrega su bloque al principio de `correr_trimestre.do` (dónde está su Dropbox y dónde clonó el repositorio). Si se renombra una sintaxis de Dropbox, se cambia solo su nombre en `comun/stata/00_rutas.do`.

## Probarlo en la computadora

Los navegadores no dejan leer los CSV si se abre un `index.html` con doble clic. Desde la carpeta del repositorio:

```
python -m http.server 8000
```

y abrir `http://localhost:8000`.

## Contador de visitas

En cada `index.html` hay un bloque comentado de GoatCounter con las instrucciones. No usa cookies y no muestra nada a quien visita el sitio.

---

# Panorama del empleo (trimestral)

Tablero sin informe en PDF. Muestra las tasas principales desde 2003, horas y pluriempleo, la tasa de empleo por grupo, la composición del empleo y la variación interanual por categoría ocupacional y formalidad. **Todo el procesamiento se hace en Stata** (este tablero no usa R).

### Archivos

```
empleo/index.html            páginas y textos fijos (metodología incluida)
empleo/config.js             nombres y orden de categorías, poblaciones y tasas
empleo/app.js                lógica y gráficos (no hace falta tocarlo)
empleo/empleo.css            colores y portada propios de este tablero
empleo/data/empleo.csv       TODOS los datos del tablero (lo escribe Stata)
empleo/data/aglomerados.csv  región y coordenadas de cada aglomerado, para el mapa (no cambia)
empleo/data/argentina.json   contorno del mapa (no cambia)

herramientas/empleo/
  stata/programas_empleo.do    cortes, nombres de categorías y cálculos
  stata/serie_historica.do     serie larga de las tasas principales desde 3T 2003 (se corre una vez)
  stata/armar_base_empleo.do   junta microdatos + serie larga + datos manuales, controla y guarda empleo/data/empleo.csv
  datos/datos_manuales.csv     tasas del informe del INDEC, antes de que salgan los microdatos
  datos/serie_tasas.csv        serie larga (la arma Stata la primera vez; después se le suma cada trimestre)
```

Los trimestres se toman solos de la base: no hay que cambiarlos en `config.js`.

### Cómo actualizar (dos momentos)

Todo se corre desde `herramientas/correr_trimestre.do`, con los 0 y 1 de la sección 2.

**Cuando sale el informe de mercado de trabajo del INDEC** (las tasas, antes que los microdatos):

1. Agregar en `herramientas/empleo/datos/datos_manuales.csv` las tasas del trimestre nuevo. Por ejemplo:
   ```
   indicador;variable;categoria;subgrupo;periodo;valor;unidad;nota
   actividad;total;Total;;2026T4;48.6;%;Informe INDEC
   empleo;total;Total;;2026T4;45.2;%;Informe INDEC
   desocupacion;total;Total;;2026T4;6.9;%;Informe INDEC
   subocupacion;total;Total;;2026T4;10.7;%;Informe INDEC
   ```
   Conviene editarlo con un editor de texto (o, en Excel, guardar como "CSV UTF-8" separado por punto y coma).
2. Correr `correr_trimestre.do` con todo en 0 salvo `ARMAR_PAGINA_EMPLEO = 1` (y `CARPETA_EMPLEO` apuntando al último trimestre con microdatos). Subir a GitHub. La portada y las tasas muestran el trimestre nuevo; el resto queda con el anterior hasta que salgan los microdatos.

**Cuando salen los microdatos:**

1. En `correr_trimestre.do`, cambiar `TRIM_ACTUAL` (por ejemplo `426` para 4T 2026) y `CARPETA_EMPLEO`, con `HACER_EMPLEO = 1` y `ARMAR_PAGINA_EMPLEO = 1`. Correrlo.
2. Stata deja `empleo_microdatos.csv` en la carpeta del trimestre, le suma las tasas a la serie larga y guarda `empleo/data/empleo.csv`. Si algo no cuadra (categorías con otro nombre, composiciones que no suman 100, datos ILUSTRATIVO, trimestres incompletos), lista todos los problemas y no toca la base de la página.
3. Subir a GitHub `empleo/data/empleo.csv` y `herramientas/empleo/datos/serie_tasas.csv`.

Si un dato está en el manual y en los microdatos, **manda el manual** (Stata avisa si difieren más que por redondeo).

**Serie larga.** La primera vez (o si cambia una definición), correr con `HACER_SERIE_LARGA = 1`: abre todas las bases desde 3T 2003, calcula solo las tasas principales con las variables originales de la EPH y guarda `serie_tasas.csv`. Al final lista los trimestres sin base, que quedan como cortes en los gráficos.

### Formato de `empleo/data/empleo.csv`

Las mismas columnas que informalidad: `indicador;variable;categoria;subgrupo;periodo;valor;unidad;nota`. `unidad` puede ser `%`, `personas` u `horas`.

| `indicador` | `variable` | `categoria` | Descripción |
|---|---|---|---|
| `actividad`, `empleo`, `desocupacion`, `subocupacion` | población: `total`, `15ymas`, `15a24`, `25a64` | `Total`, `Hombres`, `Mujeres` | Tasas principales (definiciones del INDEC). Serie larga |
| `poblacion`, `activos`, `ocupados`, `desocupados`, `subocupados` | población | sexo | Personas (solo los trimestres de microdatos) |
| `tasa_empleo` | `genero`, `edad`, `educacion`, `region`, `aglomerado`; `edad_genero` (mapa de calor: `categoria` = edad, `subgrupo` = sexo) | grupo | Ocupados sobre la población de 15 y más del grupo |
| `composicion_ocupados` | `genero`, `edad`, `educacion`, `region`, `categ_ocupacional`, `sector_economico`, `tamano_empresa`, `ocupacion_ciuo1`, `ocupacion_ciuo2`; `horas_tramo` (total y, en `subgrupo`, por sexo) | grupo | % de los ocupados de 15 y más (suma 100) |
| `ocupados` | los anteriores, `aglomerado` y `categoria_formalidad` | grupo | Personas ocupadas |
| `pluriempleo` | `pluriempleo` | `Total`, `Hombres`, `Mujeres` | % de ocupados con más de una ocupación |
| `horas_promedio`, `horas_mediana` | `horas` | `Ocupación principal`, `Ocupación secundaria`, `Total de las ocupaciones` | Horas en la semana de referencia; `subgrupo` = sexo (vacío = total) |

Los nombres de las categorías tienen que coincidir en tres lugares del repositorio: `herramientas/empleo/stata/programas_empleo.do` (etiquetas), la lista de control de `herramientas/empleo/stata/armar_base_empleo.do` y `empleo/config.js`. Stata avisa si aparece un nombre que no está en su lista.

### Definiciones que conviene recordar

- **Subocupación:** se usa `INTENSI == 1` (horas de todas las ocupaciones, demandantes y no demandantes), para coincidir con el INDEC.
- **Horas:** solo horas positivas; la ocupación secundaria, entre quienes la tienen; el total suma principal y secundaria. Los tramos (menos de 15, 15 a 34, 35 a 45 y más de 45) usan el total.
- **Pluriempleo:** `PP03C == 2` sobre los ocupados que respondieron.
- **Tasa de empleo por grupo vs. composición:** la tasa dice qué parte de un grupo trabaja (por ejemplo, de las mujeres); la composición, qué parte de quienes trabajan pertenece a ese grupo.
- **Variación por formalidad:** `einformal` (definición INDEC, desde 4T 2023). Los TFSR van con los independientes informales. Solo interanual.
- **Ocupación:** CNO convertido a CIUO-08 con `CONVERSOR_CNO-ISCO.do`.
- **Portada:** usa la población de 15 años y más (se cambia en `portada` dentro de `empleo/config.js`).

### Datos ilustrativos

Mientras `empleo/data/empleo.csv` tenga filas con `ILUSTRATIVO` en `nota`, el tablero muestra un aviso arriba de todo. `armar_base_empleo.do` no guarda la base mientras quede alguna, así que la primera corrida con datos reales las reemplaza.

---

# Empleo formal (mensual)

## Cómo actualizar cada mes

1. Copiar los Excel del mes en una carpeta (por ejemplo `entrada/`): `SIPA_ordenado_*.xlsx`, `Indice_de_Salarios_*.xlsx`, `Salario_mínimo_*.xlsx` y `Gráficos_resumen_*.xlsx`.
2. Correr el script (necesita Python con `openpyxl`: `pip install openpyxl`):
   ```
   python herramientas/armar_base_formal.py entrada formal/data
   ```
   Al terminar muestra el rango de meses de cada serie: conviene mirarlo para confirmar que llegó el mes nuevo.
3. En `formal/config.js`, actualizar `informe.edicion`, `informe.pdf` y, si corresponde, los meses `preliminares`.
4. Subir los cambios a GitHub (con GitHub Desktop: commit y push).

El script busca las hojas por nombre (`T.2.2`, `A.2.2`, `A.5.2`, `A.4`, `Hoja1`, `Empleo, EMAE Mensual`) y las columnas por su encabezado. Si se cambia el nombre de una hoja o de un encabezado, el script avisa cuál no encontró.

## Formato de `formal/data/formal.csv`

Formato largo, separado por punto y coma, decimales con punto. Una fila por dato.

| Columna | Qué contiene | Ejemplo |
|---|---|---|
| `indicador` | `empleo`, `remuneracion`, `indice_salarios_real`, `smvm`, `actividad` | `empleo` |
| `serie` | `modalidad`, `rama`, `provincia`, `sipa`, `indec`, `smvm`, `emae` | `rama` |
| `categoria` | Grupo dentro de la serie | `Industria` |
| `periodo` | Mes, formato AAAA-MM | `2026-08` |
| `valor` | Número | `1099.773` |
| `unidad` | `miles`, `pesos`, `pesos de <mes>`, `índice ...` | `miles` |
| `nota` | Aclaración opcional | |

## Qué se puede ajustar en `formal/config.js`

- `base_defecto`: mes base de las comparaciones (hoy noviembre de 2023). Quien visita lo puede cambiar.
- `preliminares`: meses que se marcan como preliminares.
- `modalidades`, `independientes` y `ramas`: nombres e íconos.

---

# Informalidad (trimestral)

Tablero interactivo que acompaña el informe trimestral *Panorama del empleo informal y la pobreza laboral* de EDIL (IIEP UBA-CONICET). Es un sitio estático: no necesita servidor ni base de datos, y se publica gratis con GitHub Pages.

### Archivos

```
informalidad/index.html              páginas y textos fijos
informalidad/config.js               lo que se edita cada trimestre (períodos, PDF, nombres de categorías)
informalidad/app.js                  lógica y gráficos (no hace falta tocarlo)
informalidad/data/informalidad.csv   TODOS los datos del tablero
informalidad/data/transiciones.csv   matriz de transiciones laborales (se carga a mano)
informalidad/data/aglomerados.csv    región y coordenadas de cada aglomerado (no cambia)
informalidad/data/argentina.json     contorno del mapa de aglomerados (no cambia)
informalidad/data/america_latina.json  contorno de América Latina (no cambia)
```

### Cómo actualizar cada trimestre

Los datos salen de Stata y R, desde `herramientas/informalidad/`:

```
herramientas/informalidad/
  stata/programas_informalidad.do    cortes, nombres de categorías y cálculos (lo usa herramientas/correr_trimestre.do)
  datos/datos_manuales.csv           lo que no sale de los microdatos del trimestre (ver abajo)
  R/00_config.R                      rutas, nombres de categorías y colores
  R/01_armar_base.R                  junta Stata + manual, controla y guarda informalidad/data/informalidad.csv
  R/02_graficos.R                    gráficos del informe (JPG y PNG, 9,03 cm, Poppins)
  R/03_cuadro_variacion.R            cuadro de variación interanual (Excel)
  R/correr_todo.R                    corre los tres scripts de R
```

1. **Stata.** En `herramientas/correr_trimestre.do`, cambiar `TRIM_ACTUAL` (por ejemplo `226` para 2T 2026) y `CARPETA_INFORMALIDAD`, con `HACER_INFORMALIDAD = 1` (y `HACER_EMPLEO = 1` si se procesa el mismo trimestre para los dos tableros). Deja `informalidad_microdatos.csv` en la carpeta del informe. Reemplaza al viejo `informe_informalidad.do`.
2. **Datos manuales.** En `datos/datos_manuales.csv`, agregar las filas nuevas de lo que no sale de los microdatos del trimestre: la serie trimestral de categoría ocupacional (incidencia, informales, ocupados, composición), los datos del último trimestre publicado por INDEC (incidencia por categoría, composición del empleo, variación de informales, tasa de empleo), la brecha salarial y la comparación con América Latina. Si un dato está en las dos bases, **manda el manual** (R avisa cuáles se superponen y si alguno difiere más que por redondeo).
3. **R.** En `R/00_config.R`, cambiar `carpeta_informe`. Abrir `R/correr_todo.R` en RStudio y correrlo entero. Si algo no cuadra (categorías con otro nombre, composiciones que no suman 100, datos ILUSTRATIVO, trimestres incompletos), se detiene y lista todos los problemas sin tocar la base de la página. Si está todo bien, guarda la base de la página y deja los gráficos y el cuadro en `salidas_R/` dentro de la carpeta del informe.
4. **Página.** En `informalidad/config.js`, actualizar `informe.edicion`, `informe.pdf` y los `periodos`. Subir los cambios a GitHub. El sitio se actualiza solo en uno o dos minutos.

### Transiciones laborales

La sección "Transiciones" lee `informalidad/data/transiciones.csv`, que se edita a mano (no pasa por Stata ni por R). Es la matriz tal como sale del cálculo, con una fila por situación de origen y dos columnas adelante con los trimestres que se comparan:

```
periodo_inicial;periodo_final;origen;Asal_formal;Asal_informal;Indep_formal;Indep_informal;Inactivo;Desocupado;Total
2025T2;2026T2;Asal_formal;85.4;5.4;0.6;2.5;3.6;2.6;100.0
2025T2;2026T2;Asal_informal;12.5;53.2;0.8;13.4;14.0;6.0;100.0
...
```

- Cada fila son los porcentajes de **destino** de quienes estaban en `origen` al comienzo; suma 100. La columna `Total` es opcional (la página no la usa).
- Acepta punto o coma decimal (`85.4` o `85,4`), así se puede pegar la matriz como sale.
- Los trimestres van con la T: `2025T2`.
- Para un período nuevo, **agregar** seis filas con los nuevos `periodo_inicial` y `periodo_final` (no hace falta borrar las anteriores). La página muestra el más reciente y, si hay más de uno, aparece un selector de período.
- Los nombres de los estados (`Asal_formal`, etc.) tienen que coincidir con `transiciones.estados` en `informalidad/config.js`. Ahí también se cambian los nombres que se ven, el orden de la matriz, la situación que se muestra al entrar (`origen_inicial`) y una aclaración sobre la muestra (`nota`, por ejemplo el rango de edad).

### Formato de la base `informalidad/data/informalidad.csv`

Formato largo, separado por punto y coma, decimales con punto, codificación UTF-8. Una fila por dato.

| Columna | Qué contiene | Ejemplo |
|---|---|---|
| `indicador` | Qué se mide (ver lista) | `incidencia` |
| `variable` | Corte | `edad` |
| `categoria` | Grupo dentro del corte | `Entre 16 y 24 años` |
| `subgrupo` | Segundo corte, para cruces (vacío si no hay) | `Mujeres` |
| `periodo` | Trimestre, formato AAAAT# | `2026T1` |
| `valor` | Número, sin símbolo de % | `68.87` |
| `unidad` | `%` o `personas` | `%` |
| `nota` | Aclaración opcional que se muestra en el tablero | `Dato de 4T 2025` |

### Indicadores

| `indicador` | Descripción | Cortes que usa el tablero |
|---|---|---|
| `incidencia` | Tasa de informalidad (% de informales en el grupo) | todos, `aglomerado`, `pais`; serie trimestral en `categ_ocupacional` (Total y Asalariado) |
| `composicion_informales` | Peso del grupo en el total de informales (suma 100) | todos los cortes |
| `informales` | Personas ocupadas informales | todos los cortes; `categ_ocupacional/Total` por trimestre |
| `ocupados` | Personas ocupadas | todos los cortes (define el tamaño de los círculos del mapa) |
| `variacion_informales` | Variación interanual de personas informales | `categ_ocupacional` |
| `composicion_empleo` | Composición del empleo total, formal e informal (`subgrupo`) | `categ_ocupacional` |
| `tasa_empleo` | Tasa de empleo | `total` |
| `trabajadores_hogares_pobres` | % de ocupados en hogares pobres | `formalidad` (Total, Formal, Informal) |
| `intensidad_pobreza` | Distribución según líneas de pobreza (`subgrupo` = Formal / Informal) | `tramo_linea_pobreza` |
| `brecha_salarial` | Brecha salarial de la informalidad (%) | `total` |

### Valores de `variable` y `categoria`

Los nombres de las categorías tienen que coincidir exactamente en tres lugares: `stata/programas_informalidad.do` (etiquetas), `R/00_config.R` (`categorias`) e `informalidad/config.js` (`orden`). Si cambia una, hay que cambiarla en los tres; R avisa si Stata manda un nombre que no está en su lista.

- `categ_ocupacional`: Total, Asalariado, Cuenta propia, Patrón, Independientes, Trabajador familiar sin remuneración
- `genero`: Mujeres, Hombres
- `edad`: Entre 16 y 24 años, Entre 25 y 44 años, Entre 45 y 64 años, 65 años y más
- `educacion`: Hasta secundario incompleto, Secundario completo/Universitario incompleto, Universitario completo
- `region`: GBA, Pampeana, NOA, NEA, Cuyo, Patagonia
- `sector_economico`: Industria, Construcción, Comercio, Transporte y comunicaciones, Servicios financ. y prof., Servicios personales, Serv. Doméstico, Sector público, Otros
- `tamano_empresa`: Hasta 5 trabajadores, Entre 6 y 40 trabajadores, Más de 40 trabajadores
- `quintil_ingreso`: Quintil 1 a Quintil 5
- `aglomerado`: los 32 nombres de `data/aglomerados.csv`
- `pais`: nombre del país

### Cruces (mapa de calor)

Los cruces usan la misma base: `variable` = nombre del cruce, `categoria` = fila, `subgrupo` = columna. Por ejemplo, educación por sexo:

```
incidencia;educacion_genero;Universitario completo;Mujeres;2026T1;17.79;%;
informales;educacion_genero;Universitario completo;Mujeres;2026T1;331593;personas;
```

Cruces incluidos: `edad_genero`, `educacion_genero`, `educacion_tamano`, `educacion_region`. Para sumar uno nuevo: una línea `calcular` en `exportar_trimestre` (Stata), una entrada en `cruces` en `R/00_config.R` y otra en `cruces` dentro de `informalidad/config.js`.

### Datos provisorios ilustrativos

Si alguna fila tiene la palabra `ILUSTRATIVO` en la columna `nota`, el tablero muestra una etiqueta amarilla de "Dato provisorio ilustrativo". `R/01_armar_base.R` no guarda la base mientras quede alguna.

### Qué se puede ajustar en `informalidad/config.js`

- `dimensiones`: cortos, orden de las categorías, nombres abreviados, íconos y notas al pie.
- `composicion_inicio`: qué cortes aparecen en "Quiénes son las personas informales".
- `cruces`: los cruces del mapa de calor.

Los íconos son de Phosphor Icons (licencia MIT) y están dentro de `index.html`. Para cambiar uno, alcanza con cambiar el nombre en `iconos` por otro de la lista que ya está en el archivo (por ejemplo `industria`, `comercio`, `asal`).