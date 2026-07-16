# ============================================================
# ANÁLISIS Y GRÁFICAS COMPARATIVAS
# ============================================================
#
# Compara:
#
# 1. Escenario oficial cbopt.
# 2. Escenario modificado con:
#    - trayectoria propia de miuup;
#    - restricción TATM <= 2.6 °C.
#
# Salidas:
#
# - Tabla de indicadores comparativos.
# - Tabla de resultados para 2100.
# - Gráfica de temperatura atmosférica.
# - Gráfica de emisiones de CO₂.
# - Gráfica de precio del carbono.
# - Gráfica de trayectoria de miuup.
# - Resumen automático en Markdown.
#
# ============================================================


# %% 1. Dependencias

# Configuración para ejecutar y guardar figuras en
# terminales o automatizaciones sin interfaz gráfica.
if !isinteractive() && !haskey(ENV, "GKSwstype")
    ENV["GKSwstype"] = "100"
end

using CSV
using DataFrames
using Plots
using Plots.PlotMeasures
using PrettyTables

# %% 2. Rutas del proyecto

const RAIZ_PROYECTO = normpath(
    joinpath(@__DIR__, "..")
)

const DIRECTORIO_TABLAS = joinpath(
    RAIZ_PROYECTO,
    "outputs",
    "tables",
)

const DIRECTORIO_FIGURAS = joinpath(
    RAIZ_PROYECTO,
    "outputs",
    "figures",
)

const DIRECTORIO_DOCUMENTACION = joinpath(
    RAIZ_PROYECTO,
    "docs",
)

const RUTA_SERIES = joinpath(
    DIRECTORIO_TABLAS,
    "02_series_escenarios.csv",
)

const RUTA_MIUUP = joinpath(
    DIRECTORIO_TABLAS,
    "02_trayectorias_miuup.csv",
)

mkpath(DIRECTORIO_TABLAS)
mkpath(DIRECTORIO_FIGURAS)
mkpath(DIRECTORIO_DOCUMENTACION)

@assert isfile(RUTA_SERIES) """
No se encontró:

$(RUTA_SERIES)

Primero debe ejecutarse src/02_ejecutar_escenarios.jl.
"""

@assert isfile(RUTA_MIUUP) """
No se encontró:

$(RUTA_MIUUP)

Primero debe ejecutarse src/02_ejecutar_escenarios.jl.
"""


# %% 3. Configuración

const CODIGO_REFERENCIA = "cbopt"

const CODIGO_MODIFICADO =
    "miuup_personalizado_t26"

const NOMBRE_REFERENCIA =
    "Referencia: cbopt"

const NOMBRE_MODIFICADO =
    "Modificada: miuup + límite 2.6 °C"

const LIMITE_TEMPERATURA_C = 2.6

const ANIO_FINAL_TEMPERATURA = 2200
const ANIO_FINAL_EMISIONES = 2200
const ANIO_FINAL_PRECIO = 2150
const ANIO_FINAL_MIUUP = 2150


println("="^72)
println("ANÁLISIS Y GRÁFICAS COMPARATIVAS")
println("="^72)

println("\nProyecto:")
println(RAIZ_PROYECTO)


# %% 4. Funciones auxiliares

"""
    mostrar_si_interactivo(grafica)

Muestra una gráfica únicamente cuando Julia está ejecutándose
en una sesión interactiva.

En ejecuciones automatizadas la figura se guarda en disco,
pero no se intenta abrir una ventana gráfica.
"""
function mostrar_si_interactivo(
    grafica,
)::Nothing

    if isinteractive()
        display(grafica)
    end

    return nothing
end

"""
    valor_en_anio(tabla, columna, anio)

Obtiene el valor de una columna en un año determinado.
"""
function valor_en_anio(
    tabla::DataFrame,
    columna::Symbol,
    anio::Integer,
)

    indice = findfirst(
        ==(anio),
        tabla.anio,
    )

    if indice === nothing
        error(
            "No se encontró el año $(anio)."
        )
    end

    return tabla[indice, columna]
