# ============================================================
# EXPLORACIÓN COMPARATIVA DE TRES ESCENARIOS DICE2023
# ============================================================
#
# Esta exploración es complementaria y no sustituye la
# comparación principal de la prueba técnica:
#
#   cbopt vs. escenario personalizado
#
# Escenarios considerados:
#
# 1. base
#    Escenario oficial asociado a políticas actuales.
#
# 2. cbopt
#    Escenario oficial costo-beneficio óptimo.
#
# 3. miuup_personalizado_t26
#    Trayectoria propia de miuup y restricción TATM <= 2.6 °C.
#
# El script:
#
# - reutiliza los resultados generados por la fase 02
# - ejecuta únicamente el escenario oficial base
# - combina las tres simulaciones
# - calcula hitos y diferencias
# - genera seis gráficas exploratorias
# - documenta automáticamente los resultados
#
# ============================================================


# %% 1. Dependencias

if !isinteractive() && !haskey(ENV, "GKSwstype")
    ENV["GKSwstype"] = "100"
end

using DICEModel
using DataFrames
using CSV
using PrettyTables
using Plots
using Plots.PlotMeasures


# %% 2. Rutas del proyecto

const RAIZ_PROYECTO_04 = normpath(
    joinpath(@__DIR__, "..")
)

const DIRECTORIO_TABLAS_04 = joinpath(
    RAIZ_PROYECTO_04,
    "outputs",
    "tables",
)

const DIRECTORIO_FIGURAS_04 = joinpath(
    RAIZ_PROYECTO_04,
    "outputs",
    "figures",
)

const DIRECTORIO_DOCUMENTACION_04 = joinpath(
    RAIZ_PROYECTO_04,
    "docs",
)

const RUTA_SERIES_02_04 = joinpath(
    DIRECTORIO_TABLAS_04,
    "02_series_escenarios.csv",
)

mkpath(DIRECTORIO_TABLAS_04)
mkpath(DIRECTORIO_FIGURAS_04)
mkpath(DIRECTORIO_DOCUMENTACION_04)

@assert isfile(RUTA_SERIES_02_04) """
No se encontró:

$(RUTA_SERIES_02_04)

Primero debe ejecutarse:

src/02_ejecutar_escenarios.jl
"""


# %% 3. Configuración de escenarios

const CODIGO_BASE_04 = "base"

const CODIGO_CBOPT_04 = "cbopt"

const CODIGO_PERSONALIZADO_04 =
    "miuup_personalizado_t26"


const NOMBRE_BASE_04 =
    "Base: políticas actuales"

const NOMBRE_CBOPT_04 =
    "Óptimo costo-beneficio: cbopt"

const ANIO_TITULACION_04 =
    2026

const ULTIMOS_DOS_DIGITOS_TITULACION_04 =
    mod(
        ANIO_TITULACION_04,
        100,
    )

const LIMITE_TEMPERATURA_04 =
    ULTIMOS_DOS_DIGITOS_TITULACION_04 /
    10.0

@assert LIMITE_TEMPERATURA_04 == 2.6

const NOMBRE_PERSONALIZADO_04 =
    "Personalizado: miuup + límite $(LIMITE_TEMPERATURA_04) °C"

const ANIO_COMPARACION_04 = 2100

const ANIO_FINAL_TEMPERATURA_04 = 2200

const ANIO_FINAL_EMISIONES_04 = 2200

const ANIO_FINAL_PRECIO_04 = 2150

const ANIO_FINAL_MITIGACION_04 = 2150


const ORDEN_ESCENARIOS_04 = Dict(
    CODIGO_BASE_04 => 1,
    CODIGO_CBOPT_04 => 2,
    CODIGO_PERSONALIZADO_04 => 3,
)


println("="^76)
println("EXPLORACIÓN DE TRES ESCENARIOS DICE2023")
println("="^76)

println("\nProyecto:")
println(RAIZ_PROYECTO_04)

println("\nEscenarios:")

println("1. ", NOMBRE_BASE_04)
println("2. ", NOMBRE_CBOPT_04)
println("3. ", NOMBRE_PERSONALIZADO_04)


# %% 4. Funciones auxiliares

"""
    mostrar_si_interactivo_04(grafica)

Muestra una figura únicamente durante sesiones interactivas.
En ejecuciones automatizadas los PNG se guardan sin intentar
abrir una ventana gráfica.
"""
function mostrar_si_interactivo_04(
    grafica,
)::Nothing

    if isinteractive()
        display(grafica)
    end

    return nothing
end

"""
    vector_region_unica_04(valor)

Convierte un vector o una matriz temporal de una sola región
en un Vector{Float64}.
"""
function vector_region_unica_04(
    valor::AbstractArray,
)::Vector{Float64}

    if ndims(valor) == 1

        return Float64.(valor)

    elseif ndims(valor) == 2

        @assert size(valor, 2) == 1

        return Float64.(
            valor[:, 1]
        )

    else

        error(
            "Se esperaba un vector o una matriz de una región."
        )
    end
end


