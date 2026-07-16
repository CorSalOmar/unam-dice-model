# ============================================================
# EJECUCIÓN DE ESCENARIOS DICE2023
# ============================================================
#
# Simulación de referencia:
#   Escenario oficial cbopt.
#
# Simulación modificada:
#   1. Trayectoria propia para el límite superior de
#      mitigación miuup.
#   2. Restricción de temperatura atmosférica:
#      TATM <= 2.6 °C.
#
# Fórmula:
#   miuup[t] = min(0.05 + 0.07 * (t - 1), 1.10)
#
# ============================================================


# %% 1. Dependencias

using DICEModel
using DataFrames
using CSV
using PrettyTables


# %% 2. Rutas

const RAIZ_PROYECTO = normpath(
    joinpath(@__DIR__, "..")
)

const DIRECTORIO_TABLAS = joinpath(
    RAIZ_PROYECTO,
    "outputs",
    "tables",
)

const DIRECTORIO_DOCUMENTACION = joinpath(
    RAIZ_PROYECTO,
    "docs",
)

mkpath(DIRECTORIO_TABLAS)
mkpath(DIRECTORIO_DOCUMENTACION)


# %% 3. Configuración del experimento

const CODIGO_REFERENCIA =
    "cbopt"

const NOMBRE_REFERENCIA =
    "Óptimo costo-beneficio"


# El límite de temperatura se deriva del año de titulación
# de acuerdo con las instrucciones de la convocatoria.

const ANIO_TITULACION =
    2026

const ULTIMOS_DOS_DIGITOS_TITULACION =
    mod(
        ANIO_TITULACION,
        100,
    )

const LIMITE_TEMPERATURA_C =
    ULTIMOS_DOS_DIGITOS_TITULACION /
    10.0

@assert LIMITE_TEMPERATURA_C == 2.6


const CODIGO_MODIFICADO =
    "miuup_personalizado_t26"

const NOMBRE_MODIFICADO =
    "Mitigación personalizada y límite de $(LIMITE_TEMPERATURA_C) °C"


const MIUUP_INICIAL =
    0.05

const INCREMENTO_MIUUP_POR_PERIODO =
    0.07

const MIUUP_MAXIMO =
    1.10

const TOLERANCIA_RESTRICCION_C =
    1e-5


println("="^72)
println("EJECUCIÓN DE ESCENARIOS DICE2023")
println("="^72)

println("\nEscenario de referencia:")
println("  ", NOMBRE_REFERENCIA)

println("\nEscenario modificado:")
println("  ", NOMBRE_MODIFICADO)

println("\nRestricción:")
println(
    "  TATM <= ",
    LIMITE_TEMPERATURA_C,
    " °C",
)


# %% 4. Funciones auxiliares