end


"""
    primer_anio_cumple(tabla, columna, condicion)

Devuelve el primer año en el que una columna satisface
una condición. Si nunca ocurre, devuelve missing.
"""
function primer_anio_cumple(
    tabla::DataFrame,
    columna::Symbol,
    condicion::Function,
)

    indice = findfirst(
        condicion,
        tabla[!, columna],
    )

    return if indice === nothing
        missing
    else
        tabla.anio[indice]
    end
end


"""
    maximo_con_anio(tabla, columna)

Devuelve el máximo de una serie y el año en que ocurre.
"""
function maximo_con_anio(
    tabla::DataFrame,
    columna::Symbol,
)

    valores = tabla[!, columna]
    indice = argmax(valores)

    return (
        valor = valores[indice],
        anio = tabla.anio[indice],
    )
end


"""
    normalizar_ceros!(tabla, columnas; tolerancia=1e-8)

Sustituye valores numéricos muy próximos a cero por 0.0,
evitando representaciones como -0.0.
"""
function normalizar_ceros!(
    tabla::DataFrame,
    columnas::Vector{Symbol};
    tolerancia::Real = 1e-8,
)::DataFrame

    for columna in columnas

        tabla[!, columna] = [
            abs(valor) < tolerancia ?
            0.0 :
            valor
            for valor in tabla[!, columna]
        ]
    end

    return tabla
end


"""
    porcentaje_cambio(referencia, modificado)

Calcula el cambio porcentual respecto a la referencia.
"""
function porcentaje_cambio(
    referencia::Real,
    modificado::Real,
)

    if iszero(referencia)
        return missing
    end

    return (
        100 *
        (modificado - referencia) /
        abs(referencia)
    )
end


# %% 5. Cargar resultados de la fase 02

tabla_series = CSV.read(
    RUTA_SERIES,
    DataFrame,
)

tabla_miuup = CSV.read(
    RUTA_MIUUP,
    DataFrame,
)

columnas_requeridas = [
    :codigo,
    :escenario,
    :anio,
    :limite_mitigacion_miuup,
    :mitigacion_optima_porcentaje,
    :emisiones_co2_gtco2_anio,
    :temperatura_atmosferica_c,
    :concentracion_co2_ppm,
    :precio_carbono_2019usd_tco2,
    :costo_social_carbono_2019usd_tco2,
    :producto_bruto_billones_2019usd,
    :producto_final_billones_2019usd,
    :consumo_billones_2019usd,
    :danos_billones_2019usd,
    :danos_porcentaje,
    :costo_abatimiento_billones_2019usd,
    :emisiones_acumuladas_gtc,
]

for columna in columnas_requeridas
    @assert columna in propertynames(tabla_series) """
    Falta la columna $(columna) en 02_series_escenarios.csv.
    """
end

referencia = tabla_series[
    tabla_series.codigo .==
    CODIGO_REFERENCIA,
    :,
]

modificado = tabla_series[
    tabla_series.codigo .==
    CODIGO_MODIFICADO,
    :,
]

sort!(referencia, :anio)
sort!(modificado, :anio)

@assert nrow(referencia) == 81
@assert nrow(modificado) == 81
@assert referencia.anio == modificado.anio

normalizar_ceros!(
    referencia,
    [
        :emisiones_co2_gtco2_anio,
        :mitigacion_optima_porcentaje,
    ],
)

normalizar_ceros!(
    modificado,
    [
        :emisiones_co2_gtco2_anio,
        :mitigacion_optima_porcentaje,
    ],
)

println("\nSeries cargadas correctamente:")

println(
    "  Referencia: ",
    nrow(referencia),
    " periodos",
)

println(
    "  Modificada: ",
    nrow(modificado),
    " periodos",
)


# %% 6. Calcular hitos principales