"""
    validar_resultado_04(nombre, resultado)

Comprueba que una simulación DICEModel haya sido resuelta y
que las principales series sean finitas.
"""
function validar_resultado_04(
    nombre::AbstractString,
    resultado,
)::Nothing

    println("\nValidando escenario: ", nombre)

    @assert resultado.solved
    @assert length(resultado.times) == 81
    @assert length(resultado.TATM) == 81
    @assert length(resultado.ECO2) == 81
    @assert length(resultado.MIU) == 81

    series_globales = [
        resultado.TATM,
        resultado.ECO2,
        resultado.MIU,
        resultado.ppm,
        resultado.YGROSS,
        resultado.Y,
        resultado.C,
        resultado.DAMAGES,
        resultado.ABATECOST,
        resultado.CCATOT,
    ]

    for serie in series_globales
        @assert all(isfinite, serie)
    end

    @assert all(
        isfinite,
        resultado.CPRICE_R,
    )

    @assert all(
        isfinite,
        resultado.scc,
    )

    println("  Resuelto: ", resultado.solved)
    println("  Estado: ", resultado.status)
    println("  Periodos: ", length(resultado.times))
    println("  Regiones: ", resultado.pars.regions)
    println("  ✓ Resultado válido")

    return nothing
end


"""
    construir_tabla_base_04(resultado)

Convierte el escenario base al mismo formato utilizado por
02_series_escenarios.csv.
"""
function construir_tabla_base_04(
    resultado,
)::DataFrame

    numero_periodos = length(
        resultado.times
    )

    anios = Int.(
        resultado.pars.yr0 .+
        collect(resultado.times)
    )

    miuup = vector_region_unica_04(
        resultado.pars.miuup
    )

    precio_carbono =
        vector_region_unica_04(
            resultado.CPRICE_R
        )

    costo_social_carbono =
        vector_region_unica_04(
            resultado.scc
        )

    danos_fraccion = (
        resultado.DAMAGES ./
        resultado.YGROSS
    )

    return DataFrame(
        codigo = fill(
            CODIGO_BASE_04,
            numero_periodos,
        ),

        escenario = fill(
            NOMBRE_BASE_04,
            numero_periodos,
        ),

        anio = anios,

        tiempo_desde_2020 =
            collect(resultado.times),

        limite_mitigacion_miuup =
            miuup,

        mitigacion_optima_fraccion =
            resultado.MIU,

        mitigacion_optima_porcentaje =
            100 .* resultado.MIU,

        emisiones_co2_gtco2_anio =
            resultado.ECO2,

        temperatura_atmosferica_c =
            resultado.TATM,

        concentracion_co2_ppm =
            resultado.ppm,

        precio_carbono_2019usd_tco2 =
            precio_carbono,

        costo_social_carbono_2019usd_tco2 =
            costo_social_carbono,

        producto_bruto_billones_2019usd =
            resultado.YGROSS,

        producto_final_billones_2019usd =
            resultado.Y,

        consumo_billones_2019usd =
            resultado.C,

        danos_billones_2019usd =
            resultado.DAMAGES,

        danos_porcentaje =
            100 .* danos_fraccion,

        costo_abatimiento_billones_2019usd =
            resultado.ABATECOST,

        emisiones_acumuladas_gtc =
            resultado.CCATOT,
    )
end


"""
    obtener_escenario_04(tabla, codigo)

Extrae y ordena temporalmente un escenario.
"""
function obtener_escenario_04(
    tabla::DataFrame,
    codigo::AbstractString,
)::DataFrame

    resultado = tabla[
        tabla.codigo .== codigo,
        :,
    ]

    sort!(
        resultado,
        :anio,
    )

    if nrow(resultado) == 0
        error(
            "No se encontró el escenario $(codigo)."
        )
    end

    return resultado
end


