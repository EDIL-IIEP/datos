/* Configuración del tablero "Panorama del empleo".
   Los nombres de categorías tienen que coincidir EXACTO con los de la base
   (Stata: herramientas/empleo/stata/programas_empleo.do; R: herramientas/empleo/R/00_config.R).
   Los trimestres se toman solos de la base: no hace falta cambiarlos acá. */
window.EDIL_EMPLEO = {
  informe: {
    titulo: "Panorama del empleo",
    fuente: "EDIL en base a EPH-INDEC"
  },

  // Poblaciones de las tasas principales
  poblaciones: [
    { id: "total", frase: "la población total",  nombre: "Población total (como publica el INDEC)", corto: "Población total" },
    { id: "15ymas", frase: "la población de 15 años y más", nombre: "Población de 15 años y más", corto: "15 años y más" },
    { id: "15a24", frase: "los jóvenes de 15 a 24 años",  nombre: "Jóvenes de 15 a 24 años", corto: "15 a 24 años" },
    { id: "25a64", frase: "los adultos de 25 a 64 años",  nombre: "Adultos de 25 a 64 años", corto: "25 a 64 años" }
  ],

  // Población de la portada (el logo hecho con datos)
  portada: "15ymas",

  tasas: [
    { id: "actividad",    nombre: "Actividad",    largo: "Tasa de actividad",    def: "personas activas (ocupadas y desocupadas) sobre la población" },
    { id: "empleo",       nombre: "Empleo",       largo: "Tasa de empleo",       def: "personas ocupadas sobre la población" },
    { id: "desocupacion", nombre: "Desocupación", largo: "Tasa de desocupación", def: "personas desocupadas sobre las activas" },
    { id: "subocupacion", nombre: "Subocupación", largo: "Tasa de subocupación", def: "personas subocupadas sobre las activas" }
  ],

  // Tasa de empleo por grupo (ocupados sobre la población de 15 y más del grupo)
  grupos: [
    { id: "genero", nombre: "Sexo", orden: ["Mujeres", "Hombres"], iconos: { Mujeres: "mujer", Hombres: "hombre" } },
    { id: "edad", nombre: "Edad", orden: ["15 a 24 años", "25 a 44 años", "45 a 64 años", "65 años y más"],
      iconos: { "15 a 24 años": "t1", "25 a 44 años": "t2", "45 a 64 años": "t3", "65 años y más": "t3" } },
    { id: "educacion", nombre: "Nivel educativo",
      orden: ["Hasta secundario incompleto", "Secundario completo/Universitario incompleto", "Universitario completo"],
      cortos: { "Secundario completo/Universitario incompleto": "Secundario completo o universitario incompleto" } },
    { id: "region", nombre: "Región", orden: ["GBA", "NOA", "NEA", "Cuyo", "Pampeana", "Patagonia"],
      cortos: { GBA: "Gran Buenos Aires" } },
    { id: "aglomerado", nombre: "Aglomerado", orden: null }  // null: orden alfabético
  ],

  // Composición del empleo
  // ordinal: true = se respeta el orden (si no, de mayor a menor). grupo: cómo aparece en el selector
  composicion: [
    { id: "genero", grupo: "personas", nombre: "Sexo", ordinal: true, orden: ["Mujeres", "Hombres"] },
    { id: "edad", grupo: "personas", nombre: "Edad", ordinal: true, orden: ["15 a 24 años", "25 a 44 años", "45 a 64 años", "65 años y más"] },
    { id: "educacion", grupo: "personas", nombre: "Nivel educativo", ordinal: true,
      orden: ["Hasta secundario incompleto", "Secundario completo/Universitario incompleto", "Universitario completo"],
      cortos: { "Secundario completo/Universitario incompleto": "Secundario completo o universitario incompleto" } },
    { id: "region", grupo: "personas", nombre: "Región", orden: ["GBA", "NOA", "NEA", "Cuyo", "Pampeana", "Patagonia"], cortos: { GBA: "Gran Buenos Aires" } },
    { id: "categ_ocupacional", grupo: "puestos", nombre: "Categoría ocupacional",
      orden: ["Asalariado", "Cuenta propia", "Patrón", "Trabajador familiar sin remuneración"],
      cortos: { Asalariado: "Asalariados", Patrón: "Patrones", "Trabajador familiar sin remuneración": "Trabajadores familiares sin remuneración" } },
    { id: "sector_economico", grupo: "puestos", nombre: "Rama de actividad",
      orden: ["Industria", "Construcción", "Comercio", "Transporte y comunicaciones", "Servicios financ. y prof.",
              "Servicios personales", "Serv. Doméstico", "Sector público", "Otros"],
      cortos: { "Servicios financ. y prof.": "Servicios financieros y profesionales", "Serv. Doméstico": "Servicio doméstico" },
      iconos: { Industria: "industria", Construcción: "construccion", Comercio: "comercio", "Transporte y comunicaciones": "transporte",
                "Servicios financ. y prof.": "financieros", "Servicios personales": "personales", "Serv. Doméstico": "domestico",
                "Sector público": "publico", Otros: "otros" } },
    { id: "tamano_empresa", grupo: "puestos", nombre: "Tamaño del establecimiento", ordinal: true,
      orden: ["Hasta 5 trabajadores", "Entre 6 y 40 trabajadores", "Más de 40 trabajadores"] },
    { id: "ocupacion_ciuo1", grupo: "puestos", nombre: "Ocupación", detalle: "ocupacion_ciuo2",
      orden: ["Directores y gerentes", "Profesionales científicos e intelectuales", "Técnicos y profesionales de nivel medio",
              "Personal de apoyo administrativo", "Trabajadores de los servicios y vendedores",
              "Agricultores y trabajadores agropecuarios calificados", "Oficiales, operarios y artesanos",
              "Operadores de instalaciones y máquinas", "Ocupaciones elementales", "Ocupaciones militares", "Sin información"] },
    // Las ocupaciones a 2 dígitos se agrupan bajo su gran grupo (según el orden de la base)
    { id: "ocupacion_ciuo2", oculto: true, nombre: "Ocupación (2 dígitos)", subgrupos: {
        "Directores y gerentes": ["Directores ejecutivos, administración pública y legisladores", "Directores administradores y comerciales",
          "Directores y gerentes de producción y operaciones", "Gerentes de hoteles, restaurantes, comercios y otros servicios"],
        "Profesionales científicos e intelectuales": ["Profesionales de las ciencias y de la ingeniería", "Profesionales de la salud",
          "Profesionales de la enseñanza", "Especialistas en organización de la administración pública y de empresas",
          "Profesionales de tecnología de la información y las comunicaciones", "Profesionales en derecho, ciencias sociales y culturales"],
        "Técnicos y profesionales de nivel medio": ["Profesionales de las ciencias y la ingeniería de nivel medio", "Profesionales de nivel medio de la salud",
          "Profesionales de nivel medio en operaciones financieras y administrativas", "Profesionales de nivel medio de servicios jurídicos, sociales y culturales",
          "Técnicos de la tecnología de la información y las comunicaciones"],
        "Personal de apoyo administrativo": ["Oficinistas", "Empleados en trato directo con el público",
          "Empleados contables y encargados del registro de materiales", "Otro personal de apoyo administrativo"],
        "Trabajadores de los servicios y vendedores": ["Trabajadores de los servicios personales", "Vendedores",
          "Trabajadores de los cuidados personales", "Personal de los servicios de protección"],
        "Agricultores y trabajadores agropecuarios calificados": ["Agricultores y trabajadores agropecuarios calificados",
          "Trabajadores forestales calificados, pescadores y cazadores", "Trabajadores agropecuarios, pescadores y recolectores de subsistencia"],
        "Oficiales, operarios y artesanos": ["Oficiales y operarios de la construcción, excepto electricistas",
          "Oficiales y operarios de la metalurgia y la construcción mecánica", "Artesanos y operarios de las artes gráficas",
          "Trabajadores especializados en electricidad y electrotecnología", "Operarios de alimentos, confección, ebanistería y otros oficios"],
        "Operadores de instalaciones y máquinas": ["Operadores de instalaciones fijas y máquinas", "Ensambladores",
          "Conductores de vehículos y operadores de equipos pesados móviles"],
        "Ocupaciones elementales": ["Limpiadores y asistentes", "Peones agropecuarios, pesqueros y forestales",
          "Peones de la minería, la construcción, la industria y el transporte", "Ayudantes de preparación de alimentos",
          "Vendedores ambulantes de servicios y afines", "Recolectores de desechos y otras ocupaciones elementales"],
        "Ocupaciones militares": ["Oficiales de las fuerzas armadas", "Suboficiales de las fuerzas armadas", "Otros miembros de las fuerzas armadas"],
        "Sin información": ["Sin información"]
      } }
  ],

  // Variación del empleo: categoría ocupacional cruzada con informalidad
  variacion: {
    orden: ["Asalariados formales", "Asalariados informales", "Independientes formales", "Independientes informales", "Sin información"],
    iconos: { "Asalariados formales": "asal", "Asalariados informales": "asal", "Independientes formales": "cp", "Independientes informales": "cp", "Sin información": "otros" }
  },

  horas: ["Ocupación principal", "Ocupación secundaria", "Total de las ocupaciones"],
  horas_tramos: ["Menos de 15 horas", "15 a 34 horas", "35 a 45 horas", "Más de 45 horas"]
};