temperatura_maxima_referencia =
    maximo_con_anio(
        referencia,
        :temperatura_atmosferica_c,
    )

temperatura_maxima_modificada =
    maximo_con_anio(
        modificado,
        :temperatura_atmosferica_c,
    )

concentracion_maxima_referencia =
    maximo_con_anio(
        referencia,
        :concentracion_co2_ppm,
    )

concentracion_maxima_modificada =
    maximo_con_anio(
        modificado,
        :concentracion_co2_ppm,
    )

anio_cero_referencia =
    primer_anio_cumple(
        referencia,
        :emisiones_co2_gtco2_anio,
        x -> x <= 1e-6,
    )

anio_cero_modificado =
    primer_anio_cumple(
        modificado,
        :emisiones_co2_gtco2_anio,
        x -> x <= 1e-6,
    )

anio_mitigacion_total_referencia =
    primer_anio_cumple(
        referencia,
        :mitigacion_optima_porcentaje,
        x -> x >= 99.9,
    )

anio_mitigacion_total_modificada =
    primer_anio_cumple(
        modificado,
        :mitigacion_optima_porcentaje,
        x -> x >= 99.9,
    )

@assert (
    temperatura_maxima_modificada.valor <=
    LIMITE_TEMPERATURA_C + 1e-5
)


# %% 7. Crear tabla de hitos

tabla_hitos = DataFrame(
    codigo = [
        CODIGO_REFERENCIA,
        CODIGO_MODIFICADO,
    ],

    escenario = [
        NOMBRE_REFERENCIA,
        NOMBRE_MODIFICADO,
    ],

    temperatura_maxima_c = [
        temperatura_maxima_referencia.valor,
        temperatura_maxima_modificada.valor,
    ],

    anio_temperatura_maxima = [
        temperatura_maxima_referencia.anio,
        temperatura_maxima_modificada.anio,
    ],

    concentracion_maxima_ppm = [
        concentracion_maxima_referencia.valor,
        concentracion_maxima_modificada.valor,
    ],

    anio_concentracion_maxima = [
        concentracion_maxima_referencia.anio,
        concentracion_maxima_modificada.anio,
    ],

    primer_anio_emisiones_no_positivas = [
        anio_cero_referencia,
        anio_cero_modificado,
    ],

    primer_anio_mitigacion_total = [
        anio_mitigacion_total_referencia,
        anio_mitigacion_total_modificada,
    ],
)

ruta_hitos = joinpath(
    DIRECTORIO_TABLAS,
    "03_hitos_comparativos.csv",
)

CSV.write(
    ruta_hitos,
    tabla_hitos,
)

println("\nHITOS COMPARATIVOS")
println("-"^72)

pretty_table(
    tabla_hitos;
    formatters = [
        fmt__printf("%.3f", [3]),
        fmt__printf("%.2f", [5]),
    ],
)


# %% 8. Resultados para 2100

anio_comparacion = 2100