"""
    valor_en_anio_04(tabla, columna, anio)

Obtiene el valor de una serie en un año específico.
"""
function valor_en_anio_04(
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
    maximo_con_anio_04(tabla, columna)

Obtiene el máximo de una columna y el año correspondiente.
"""
function maximo_con_anio_04(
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
    primer_anio_cumple_04(tabla, columna, condicion)

Devuelve el primer año que satisface una condición.
"""
function primer_anio_cumple_04(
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
    normalizar_ceros_04!(tabla, columnas; tolerancia=1e-8)

Convierte valores muy próximos a cero en 0.0.
"""
function normalizar_ceros_04!(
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


# %% 5. Cargar cbopt y escenario personalizado

tabla_dos_escenarios_04 = CSV.read(
    RUTA_SERIES_02_04,
    DataFrame,
)

codigos_encontrados_04 = Set(
    String.(
        unique(
            tabla_dos_escenarios_04.codigo
        )
    )
)

codigos_esperados_04 = Set([
    CODIGO_CBOPT_04,
    CODIGO_PERSONALIZADO_04,
])

@assert (
    codigos_encontrados_04 ==
    codigos_esperados_04
) """
02_series_escenarios.csv no contiene exactamente los
escenarios cbopt y miuup_personalizado_t26.

Escenarios encontrados:

$(codigos_encontrados_04)
"""

@assert nrow(
    obtener_escenario_04(
        tabla_dos_escenarios_04,
        CODIGO_CBOPT_04,
    )
) == 81

@assert nrow(
    obtener_escenario_04(
        tabla_dos_escenarios_04,
        CODIGO_PERSONALIZADO_04,
    )
) == 81

println("\nRESULTADOS EXISTENTES")
println("-"^76)

println(
    "Filas cargadas desde la fase 02: ",
    nrow(tabla_dos_escenarios_04),
)

println(
    "Escenarios encontrados: ",
    join(
        sort(
            collect(
                codigos_encontrados_04
            )
        ),
        ", ",
    ),
)


# %% 6. Ejecutar escenario oficial base

println("\n", "-"^76)
println("EJECUTANDO ESCENARIO OFICIAL BASE")
println("-"^76)

inicio_base_04 = time()

resultado_base_04 =
    run_dice_scenario(
        CODIGO_BASE_04
    )

duracion_base_04 =
    time() - inicio_base_04

validar_resultado_04(
    NOMBRE_BASE_04,
    resultado_base_04,
)

println(
    "Duración: ",
    round(
        duracion_base_04;
        digits = 2,
    ),
    " segundos",
)


# %% 7. Transformar y combinar los tres escenarios

tabla_base_04 =
    construir_tabla_base_04(
        resultado_base_04
    )

@assert nrow(tabla_base_04) == 81

@assert Set(
    names(tabla_base_04)
) == Set(
    names(tabla_dos_escenarios_04)
) """
La tabla base y la tabla de la fase 02 no tienen
las mismas columnas.
"""

tabla_base_04 = select(
    tabla_base_04,
    names(
        tabla_dos_escenarios_04
    ),
)

tabla_tres_escenarios_04 = vcat(
    tabla_dos_escenarios_04,
    tabla_base_04;
    cols = :setequal,
)

@assert nrow(
    tabla_tres_escenarios_04
) == 243

tabla_tres_escenarios_04[
    !,
    :orden_escenario_temporal_04,
] = [
    get(
        ORDEN_ESCENARIOS_04,
        String(codigo),
        99,
    )
    for codigo in
        tabla_tres_escenarios_04.codigo
]

sort!(
    tabla_tres_escenarios_04,
    [
        :orden_escenario_temporal_04,
        :anio,
    ],
)

select!(
    tabla_tres_escenarios_04,
    Not(
        :orden_escenario_temporal_04
    ),
)

normalizar_ceros_04!(
    tabla_tres_escenarios_04,
    [
        :emisiones_co2_gtco2_anio,
        :mitigacion_optima_fraccion,
        :mitigacion_optima_porcentaje,
    ],
)

ruta_series_tres_04 = joinpath(
    DIRECTORIO_TABLAS_04,
    "04_series_tres_escenarios.csv",
)

CSV.write(
    ruta_series_tres_04,
    tabla_tres_escenarios_04,
)

@assert isfile(
    ruta_series_tres_04
)

println("\nTABLA COMBINADA")
println("-"^76)

println(
    "Filas: ",
    nrow(
        tabla_tres_escenarios_04
    ),
)

println(
    "Columnas: ",
    ncol(
        tabla_tres_escenarios_04
    ),
)

println(
    "Escenarios: ",
    join(
        unique(
            tabla_tres_escenarios_04.codigo
        ),
        ", ",
    ),
)


# %% 8. Separar escenarios

tabla_base_separada_04 =
    obtener_escenario_04(
        tabla_tres_escenarios_04,
        CODIGO_BASE_04,
    )

tabla_cbopt_04 =
    obtener_escenario_04(
        tabla_tres_escenarios_04,
        CODIGO_CBOPT_04,
    )

tabla_personalizada_04 =
    obtener_escenario_04(
        tabla_tres_escenarios_04,
        CODIGO_PERSONALIZADO_04,
    )

@assert (
    tabla_base_separada_04.anio ==
    tabla_cbopt_04.anio ==
    tabla_personalizada_04.anio
)


# %% 9. Tabla de configuración

tabla_configuracion_04 = DataFrame(
    codigo = [
        CODIGO_BASE_04,
        CODIGO_CBOPT_04,
        CODIGO_PERSONALIZADO_04,
    ],

    nombre = [
        NOMBRE_BASE_04,
        NOMBRE_CBOPT_04,
        NOMBRE_PERSONALIZADO_04,
    ],

    tipo = [
        "Escenario oficial",
        "Escenario oficial",
        "Escenario no estándar",
    ],

    descripcion = [
        "Trayectoria base asociada a políticas actuales",
        "Óptimo costo-beneficio de DICE2023",
        "Trayectoria propia de miuup y límite de temperatura",
    ],

    formula_miuup = [
        "Definida por el escenario oficial base",
        "Predeterminada de DICE2023",
        "min(0.05 + 0.07*(t-1), 1.10)",
    ],

    limite_temperatura_c =
        Union{Missing,Float64}[
            missing,
            missing,
            LIMITE_TEMPERATURA_04,
        ],
)

ruta_configuracion_04 = joinpath(
    DIRECTORIO_TABLAS_04,
    "04_configuracion_tres_escenarios.csv",
)

CSV.write(
    ruta_configuracion_04,
    tabla_configuracion_04,
)

println("\nCONFIGURACIÓN DE ESCENARIOS")
println("-"^76)

pretty_table(
    tabla_configuracion_04
)


# %% 10. Calcular hitos de los tres escenarios

filas_hitos_04 =
    NamedTuple[]

escenarios_para_hitos_04 = [
    (
        CODIGO_BASE_04,
        NOMBRE_BASE_04,
        tabla_base_separada_04,
    ),

    (
        CODIGO_CBOPT_04,
        NOMBRE_CBOPT_04,
        tabla_cbopt_04,
    ),

    (
        CODIGO_PERSONALIZADO_04,
        NOMBRE_PERSONALIZADO_04,
        tabla_personalizada_04,
    ),
]

for (
    codigo,
    nombre,
    tabla,
) in escenarios_para_hitos_04

    temperatura_maxima =
        maximo_con_anio_04(
            tabla,
            :temperatura_atmosferica_c,
        )

    concentracion_maxima =
        maximo_con_anio_04(
            tabla,
            :concentracion_co2_ppm,
        )

    anio_emisiones_no_positivas =
        primer_anio_cumple_04(
            tabla,
            :emisiones_co2_gtco2_anio,
            x -> x <= 1e-6,
        )

    anio_mitigacion_total =
        primer_anio_cumple_04(
            tabla,
            :mitigacion_optima_porcentaje,
            x -> x >= 99.9,
        )

    push!(
        filas_hitos_04,
        (
            codigo = codigo,

            escenario = nombre,

            temperatura_maxima_c =
                temperatura_maxima.valor,

            anio_temperatura_maxima =
                temperatura_maxima.anio,

            concentracion_maxima_ppm =
                concentracion_maxima.valor,

            anio_concentracion_maxima =
                concentracion_maxima.anio,

            primer_anio_emisiones_no_positivas =
                anio_emisiones_no_positivas,

            primer_anio_mitigacion_total =
                anio_mitigacion_total,

            emisiones_2100_gtco2_anio =
                valor_en_anio_04(
                    tabla,
                    :emisiones_co2_gtco2_anio,
                    ANIO_COMPARACION_04,
                ),

            temperatura_2100_c =
                valor_en_anio_04(
                    tabla,
                    :temperatura_atmosferica_c,
                    ANIO_COMPARACION_04,
                ),

            precio_carbono_2100 =
                valor_en_anio_04(
                    tabla,
                    :precio_carbono_2019usd_tco2,
                    ANIO_COMPARACION_04,
                ),
        ),
    )
end

tabla_hitos_04 = DataFrame(
    filas_hitos_04
)

ruta_hitos_04 = joinpath(
    DIRECTORIO_TABLAS_04,
    "04_hitos_tres_escenarios.csv",
)

CSV.write(
    ruta_hitos_04,
    tabla_hitos_04,
)

println("\nHITOS DE LOS TRES ESCENARIOS")
println("-"^76)

pretty_table(
    tabla_hitos_04
)


# %% 11. Comparación detallada para 2100

indicadores_2100_04 = [
    (
        "Emisiones de CO₂",
        :emisiones_co2_gtco2_anio,
        "GtCO₂/año",
    ),

    (
        "Mitigación efectiva",
        :mitigacion_optima_porcentaje,
        "%",
    ),

    (
        "Temperatura atmosférica",
        :temperatura_atmosferica_c,
        "°C",
    ),

    (
        "Concentración de CO₂",
        :concentracion_co2_ppm,
        "ppm",
    ),

    (
        "Precio del carbono",
        :precio_carbono_2019usd_tco2,
        "USD 2019/tCO₂",
    ),

    (
        "Daños económicos",
        :danos_billones_2019usd,
        "billones USD 2019",
    ),

    (
        "Costo de abatimiento",
        :costo_abatimiento_billones_2019usd,
        "billones USD 2019",
    ),

    (
        "Consumo",
        :consumo_billones_2019usd,
        "billones USD 2019",
    ),
]

filas_comparacion_2100_04 =
    NamedTuple[]

for (
    indicador,
    columna,
    unidad,
) in indicadores_2100_04

    valor_base = valor_en_anio_04(
        tabla_base_separada_04,
        columna,
        ANIO_COMPARACION_04,
    )

    valor_cbopt = valor_en_anio_04(
        tabla_cbopt_04,
        columna,
        ANIO_COMPARACION_04,
    )

    valor_personalizado = valor_en_anio_04(
        tabla_personalizada_04,
        columna,
        ANIO_COMPARACION_04,
    )

    push!(
        filas_comparacion_2100_04,
        (
            indicador = indicador,

            unidad = unidad,

            base = valor_base,

            cbopt = valor_cbopt,

            personalizado =
                valor_personalizado,

            delta_cbopt_vs_base =
                valor_cbopt -
                valor_base,

            delta_personalizado_vs_base =
                valor_personalizado -
                valor_base,

            delta_personalizado_vs_cbopt =
                valor_personalizado -
                valor_cbopt,
        ),
    )
end

tabla_comparacion_2100_04 =
    DataFrame(
        filas_comparacion_2100_04
    )

ruta_comparacion_2100_04 = joinpath(
    DIRECTORIO_TABLAS_04,
    "04_comparacion_2100_tres_escenarios.csv",
)

CSV.write(
    ruta_comparacion_2100_04,
    tabla_comparacion_2100_04,
)

println("\nCOMPARACIÓN PARA 2100")
println("-"^76)

pretty_table(
    tabla_comparacion_2100_04
)


# %% 12. Configuración gráfica

gr()

default(
    fontfamily = "sans-serif",
    linewidth = 2.6,
    framestyle = :box,
    grid = true,

    # Lienzo más amplio para títulos y leyendas.
    size = (1400, 850),
    dpi = 300,

    # Márgenes para evitar cortes en títulos,
    # etiquetas de ejes y marcas temporales.
    left_margin = 22mm,
    right_margin = 18mm,
    top_margin = 12mm,
    bottom_margin = 18mm,

    # Tipografía consistente y legible.
    titlefontsize = 16,
    guidefontsize = 12,
    tickfontsize = 10,
    legendfontsize = 9,
)


# %% 13. Gráfica de temperatura

begin

    ruta_temperatura_04 = joinpath(
        DIRECTORIO_FIGURAS_04,
        "04_temperatura_tres_escenarios.png",
    )

    datos_base = tabla_base_separada_04[
        tabla_base_separada_04.anio .<=
        ANIO_FINAL_TEMPERATURA_04,
        :,
    ]

    datos_cbopt = tabla_cbopt_04[
        tabla_cbopt_04.anio .<=
        ANIO_FINAL_TEMPERATURA_04,
        :,
    ]

    datos_personalizados =
        tabla_personalizada_04[
            tabla_personalizada_04.anio .<=
            ANIO_FINAL_TEMPERATURA_04,
            :,
        ]

    grafica_temperatura_04 = plot(
        datos_base.anio,
        datos_base.temperatura_atmosferica_c;

        label = NOMBRE_BASE_04,
        linestyle = :dot,
        xlabel = "Año",
        ylabel = "Cambio de temperatura (°C)",
        title = "Temperatura atmosférica: tres escenarios",
        xlims = (
            2020,
            ANIO_FINAL_TEMPERATURA_04,
        ),
        legend = :topleft,
    )

    plot!(
        grafica_temperatura_04,
        datos_cbopt.anio,
        datos_cbopt.temperatura_atmosferica_c;

        label = NOMBRE_CBOPT_04,
        linestyle = :solid,
    )

    plot!(
        grafica_temperatura_04,
        datos_personalizados.anio,
        datos_personalizados.temperatura_atmosferica_c;

        label = NOMBRE_PERSONALIZADO_04,
        linestyle = :dash,
    )

    hline!(
        grafica_temperatura_04,
        [LIMITE_TEMPERATURA_04];

        label = "Restricción personalizada: 2.6 °C",
        linestyle = :dashdot,
        linewidth = 2,
    )

    savefig(
        grafica_temperatura_04,
        ruta_temperatura_04,
    )

    @assert isfile(
        ruta_temperatura_04
    )

    mostrar_si_interactivo_04(
        grafica_temperatura_04
    )

    println(
        "Gráfica guardada en: ",
        ruta_temperatura_04,
    )

end


# %% 14. Gráfica de emisiones de CO₂

begin

    ruta_emisiones_04 = joinpath(
        DIRECTORIO_FIGURAS_04,
        "04_emisiones_tres_escenarios.png",
    )

    datos_base = tabla_base_separada_04[
        tabla_base_separada_04.anio .<=
        ANIO_FINAL_EMISIONES_04,
        :,
    ]

    datos_cbopt = tabla_cbopt_04[
        tabla_cbopt_04.anio .<=
        ANIO_FINAL_EMISIONES_04,
        :,
    ]

    datos_personalizados =
        tabla_personalizada_04[
            tabla_personalizada_04.anio .<=
            ANIO_FINAL_EMISIONES_04,
            :,
        ]

    grafica_emisiones_04 = plot(
        datos_base.anio,
        datos_base.emisiones_co2_gtco2_anio;

        label = NOMBRE_BASE_04,
        linestyle = :dot,
        xlabel = "Año",
        ylabel = "Emisiones de CO₂ (GtCO₂/año)",
        title = "Emisiones globales de CO₂: tres escenarios",
        xlims = (
            2020,
            ANIO_FINAL_EMISIONES_04,
        ),
        legend = :topright,
    )

    plot!(
        grafica_emisiones_04,
        datos_cbopt.anio,
        datos_cbopt.emisiones_co2_gtco2_anio;

        label = NOMBRE_CBOPT_04,
        linestyle = :solid,
    )

    plot!(
        grafica_emisiones_04,
        datos_personalizados.anio,
        datos_personalizados.emisiones_co2_gtco2_anio;

        label = NOMBRE_PERSONALIZADO_04,
        linestyle = :dash,
    )

    hline!(
        grafica_emisiones_04,
        [0.0];

        label = "Emisiones netas cero",
        linestyle = :dashdot,
        linewidth = 2,
    )

    savefig(
        grafica_emisiones_04,
        ruta_emisiones_04,
    )

    @assert isfile(
        ruta_emisiones_04
    )

    mostrar_si_interactivo_04(
        grafica_emisiones_04
    )

    println(
        "Gráfica guardada en: ",
        ruta_emisiones_04,
    )

end


# %% 15. Gráfica del precio del carbono

begin

    ruta_precio_04 = joinpath(
        DIRECTORIO_FIGURAS_04,
        "04_precio_carbono_tres_escenarios.png",
    )

    datos_base = tabla_base_separada_04[
        tabla_base_separada_04.anio .<=
        ANIO_FINAL_PRECIO_04,
        :,
    ]

    datos_cbopt = tabla_cbopt_04[
        tabla_cbopt_04.anio .<=
        ANIO_FINAL_PRECIO_04,
        :,
    ]

    datos_personalizados =
        tabla_personalizada_04[
            tabla_personalizada_04.anio .<=
            ANIO_FINAL_PRECIO_04,
            :,
        ]

    grafica_precio_04 = plot(
        datos_base.anio,
        datos_base.precio_carbono_2019usd_tco2;

        label = NOMBRE_BASE_04,
        linestyle = :dot,
        xlabel = "Año",
        ylabel = "USD 2019 por tCO₂",
        title = "Precio del carbono: tres escenarios",
        xlims = (
            2020,
            ANIO_FINAL_PRECIO_04,
        ),
        legend = :topleft,
    )

    plot!(
        grafica_precio_04,
        datos_cbopt.anio,
        datos_cbopt.precio_carbono_2019usd_tco2;

        label = NOMBRE_CBOPT_04,
        linestyle = :solid,
    )

    plot!(
        grafica_precio_04,
        datos_personalizados.anio,
        datos_personalizados.precio_carbono_2019usd_tco2;

        label = NOMBRE_PERSONALIZADO_04,
        linestyle = :dash,
    )

    savefig(
        grafica_precio_04,
        ruta_precio_04,
    )

    @assert isfile(
        ruta_precio_04
    )

    mostrar_si_interactivo_04(
        grafica_precio_04
    )

    println(
        "Gráfica guardada en: ",
        ruta_precio_04,
    )

end


# %% 16. Gráfica de mitigación efectiva

begin

    ruta_mitigacion_04 = joinpath(
        DIRECTORIO_FIGURAS_04,
        "04_mitigacion_efectiva_tres_escenarios.png",
    )

    datos_base = tabla_base_separada_04[
        tabla_base_separada_04.anio .<=
        ANIO_FINAL_MITIGACION_04,
        :,
    ]

    datos_cbopt = tabla_cbopt_04[
        tabla_cbopt_04.anio .<=
        ANIO_FINAL_MITIGACION_04,
        :,
    ]

    datos_personalizados =
        tabla_personalizada_04[
            tabla_personalizada_04.anio .<=
            ANIO_FINAL_MITIGACION_04,
            :,
        ]

    grafica_mitigacion_04 = plot(
        datos_base.anio,
        datos_base.mitigacion_optima_porcentaje;

        label = NOMBRE_BASE_04,
        linestyle = :dot,
        xlabel = "Año",
        ylabel = "Mitigación efectiva (%)",
        title = "Mitigación efectiva: tres escenarios",
        xlims = (
            2020,
            ANIO_FINAL_MITIGACION_04,
        ),
        legend = :topleft,
    )

    plot!(
        grafica_mitigacion_04,
        datos_cbopt.anio,
        datos_cbopt.mitigacion_optima_porcentaje;

        label = NOMBRE_CBOPT_04,
        linestyle = :solid,
    )

    plot!(
        grafica_mitigacion_04,
        datos_personalizados.anio,
        datos_personalizados.mitigacion_optima_porcentaje;

        label = NOMBRE_PERSONALIZADO_04,
        linestyle = :dash,
    )

    hline!(
        grafica_mitigacion_04,
        [100.0];

        label = "Mitigación del 100 %",
        linestyle = :dashdot,
        linewidth = 2,
    )

    savefig(
        grafica_mitigacion_04,
        ruta_mitigacion_04,
    )

    @assert isfile(
        ruta_mitigacion_04
    )

    mostrar_si_interactivo_04(
        grafica_mitigacion_04
    )

    println(
        "Gráfica guardada en: ",
        ruta_mitigacion_04,
    )

end

# %% 17. Configurar horizonte completo

anio_inicial_horizonte_04 =
    first(tabla_base_separada_04.anio)

anio_final_horizonte_04 =
    last(tabla_base_separada_04.anio)

@assert (
    tabla_base_separada_04.anio ==
    tabla_cbopt_04.anio ==
    tabla_personalizada_04.anio
)

@assert anio_inicial_horizonte_04 == 2020
@assert anio_final_horizonte_04 == 2420

println("\nHORIZONTE COMPLETO DEL MODELO")
println("-"^76)

println(
    "Periodo: ",
    anio_inicial_horizonte_04,
    "–",
    anio_final_horizonte_04,
)

println(
    "Número de periodos: ",
    nrow(tabla_base_separada_04),
)

# %% 18. Diagnóstico de temperatura en el horizonte completo

begin

    ruta_temperatura_horizonte_completo_04 = joinpath(
        DIRECTORIO_FIGURAS_04,
        "04_temperatura_horizonte_completo.png",
    )

    grafica_temperatura_horizonte_completo_04 = plot(
        tabla_base_separada_04.anio,
        tabla_base_separada_04.temperatura_atmosferica_c;

        label = NOMBRE_BASE_04,
        linestyle = :dot,
        xlabel = "Año",
        ylabel = "Cambio de temperatura (°C)",
        title = "Temperatura atmosférica: horizonte completo",
        xlims = (
            anio_inicial_horizonte_04,
            anio_final_horizonte_04,
        ),
        legend = :topright,
    )

    plot!(
        grafica_temperatura_horizonte_completo_04,
        tabla_cbopt_04.anio,
        tabla_cbopt_04.temperatura_atmosferica_c;

        label = NOMBRE_CBOPT_04,
        linestyle = :solid,
    )

    plot!(
        grafica_temperatura_horizonte_completo_04,
        tabla_personalizada_04.anio,
        tabla_personalizada_04.temperatura_atmosferica_c;

        label = NOMBRE_PERSONALIZADO_04,
        linestyle = :dash,
    )

    hline!(
        grafica_temperatura_horizonte_completo_04,
        [LIMITE_TEMPERATURA_04];

        label = "Restricción personalizada: 2.6 °C",
        linestyle = :dashdot,
        linewidth = 2,
    )

    savefig(
        grafica_temperatura_horizonte_completo_04,
        ruta_temperatura_horizonte_completo_04,
    )

    @assert isfile(
        ruta_temperatura_horizonte_completo_04
    )

    mostrar_si_interactivo_04(
        grafica_temperatura_horizonte_completo_04
    )

    println(
        "Gráfica guardada en: ",
        ruta_temperatura_horizonte_completo_04,
    )

end

# %% 19. Diagnóstico de emisiones en el horizonte completo

begin

    ruta_emisiones_horizonte_completo_04 = joinpath(
        DIRECTORIO_FIGURAS_04,
        "04_emisiones_horizonte_completo.png",
    )

    grafica_emisiones_horizonte_completo_04 = plot(
        tabla_base_separada_04.anio,
        tabla_base_separada_04.emisiones_co2_gtco2_anio;

        label = NOMBRE_BASE_04,
        linestyle = :dot,
        xlabel = "Año",
        ylabel = "Emisiones de CO₂ (GtCO₂/año)",
        title = "Emisiones globales de CO₂: horizonte completo",
        xlims = (
            anio_inicial_horizonte_04,
            anio_final_horizonte_04,
        ),
        legend = :topright,
    )

    plot!(
        grafica_emisiones_horizonte_completo_04,
        tabla_cbopt_04.anio,
        tabla_cbopt_04.emisiones_co2_gtco2_anio;

        label = NOMBRE_CBOPT_04,
        linestyle = :solid,
    )

    plot!(
        grafica_emisiones_horizonte_completo_04,
        tabla_personalizada_04.anio,
        tabla_personalizada_04.emisiones_co2_gtco2_anio;

        label = NOMBRE_PERSONALIZADO_04,
        linestyle = :dash,
    )

    hline!(
        grafica_emisiones_horizonte_completo_04,
        [0.0];

        label = "Emisiones netas cero",
        linestyle = :dashdot,
        linewidth = 2,
    )

    savefig(
        grafica_emisiones_horizonte_completo_04,
        ruta_emisiones_horizonte_completo_04,
    )

    @assert isfile(
        ruta_emisiones_horizonte_completo_04
    )

    mostrar_si_interactivo_04(
        grafica_emisiones_horizonte_completo_04
    )
    
    println(
        "Gráfica guardada en: ",
        ruta_emisiones_horizonte_completo_04,
    )

end

# %% 20. Crear documentación automática

ruta_documentacion_04 = joinpath(
    DIRECTORIO_DOCUMENTACION_04,
    "04_exploracion_tres_escenarios.md",
)

open(
    ruta_documentacion_04,
    "w",
) do archivo

    println(
        archivo,
        "# Exploración de tres escenarios DICE2023",
    )

    println(archivo)

    println(
        archivo,
        "## Carácter del análisis",
    )

    println(archivo)

    println(
        archivo,
        "Esta comparación es exploratoria. ",
        "La prueba técnica principal continúa siendo ",
        "`cbopt` frente al escenario personalizado.",
    )

    println(archivo)

    println(
        archivo,
        "## Escenarios",
    )

    println(archivo)

    println(
        archivo,
        "1. `base`: trayectoria oficial asociada ",
        "a políticas actuales.",
    )

    println(
        archivo,
        "2. `cbopt`: óptimo costo-beneficio oficial.",
    )

    println(
        archivo,
        "3. `miuup_personalizado_t26`: trayectoria ",
        "propia de `miuup` y restricción `TATM ≤ 2.6 °C`.",
    )

    println(archivo)

    println(
        archivo,
        "## Comparación para 2100",
    )

    println(archivo)

    println(
        archivo,
        "| Indicador | Unidad | Base | cbopt | Personalizado | Personalizado − base | Personalizado − cbopt |",
    )

    println(
        archivo,
        "|---|---|---:|---:|---:|---:|---:|",
    )

    for fila in eachrow(
        tabla_comparacion_2100_04
    )

        println(
            archivo,
            "| $(fila.indicador) ",
            "| $(fila.unidad) ",
            "| $(round(fila.base, digits = 3)) ",
            "| $(round(fila.cbopt, digits = 3)) ",
            "| $(round(fila.personalizado, digits = 3)) ",
            "| $(round(fila.delta_personalizado_vs_base, digits = 3)) ",
            "| $(round(fila.delta_personalizado_vs_cbopt, digits = 3)) |",
        )
    end

    println(archivo)

    println(
        archivo,
        "## Archivos generados",
    )
        println(
        archivo,
        "- `outputs/figures/04_temperatura_horizonte_completo.png`",
    )

    println(
        archivo,
        "- `outputs/figures/04_emisiones_horizonte_completo.png`",
    )
    
    println(archivo)

    println(
        archivo,
        "- `outputs/tables/04_series_tres_escenarios.csv`",
    )

    println(
        archivo,
        "- `outputs/tables/04_configuracion_tres_escenarios.csv`",
    )

    println(
        archivo,
        "- `outputs/tables/04_hitos_tres_escenarios.csv`",
    )

    println(
        archivo,
        "- `outputs/tables/04_comparacion_2100_tres_escenarios.csv`",
    )

    println(
        archivo,
        "- `outputs/figures/04_temperatura_tres_escenarios.png`",
    )

    println(
        archivo,
        "- `outputs/figures/04_emisiones_tres_escenarios.png`",
    )

    println(
        archivo,
        "- `outputs/figures/04_precio_carbono_tres_escenarios.png`",
    )

    println(
        archivo,
        "- `outputs/figures/04_mitigacion_efectiva_tres_escenarios.png`",
    )

    println(archivo)

    println(
        archivo,
        "## Nota metodológica",
    )

    println(archivo)

    println(
        archivo,
        "No se comparó el parámetro `miuup` entre los ",
        "tres escenarios porque el escenario `base` también ",
        "se define mediante restricciones sobre el precio ",
        "del carbono. En su lugar se comparó la mitigación ",
        "efectiva resultante `MIU`.",
    )
        println(archivo)

    println(
        archivo,
        "Las simulaciones conservan el horizonte completo ",
        "de `$(anio_inicial_horizonte_04)` a ",
        "`$(anio_final_horizonte_04)`. Las gráficas ",
        "principales se limitan a 2200, mientras que las ",
        "figuras de horizonte completo se incluyen únicamente ",
        "como diagnóstico de largo plazo.",
    )

    println(archivo)

    println(
        archivo,
        "Después de 2200, los resultados están cada vez más ",
        "influidos por emisiones negativas sostenidas, límites ",
        "de mitigación y condiciones terminales. Por ello, ",
        "no se interpretan como proyecciones realistas.",
    )

end

@assert isfile(
    ruta_documentacion_04
)


# %% 21. Resultado final

println("\n", "="^76)
println("EXPLORACIÓN DE TRES ESCENARIOS TERMINADA")
println("="^76)

println("\nEscenario base:")

println(
    "  Estado: ",
    resultado_base_04.status,
)

println(
    "  Duración: ",
    round(
        duracion_base_04;
        digits = 2,
    ),
    " segundos",
)

println("\nTablas:")

println("1. ", ruta_series_tres_04)
println("2. ", ruta_configuracion_04)
println("3. ", ruta_hitos_04)
println("4. ", ruta_comparacion_2100_04)

println("\nFiguras:")

println("1. ", ruta_temperatura_04)
println("2. ", ruta_emisiones_04)
println("3. ", ruta_precio_04)
println("4. ", ruta_mitigacion_04)
println("5. ", ruta_temperatura_horizonte_completo_04)
println("6. ", ruta_emisiones_horizonte_completo_04)

println("\nDocumentación:")

println("1. ", ruta_documentacion_04)

println(
    "\nEsta exploración permanece separada ",
    "del resultado principal de la prueba técnica.",
)