"""
    vector_region_unica(valor)

Convierte un vector o una matriz temporal de una sola región
en un vector convencional.
"""
function vector_region_unica(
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
    validar_resultado(nombre, resultado)

Comprueba que el escenario haya sido resuelto y que sus
principales series tengan valores finitos.
"""
function validar_resultado(
    nombre::AbstractString,
    resultado,
)::Nothing

    println("\nValidando: ", nombre)

    @assert resultado.solved
    @assert length(resultado.times) == 81
    @assert length(resultado.TATM) == 81
    @assert length(resultado.ECO2) == 81
    @assert length(resultado.MIU) == 81

    @assert all(isfinite, resultado.TATM)
    @assert all(isfinite, resultado.ECO2)
    @assert all(isfinite, resultado.MIU)
    @assert all(isfinite, resultado.Y)
    @assert all(isfinite, resultado.C)
    @assert all(isfinite, resultado.DAMAGES)

    println("  Resuelto: ", resultado.solved)
    println("  Estado: ", resultado.status)
    println("  Periodos: ", length(resultado.times))
    println("  ✓ Resultado válido")

    return nothing
end


"""
    construir_tabla(resultado, codigo, nombre)

Transforma las principales salidas del modelo en una tabla
temporal reproducible.
"""
function construir_tabla(
    resultado,
    codigo::AbstractString,
    nombre::AbstractString,
)::DataFrame

    numero_periodos = length(
        resultado.times
    )

    anios = Int.(
        resultado.pars.yr0 .+
        collect(resultado.times)
    )

    miuup = vector_region_unica(
        resultado.pars.miuup
    )

    precio_carbono = vector_region_unica(
        resultado.CPRICE_R
    )

    costo_social_carbono =
        vector_region_unica(
            resultado.scc
        )

    danos_fraccion = (
        resultado.DAMAGES ./
        resultado.YGROSS
    )

    return DataFrame(
        codigo = fill(
            String(codigo),
            numero_periodos,
        ),

        escenario = fill(
            String(nombre),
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
    seleccionar_anios(tabla, anios)

Extrae años específicos respetando el orden solicitado.
"""
function seleccionar_anios(
    tabla::DataFrame,
    anios::AbstractVector{<:Integer},
)::DataFrame

    indices = Int[]

    for anio in anios

        indice = findfirst(
            ==(anio),
            tabla.anio,
        )

        if indice === nothing
            error(
                "No se encontró el año $(anio)."
            )
        end

        push!(indices, indice)
    end

    return tabla[indices, :]
end

"""
    calcular_miuup_personalizado(t)

Calcula el límite superior permitido para la tasa de
mitigación en el periodo temporal `t`.

La trayectoria:

1. Parte de 5 %.
2. Aumenta 7 puntos porcentuales por periodo quinquenal.
3. Se limita a un máximo de 110 %.

Fórmula:

miuup[t] = min(0.05 + 0.07 * (t - 1), 1.10)
"""
function calcular_miuup_personalizado(
    t::Integer,
)::Float64

    @assert t >= 1

    return min(
        MIUUP_INICIAL +
        INCREMENTO_MIUUP_POR_PERIODO *
        (t - 1),

        MIUUP_MAXIMO,
    )
end


# %% 5. Construir la trayectoria personalizada de miuup

parametros_predeterminados =
    DICE2023()

indices_temporales = collect(
    parametros_predeterminados.tidx
)

anios_modelo = Int.(
    parametros_predeterminados.yr0 .+
    collect(
        parametros_predeterminados.times
    )
)

miuup_personalizado =
    calcular_miuup_personalizado.(
        indices_temporales
    )

# Se representa explícitamente como periodos × regiones.
miuup_personalizado_matriz = reshape(
    miuup_personalizado,
    :,
    1,
)

@assert length(
    miuup_personalizado
) == 81

@assert isapprox(
    first(miuup_personalizado),
    MIUUP_INICIAL;
    atol = 1e-12,
)

@assert isapprox(
    maximum(miuup_personalizado),
    MIUUP_MAXIMO;
    atol = 1e-12,
)

@assert all(
    diff(miuup_personalizado) .>= 0
)

@assert all(
    miuup_personalizado .<=
    MIUUP_MAXIMO
)

@assert isapprox(
    calcular_miuup_personalizado(1),
    MIUUP_INICIAL;
    atol = 1e-12,
)

println("\nTRAYECTORIA PERSONALIZADA DE MIUUP")
println("-"^72)

println(
    "Fórmula: min(0.05 + 0.07 × (t - 1), 1.10)"
)

println(
    "Valor en 2020: ",
    first(miuup_personalizado),
)

println(
    "Valor máximo: ",
    maximum(miuup_personalizado),
)

anio_miuup_uno = anios_modelo[
    findfirst(
        >=(1.0),
        miuup_personalizado,
    )
]

println(
    "Primer año con miuup >= 1.0: ",
    anio_miuup_uno,
)


# %% 6. Ejecutar escenario oficial de referencia

println("\n", "-"^72)
println("EJECUTANDO ESCENARIO DE REFERENCIA")
println("-"^72)

inicio_referencia = time()

resultado_referencia =
    run_dice_scenario(
        CODIGO_REFERENCIA
    )

duracion_referencia =
    time() - inicio_referencia

validar_resultado(
    NOMBRE_REFERENCIA,
    resultado_referencia,
)

println(
    "Duración: ",
    round(
        duracion_referencia;
        digits = 2,
    ),
    " segundos",
)


# %% 7. Ejecutar escenario modificado

println("\n", "-"^72)
println("EJECUTANDO ESCENARIO MODIFICADO")
println("-"^72)

restricciones_modificadas = Dict(
    "TATM" => (
        "<=",
        LIMITE_TEMPERATURA_C,
    )
)

inicio_modificado = time()

resultado_modificado = run_dice(
    miuup = miuup_personalizado_matriz,
    bounds = restricciones_modificadas,
)

duracion_modificado =
    time() - inicio_modificado

validar_resultado(
    NOMBRE_MODIFICADO,
    resultado_modificado,
)

println(
    "Duración: ",
    round(
        duracion_modificado;
        digits = 2,
    ),
    " segundos",
)


# %% 8. Verificar que se aplicaron los cambios

miuup_resultado_modificado =
    vector_region_unica(
        resultado_modificado.pars.miuup
    )

@assert all(
    isapprox.(
        miuup_resultado_modificado,
        miuup_personalizado;
        atol = 1e-12,
    )
)

temperatura_maxima_modificada =
    maximum(
        resultado_modificado.TATM
    )

indice_temperatura_maxima =
    argmax(
        resultado_modificado.TATM
    )

anio_temperatura_maxima =
    anios_modelo[
        indice_temperatura_maxima
    ]

@assert (
    temperatura_maxima_modificada <=
    LIMITE_TEMPERATURA_C +
    TOLERANCIA_RESTRICCION_C
)

println("\nVERIFICACIÓN DEL ESCENARIO MODIFICADO")
println("-"^72)

println(
    "Trayectoria miuup aplicada: sí"
)

println(
    "Límite de temperatura: ",
    LIMITE_TEMPERATURA_C,
    " °C",
)

println(
    "Temperatura máxima obtenida: ",
    round(
        temperatura_maxima_modificada;
        digits = 4,
    ),
    " °C",
)

println(
    "Año de temperatura máxima: ",
    anio_temperatura_maxima,
)

println("✓ Cambios aplicados correctamente")


# %% 9. Construir tablas completas

tabla_referencia = construir_tabla(
    resultado_referencia,
    CODIGO_REFERENCIA,
    NOMBRE_REFERENCIA,
)

tabla_modificada = construir_tabla(
    resultado_modificado,
    CODIGO_MODIFICADO,
    NOMBRE_MODIFICADO,
)

tabla_series = vcat(
    tabla_referencia,
    tabla_modificada,
)

@assert nrow(tabla_referencia) == 81
@assert nrow(tabla_modificada) == 81
@assert nrow(tabla_series) == 162


# %% 10. Guardar series completas

ruta_series = joinpath(
    DIRECTORIO_TABLAS,
    "02_series_escenarios.csv",
)

CSV.write(
    ruta_series,
    tabla_series,
)


# %% 11. Comparar las trayectorias de miuup

miuup_referencia = vector_region_unica(
    resultado_referencia.pars.miuup
)

tabla_miuup = DataFrame(
    anio = anios_modelo,

    miuup_referencia =
        miuup_referencia,

    miuup_personalizado =
        miuup_personalizado,

    diferencia = (
        miuup_personalizado .-
        miuup_referencia
    ),
)

ruta_miuup = joinpath(
    DIRECTORIO_TABLAS,
    "02_trayectorias_miuup.csv",
)

CSV.write(
    ruta_miuup,
    tabla_miuup,
)


# %% 12. Configuración de escenarios

temperatura_maxima_referencia =
    maximum(
        resultado_referencia.TATM
    )

anio_maximo_referencia =
    tabla_referencia.anio[
        argmax(
            resultado_referencia.TATM
        )
    ]

tabla_configuracion = DataFrame(
    codigo = [
        CODIGO_REFERENCIA,
        CODIGO_MODIFICADO,
    ],

    escenario = [
        NOMBRE_REFERENCIA,
        NOMBRE_MODIFICADO,
    ],

    origen = [
        "Escenario oficial",
        "Simulación personalizada",
    ],

    formula_miuup = [
        "Predeterminada de DICE2023",
        "min(0.05 + 0.07*(t-1), 1.10)",
    ],

    limite_temperatura_c = [
        missing,
        LIMITE_TEMPERATURA_C,
    ],

    resuelto = [
        resultado_referencia.solved,
        resultado_modificado.solved,
    ],

    estado = [
        string(
            resultado_referencia.status
        ),

        string(
            resultado_modificado.status
        ),
    ],

    temperatura_maxima_c = [
        temperatura_maxima_referencia,
        temperatura_maxima_modificada,
    ],

    anio_temperatura_maxima = [
        anio_maximo_referencia,
        anio_temperatura_maxima,
    ],

    duracion_segundos = [
        duracion_referencia,
        duracion_modificado,
    ],
)

ruta_configuracion = joinpath(
    DIRECTORIO_TABLAS,
    "02_configuracion_escenarios.csv",
)

CSV.write(
    ruta_configuracion,
    tabla_configuracion,
)

println("\nCONFIGURACIÓN DE ESCENARIOS")
println("-"^72)

pretty_table(
    tabla_configuracion
)


# %% 13. Resumen para años clave

anios_clave = [
    2020,
    2050,
    2100,
    2150,
    2200,
]

referencia_clave = seleccionar_anios(
    tabla_referencia,
    anios_clave,
)

modificada_clave = seleccionar_anios(
    tabla_modificada,
    anios_clave,
)

columnas_resumen = [
    :codigo,
    :escenario,
    :anio,
    :limite_mitigacion_miuup,
    :mitigacion_optima_porcentaje,
    :emisiones_co2_gtco2_anio,
    :temperatura_atmosferica_c,
    :concentracion_co2_ppm,
    :precio_carbono_2019usd_tco2,
    :danos_billones_2019usd,
    :producto_final_billones_2019usd,
    :consumo_billones_2019usd,
]

tabla_resumen = vcat(
    select(
        referencia_clave,
        columnas_resumen,
    ),

    select(
        modificada_clave,
        columnas_resumen,
    ),
)

ruta_resumen = joinpath(
    DIRECTORIO_TABLAS,
    "02_resumen_anios_clave.csv",
)

CSV.write(
    ruta_resumen,
    tabla_resumen,
)

println("\nRESUMEN DE AÑOS CLAVE")
println("-"^72)

pretty_table(
    tabla_resumen
)


# %% 14. Documentación automática

ruta_documentacion = joinpath(
    DIRECTORIO_DOCUMENTACION,
    "02_ejecucion_escenarios.md",
)

open(
    ruta_documentacion,
    "w",
) do archivo

    println(
        archivo,
        "# Ejecución de escenarios DICE2023",
    )

    println(archivo)

    println(
        archivo,
        "## Escenario de referencia",
    )

    println(archivo)

    println(
        archivo,
        "Se ejecutó el escenario oficial `cbopt`, ",
        "correspondiente al óptimo costo-beneficio.",
    )

    println(archivo)

    println(
        archivo,
        "- Estado: `$(resultado_referencia.status)`",
    )

    println(
        archivo,
        "- Temperatura máxima: ",
        "`$(round(temperatura_maxima_referencia, digits = 4)) °C`",
    )

    println(
        archivo,
        "- Año del máximo: `$(anio_maximo_referencia)`",
    )

    println(archivo)

    println(
        archivo,
        "## Escenario modificado",
    )

    println(archivo)

    println(
        archivo,
        "La trayectoria del límite superior de mitigación ",
        "se definió mediante:",
    )

    println(archivo)

    println(
        archivo,
        "`miuup[t] = min(0.05 + 0.07 × (t - 1), 1.10)`",
    )

    println(archivo)

    println(
        archivo,
        "También se impuso la restricción:",
    )

    println(archivo)

    println(
        archivo,
        "`TATM ≤ 2.6 °C`",
    )

    println(archivo)

    println(
        archivo,
        "- Estado: `$(resultado_modificado.status)`",
    )

    println(
        archivo,
        "- Temperatura máxima: ",
        "`$(round(temperatura_maxima_modificada, digits = 4)) °C`",
    )

    println(
        archivo,
        "- Año del máximo: `$(anio_temperatura_maxima)`",
    )

    println(archivo)

    println(
        archivo,
        "## Interpretación",
    )

    println(archivo)

    println(
        archivo,
        "`miuup` representa el límite superior permitido ",
        "para la tasa de mitigación. La trayectoria efectiva ",
        "de mitigación continúa siendo determinada por la ",
        "optimización del modelo.",
    )

    println(archivo)

    println(
        archivo,
        "El límite de $(LIMITE_TEMPERATURA_C) °C ",
        "corresponde a los últimos dos dígitos del ",
        "año de titulación, $(ANIO_TITULACION).",
    )

    println(archivo)

    println(
        archivo,
        "## Archivos generados",
    )

    println(archivo)

    println(
        archivo,
        "- `outputs/tables/02_series_escenarios.csv`",
    )

    println(
        archivo,
        "- `outputs/tables/02_trayectorias_miuup.csv`",
    )

    println(
        archivo,
        "- `outputs/tables/02_configuracion_escenarios.csv`",
    )

    println(
        archivo,
        "- `outputs/tables/02_resumen_anios_clave.csv`",
    )

end

@assert isfile(ruta_documentacion)


# %% 15. Resultado final

println("\n", "="^72)
println("ESCENARIOS EJECUTADOS CORRECTAMENTE")
println("="^72)

println("\nArchivos generados:")

println("1. ", ruta_series)
println("2. ", ruta_miuup)
println("3. ", ruta_configuracion)
println("4. ", ruta_resumen)
println("5. ", ruta_documentacion)

println("\nTemperaturas máximas:")

println(
    "Referencia: ",
    round(
        temperatura_maxima_referencia;
        digits = 4,
    ),
    " °C",
)

println(
    "Modificado: ",
    round(
        temperatura_maxima_modificada;
        digits = 4,
    ),
    " °C",
)

println(
    "\nLa fase 02 correcta está lista para ",
    "la comparación y las gráficas.",
)