indicadores_2100 = [
    (
        indicador = "Emisiones de CO₂",
        unidad = "GtCO₂/año",
        referencia = valor_en_anio(
            referencia,
            :emisiones_co2_gtco2_anio,
            anio_comparacion,
        ),
        modificado = valor_en_anio(
            modificado,
            :emisiones_co2_gtco2_anio,
            anio_comparacion,
        ),
    ),

    (
        indicador = "Mitigación óptima",
        unidad = "%",
        referencia = valor_en_anio(
            referencia,
            :mitigacion_optima_porcentaje,
            anio_comparacion,
        ),
        modificado = valor_en_anio(
            modificado,
            :mitigacion_optima_porcentaje,
            anio_comparacion,
        ),
    ),

    (
        indicador = "Temperatura atmosférica",
        unidad = "°C",
        referencia = valor_en_anio(
            referencia,
            :temperatura_atmosferica_c,
            anio_comparacion,
        ),
        modificado = valor_en_anio(
            modificado,
            :temperatura_atmosferica_c,
            anio_comparacion,
        ),
    ),

    (
        indicador = "Concentración de CO₂",
        unidad = "ppm",
        referencia = valor_en_anio(
            referencia,
            :concentracion_co2_ppm,
            anio_comparacion,
        ),
        modificado = valor_en_anio(
            modificado,
            :concentracion_co2_ppm,
            anio_comparacion,
        ),
    ),

    (
        indicador = "Precio del carbono",
        unidad = "USD 2019/tCO₂",
        referencia = valor_en_anio(
            referencia,
            :precio_carbono_2019usd_tco2,
            anio_comparacion,
        ),
        modificado = valor_en_anio(
            modificado,
            :precio_carbono_2019usd_tco2,
            anio_comparacion,
        ),
    ),

    (
        indicador = "Daños económicos",
        unidad = "billones USD 2019",
        referencia = valor_en_anio(
            referencia,
            :danos_billones_2019usd,
            anio_comparacion,
        ),
        modificado = valor_en_anio(
            modificado,
            :danos_billones_2019usd,
            anio_comparacion,
        ),
    ),

    (
        indicador = "Consumo",
        unidad = "billones USD 2019",
        referencia = valor_en_anio(
            referencia,
            :consumo_billones_2019usd,
            anio_comparacion,
        ),
        modificado = valor_en_anio(
            modificado,
            :consumo_billones_2019usd,
            anio_comparacion,
        ),
    ),
]

tabla_2100 = DataFrame(
    indicador = [
        fila.indicador
        for fila in indicadores_2100
    ],

    unidad = [
        fila.unidad
        for fila in indicadores_2100
    ],

    referencia = [
        fila.referencia
        for fila in indicadores_2100
    ],

    modificado = [
        fila.modificado
        for fila in indicadores_2100
    ],
)

tabla_2100.diferencia =
    tabla_2100.modificado .-
    tabla_2100.referencia

tabla_2100.cambio_porcentual = [
    porcentaje_cambio(
        fila.referencia,
        fila.modificado,
    )
    for fila in indicadores_2100
]

ruta_2100 = joinpath(
    DIRECTORIO_TABLAS,
    "03_comparacion_2100.csv",
)

CSV.write(
    ruta_2100,
    tabla_2100,
)

println("\nCOMPARACIÓN PARA 2100")
println("-"^72)

pretty_table(
    tabla_2100;
    formatters = [
        fmt__printf(
            "%.3f",
            [
                3,
                4,
                5,
                6,
            ],
        ),
    ],
)


# %% 9. Preparar subconjuntos para gráficas

temperatura_referencia = referencia[
    referencia.anio .<=
    ANIO_FINAL_TEMPERATURA,
    :,
]

temperatura_modificada = modificado[
    modificado.anio .<=
    ANIO_FINAL_TEMPERATURA,
    :,
]

emisiones_referencia = referencia[
    referencia.anio .<=
    ANIO_FINAL_EMISIONES,
    :,
]

emisiones_modificadas = modificado[
    modificado.anio .<=
    ANIO_FINAL_EMISIONES,
    :,
]

precio_referencia = referencia[
    referencia.anio .<=
    ANIO_FINAL_PRECIO,
    :,
]

precio_modificado = modificado[
    modificado.anio .<=
    ANIO_FINAL_PRECIO,
    :,
]


# %% 10. Configuración general de gráficas

gr()

default(
    fontfamily = "sans-serif",
    linewidth = 2.4,
    framestyle = :box,
    grid = true,
    legend = :topleft,

    # Tamaño general del lienzo.
    size = (1250, 780),
    dpi = 300,

    # Márgenes para evitar cortes al guardar las figuras.
    left_margin = 18mm,
    right_margin = 14mm,
    top_margin = 10mm,
    bottom_margin = 14mm,

    # Tamaños tipográficos consistentes.
    titlefontsize = 16,
    guidefontsize = 12,
    tickfontsize = 10,
    legendfontsize = 9,
)


# %% 11. Gráfica de temperatura atmosférica

begin

    ruta_temperatura = joinpath(
        DIRECTORIO_FIGURAS,
        "03_temperatura_atmosferica.png",
    )

    grafica_temperatura = plot(
        temperatura_referencia.anio,
        temperatura_referencia.temperatura_atmosferica_c;

        label = NOMBRE_REFERENCIA,
        xlabel = "Año",
        ylabel = "Cambio de temperatura (°C)",
        title = "Temperatura atmosférica",
        xlims = (
            2020,
            ANIO_FINAL_TEMPERATURA,
        ),
        legend = :topright,
    )

    plot!(
        grafica_temperatura,
        temperatura_modificada.anio,
        temperatura_modificada.temperatura_atmosferica_c;

        label = NOMBRE_MODIFICADO,
        linestyle = :dash,
        linewidth = 2.8,
    )

    hline!(
        grafica_temperatura,
        [LIMITE_TEMPERATURA_C];

        label = "Restricción: 2.6 °C",
        linestyle = :dot,
        linewidth = 2,
    )

    savefig(
        grafica_temperatura,
        ruta_temperatura,
    )

    @assert isfile(ruta_temperatura)

    mostrar_si_interactivo(
        grafica_temperatura
    )

    println(
        "Gráfica guardada en: ",
        ruta_temperatura,
    )

end


# %% 12. Gráfica de emisiones de CO₂

begin

    ruta_emisiones = joinpath(
        DIRECTORIO_FIGURAS,
        "03_emisiones_co2.png",
    )

    grafica_emisiones = plot(
        emisiones_referencia.anio,
        emisiones_referencia.emisiones_co2_gtco2_anio;

        label = NOMBRE_REFERENCIA,
        xlabel = "Año",
        ylabel = "Emisiones de CO₂ (GtCO₂/año)",
        title = "Emisiones globales de CO₂",
        xlims = (
            2020,
            ANIO_FINAL_EMISIONES,
        ),
        legend = :topright,
    )

    plot!(
        grafica_emisiones,
        emisiones_modificadas.anio,
        emisiones_modificadas.emisiones_co2_gtco2_anio;

        label = NOMBRE_MODIFICADO,
        linestyle = :dash,
        linewidth = 2.8,
    )

    hline!(
        grafica_emisiones,
        [0.0];

        label = "Emisiones netas cero",
        linestyle = :dot,
        linewidth = 2,
    )

    savefig(
        grafica_emisiones,
        ruta_emisiones,
    )

    @assert isfile(ruta_emisiones)

    mostrar_si_interactivo(
        grafica_emisiones
    )

    println(
        "Gráfica guardada en: ",
        ruta_emisiones,
    )

end


# %% 13. Gráfica de precio del carbono

begin

    ruta_precio = joinpath(
        DIRECTORIO_FIGURAS,
        "03_precio_carbono.png",
    )

    grafica_precio = plot(
        precio_referencia.anio,
        precio_referencia.precio_carbono_2019usd_tco2;

        label = NOMBRE_REFERENCIA,
        xlabel = "Año",
        ylabel = "USD 2019 por tCO₂",
        title = "Precio del carbono",
        xlims = (
            2020,
            ANIO_FINAL_PRECIO,
        ),
        legend = :topleft,
    )

    plot!(
        grafica_precio,
        precio_modificado.anio,
        precio_modificado.precio_carbono_2019usd_tco2;

        label = NOMBRE_MODIFICADO,
        linestyle = :dash,
        linewidth = 2.8,
    )

    savefig(
        grafica_precio,
        ruta_precio,
    )

    @assert isfile(ruta_precio)

    mostrar_si_interactivo(
        grafica_precio
    )

    println(
        "Gráfica guardada en: ",
        ruta_precio,
    )

end


# %% 14. Gráfica de las trayectorias de miuup

begin

    miuup_grafica = tabla_miuup[
        tabla_miuup.anio .<=
        ANIO_FINAL_MIUUP,
        :,
    ]

    ruta_miuup_grafica = joinpath(
        DIRECTORIO_FIGURAS,
        "03_trayectoria_miuup.png",
    )

    grafica_miuup = plot(
        miuup_grafica.anio,
        100 .* miuup_grafica.miuup_referencia;

        label = "miuup de referencia",
        xlabel = "Año",
        ylabel = "Límite superior de mitigación (%)",
        title = "Trayectorias del parámetro miuup",
        xlims = (
            2020,
            ANIO_FINAL_MIUUP,
        ),
        legend = :topleft,
    )

    plot!(
        grafica_miuup,
        miuup_grafica.anio,
        100 .* miuup_grafica.miuup_personalizado;

        label = "miuup personalizado",
        linestyle = :dash,
        linewidth = 2.8,
    )

    savefig(
        grafica_miuup,
        ruta_miuup_grafica,
    )

    @assert isfile(ruta_miuup_grafica)

    mostrar_si_interactivo(
        grafica_miuup
    )

    println(
        "Gráfica guardada en: ",
        ruta_miuup_grafica,
    )

end


# %% 15. Diferencias máximas entre escenarios

diferencia_temperatura = (
    modificado.temperatura_atmosferica_c .-
    referencia.temperatura_atmosferica_c
)

diferencia_emisiones = (
    modificado.emisiones_co2_gtco2_anio .-
    referencia.emisiones_co2_gtco2_anio
)

diferencia_precio = (
    modificado.precio_carbono_2019usd_tco2 .-
    referencia.precio_carbono_2019usd_tco2
)

indice_mayor_reduccion_temperatura =
    argmin(diferencia_temperatura)

indice_mayor_reduccion_emisiones =
    argmin(diferencia_emisiones)

indice_mayor_incremento_precio =
    argmax(diferencia_precio)

tabla_diferencias_maximas = DataFrame(
    indicador = [
        "Mayor reducción de temperatura",
        "Mayor reducción de emisiones",
        "Mayor incremento del precio del carbono",
    ],

    anio = [
        referencia.anio[
            indice_mayor_reduccion_temperatura
        ],

        referencia.anio[
            indice_mayor_reduccion_emisiones
        ],

        referencia.anio[
            indice_mayor_incremento_precio
        ],
    ],

    diferencia = [
        diferencia_temperatura[
            indice_mayor_reduccion_temperatura
        ],

        diferencia_emisiones[
            indice_mayor_reduccion_emisiones
        ],

        diferencia_precio[
            indice_mayor_incremento_precio
        ],
    ],

    unidad = [
        "°C",
        "GtCO₂/año",
        "USD 2019/tCO₂",
    ],
)

ruta_diferencias_maximas = joinpath(
    DIRECTORIO_TABLAS,
    "03_diferencias_maximas.csv",
)

CSV.write(
    ruta_diferencias_maximas,
    tabla_diferencias_maximas,
)


# %% 16. Crear resumen automático en Markdown

ruta_resumen_markdown = joinpath(
    DIRECTORIO_DOCUMENTACION,
    "03_resultados_comparativos.md",
)

open(
    ruta_resumen_markdown,
    "w",
) do archivo

    println(
        archivo,
        "# Resultados comparativos",
    )

    println(archivo)

    println(
        archivo,
        "## Simulaciones",
    )

    println(archivo)

    println(
        archivo,
        "- Referencia: escenario oficial `cbopt`.",
    )

    println(
        archivo,
        "- Modificada: trayectoria propia de `miuup` ",
        "y restricción `TATM ≤ 2.6 °C`.",
    )

    println(archivo)

    println(
        archivo,
        "## Hitos",
    )

    println(archivo)

    println(
        archivo,
        "- Temperatura máxima de referencia: ",
        "`$(round(temperatura_maxima_referencia.valor, digits = 3)) °C` ",
        "en `$(temperatura_maxima_referencia.anio)`.",
    )

    println(
        archivo,
        "- Temperatura máxima modificada: ",
        "`$(round(temperatura_maxima_modificada.valor, digits = 3)) °C` ",
        "en `$(temperatura_maxima_modificada.anio)`.",
    )

    println(
        archivo,
        "- Primer año con emisiones no positivas en referencia: ",
        "`$(anio_cero_referencia)`.",
    )

    println(
        archivo,
        "- Primer año con emisiones no positivas en modificada: ",
        "`$(anio_cero_modificado)`.",
    )

    println(
        archivo,
        "- Primer año con mitigación de aproximadamente 100 % ",
        "en referencia: `$(anio_mitigacion_total_referencia)`.",
    )

    println(
        archivo,
        "- Primer año con mitigación de aproximadamente 100 % ",
        "en modificada: `$(anio_mitigacion_total_modificada)`.",
    )

    println(archivo)

    println(
        archivo,
        "## Resultados para 2100",
    )

    println(archivo)

    println(
        archivo,
        "| Indicador | Unidad | Referencia | Modificada | Diferencia |",
    )

    println(
        archivo,
        "|---|---|---:|---:|---:|",
    )

    for fila in eachrow(tabla_2100)

        println(
            archivo,
            "| $(fila.indicador) ",
            "| $(fila.unidad) ",
            "| $(round(fila.referencia, digits = 3)) ",
            "| $(round(fila.modificado, digits = 3)) ",
            "| $(round(fila.diferencia, digits = 3)) |",
        )
    end

    println(archivo)

        println(
        archivo,
        "## Horizonte de simulación y visualización",
    )

    println(archivo)

    println(
        archivo,
        "El modelo se resolvió con su horizonte completo ",
        "de 81 periodos quinquenales, entre 2020 y 2420.",
    )

    println(archivo)

    println(
        archivo,
        "Las figuras principales se limitan a 2020–2200 ",
        "para priorizar el periodo de mayor relevancia ",
        "climática y de política pública.",
    )

    println(archivo)

    println(
        archivo,
        "Esta selección es únicamente visual: las ",
        "simulaciones y los archivos CSV conservan ",
        "el horizonte completo.",
    )

    println(archivo)

    println(
        archivo,
        "Después de 2200, las trayectorias están cada ",
        "vez más influidas por los límites de mitigación, ",
        "las emisiones negativas y las condiciones ",
        "terminales del modelo.",
    )

    println(archivo)
    
    println(
        archivo,
        "## Figuras generadas",
    )

    println(archivo)

    println(
        archivo,
        "- `outputs/figures/03_temperatura_atmosferica.png`",
    )

    println(
        archivo,
        "- `outputs/figures/03_emisiones_co2.png`",
    )

    println(
        archivo,
        "- `outputs/figures/03_precio_carbono.png`",
    )

    println(
        archivo,
        "- `outputs/figures/03_trayectoria_miuup.png`",
    )

    println(archivo)

    println(
        archivo,
        "Las figuras principales para la nota técnica serán ",
        "temperatura atmosférica y emisiones de CO₂. ",
        "El precio del carbono y la trayectoria de `miuup` ",
        "quedarán como resultados complementarios.",
    )

end

@assert isfile(ruta_resumen_markdown)


# %% 17. Resultado final

println("\n", "="^72)
println("ANÁLISIS Y GRÁFICAS TERMINADOS CORRECTAMENTE")
println("="^72)

println("\nTablas:")

println("1. ", ruta_hitos)
println("2. ", ruta_2100)
println("3. ", ruta_diferencias_maximas)

println("\nFiguras:")

println("1. ", ruta_temperatura)
println("2. ", ruta_emisiones)
println("3. ", ruta_precio)
println("4. ", ruta_miuup_grafica)

println("\nDocumentación:")

println("1. ", ruta_resumen_markdown)

println(
    "\nLos resultados están listos",
)