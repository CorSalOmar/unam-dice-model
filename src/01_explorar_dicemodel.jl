# ============================================================
# EXPLORACIÓN DE DICEModel.jl
# ============================================================
#
# Objetivos:
#
# 1. Identificar la versión instalada y validar la carga del paquete.
# 2. Revisar la interfaz pública de DICEModel.jl.
# 3. Explorar la estructura DICEParameters.
# 4. Ejecutar el escenario oficial costo-beneficio óptimo.
# 5. Inspeccionar las variables entregadas por el modelo.
# 6. Crear tablas de apoyo para la prueba técnica.
#
# Escenario explorado:
#   cbopt = escenario costo-beneficio óptimo.
#
# ============================================================


# %% 1. Cargar dependencias

using Pkg
using DICEModel
using DataFrames
using CSV
using PrettyTables


# %% 2. Preparar rutas del proyecto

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

println("="^70)
println("EXPLORACIÓN DE DICEModel.jl")
println("="^70)

println("Raíz del proyecto:")
println(RAIZ_PROYECTO)


# %% 3. Funciones auxiliares

"""
    describir_objeto(valor)

Devuelve una descripción breve y segura de un valor, sin imprimir
completamente arreglos grandes ni objetos complejos.
"""
function describir_objeto(valor)

    if valor isa AbstractArray

        dimensiones = join(size(valor), " × ")

        muestra = if isempty(valor)
            "vacío"
        else
            repr(first(valor))
        end

        return (
            clase = "arreglo",
            dimensiones = dimensiones,
            muestra = muestra,
        )

    elseif (
        valor isa Number ||
        valor isa AbstractString ||
        valor isa Symbol ||
        valor isa Bool ||
        valor === missing ||
        valor === nothing
    )

        return (
            clase = "escalar",
            dimensiones = "—",
            muestra = repr(valor),
        )

    else

        return (
            clase = "objeto",
            dimensiones = "—",
            muestra = string(typeof(valor)),
        )

    end
end


"""
    indice_para_anio(anio, anios_modelo)

Busca el índice correspondiente a un año calendario.
"""
function indice_para_anio(
    anio::Integer,
    anios_modelo::AbstractVector{<:Integer},
)::Int

    indice = findfirst(==(anio), anios_modelo)

    if indice === nothing
        error(
            "El año $(anio) no pertenece al horizonte del modelo."
        )
    end

    return indice
end


# %% 4. Identificar la instalación de DICEModel

identificador_paquete = Base.PkgId(DICEModel)

informacion_dependencias = Pkg.dependencies()

informacion_dice = get(
    informacion_dependencias,
    identificador_paquete.uuid,
    nothing,
)

version_dice = if informacion_dice === nothing
    "desconocida"
else
    string(informacion_dice.version)
end

ruta_codigo_dice = pathof(DICEModel)

println("\nINFORMACIÓN DEL PAQUETE")
println("-"^70)

println("Nombre: DICEModel")
println("Versión instalada: ", version_dice)
println("UUID: ", identificador_paquete.uuid)
println("Archivo principal local: ", ruta_codigo_dice)
println("Julia: ", VERSION)
println("Proyecto activo: ", Base.active_project())
println("Depot principal: ", first(DEPOT_PATH))
println("Hilos: ", Threads.nthreads())

@assert ruta_codigo_dice !== nothing
@assert isfile(ruta_codigo_dice)
@assert Base.active_project() !== nothing

println("✓ Instalación local identificada correctamente")


# %% 5. Explorar la interfaz pública

nombres_exportados = sort(
    String.(
        names(
            DICEModel;
            all = false,
            imported = false,
        )
    )
)

println("\nINTERFAZ PÚBLICA")
println("-"^70)

for nombre in nombres_exportados
    println("• ", nombre)
end

exportaciones_esperadas = [
    "DICE2023",
    "DICE2023_NREG",
    "DICEParameters",
    "RICE2023",
    "run_dice",
    "run_dice_scenario",
]

for nombre in exportaciones_esperadas
    @assert nombre in nombres_exportados
end

println("✓ Funciones principales disponibles")


# %% 6. Crear los parámetros predeterminados DICE2023

parametros = DICE2023()

println("\nESTRUCTURA DE PARÁMETROS")
println("-"^70)

println("Tipo: ", typeof(parametros))
println(
    "Número total de campos: ",
    length(fieldnames(typeof(parametros))),
)

println("\nParámetros seleccionados:")

parametros_seleccionados = [
    :tstep,
    :ntsteps,
    :regions,
    :weights,
    :a2base,
    :a3,
    :elasmu,
    :prstp,
    :fco22x,
    :tatm0,
    :yr0,
]

for campo in parametros_seleccionados
    valor = getfield(parametros, campo)

    println(
        rpad(string(campo), 18),
        " = ",
        valor,
    )
end

@assert parametros.tstep == 5
@assert parametros.ntsteps == 81
@assert parametros.regions == ["World"]
@assert parametros.yr0 == 2020

println("✓ Parámetros predeterminados de DICE2023 creados")


# %% 7. Inventariar todos los parámetros

filas_parametros = NamedTuple[]

for campo in fieldnames(typeof(parametros))

    valor = getfield(parametros, campo)
    descripcion = describir_objeto(valor)

    push!(
        filas_parametros,
        (
            parametro = string(campo),
            tipo = string(typeof(valor)),
            clase = descripcion.clase,
            dimensiones = descripcion.dimensiones,
            muestra = descripcion.muestra,
        ),
    )
end

tabla_parametros = DataFrame(filas_parametros)

ruta_parametros = joinpath(
    DIRECTORIO_TABLAS,
    "01_parametros_dice2023.csv",
)

CSV.write(
    ruta_parametros,
    tabla_parametros,
)

println("\nInventario de parámetros guardado en:")
println(ruta_parametros)

println("✓ Inventario de parámetros creado")


# %% 8. Definir los escenarios oficiales conocidos

escenarios_oficiales = DataFrame(
    codigo = [
        "cbopt",
        "t2c",
        "t15c",
        "altdam",
        "parisext",
        "base",
        "r5",
        "r4",
        "r3",
        "r2",
        "r1",
    ],

    descripcion = [
        "Óptimo costo-beneficio",
        "Temperatura máxima de 2 °C",
        "Temperatura máxima de 1.5 °C",
        "Daños climáticos alternativos",
        "Extensión de compromisos de París",
        "Políticas actuales o escenario base",
        "Tasa de descuento de 5 %",
        "Tasa de descuento de 4 %",
        "Tasa de descuento de 3 %",
        "Tasa de descuento de 2 %",
        "Tasa de descuento de 1 %",
    ],
)

println("\nESCENARIOS OFICIALES")
println("-"^70)

pretty_table(escenarios_oficiales)

ruta_escenarios = joinpath(
    DIRECTORIO_TABLAS,
    "01_escenarios_oficiales.csv",
)

CSV.write(
    ruta_escenarios,
    escenarios_oficiales,
)

println("\n✓ Catálogo de escenarios creado")


# %% 9. Ejecutar el escenario costo-beneficio óptimo

println("\nEJECUCIÓN DEL ESCENARIO cbopt")
println("-"^70)

println("Ejecutando optimización...")

resultado_cbopt = run_dice_scenario("cbopt")

println("Estado solucionado: ", resultado_cbopt.solved)
println("Estado del optimizador: ", resultado_cbopt.status)

@assert resultado_cbopt.solved

println("✓ Escenario cbopt resuelto correctamente")


# %% 10. Construir los años calendario

anios_modelo = collect(
    resultado_cbopt.pars.yr0 .+
    resultado_cbopt.times
)

println("\nHORIZONTE TEMPORAL")
println("-"^70)

println("Primer año: ", first(anios_modelo))
println("Último año: ", last(anios_modelo))
println("Número de periodos: ", length(anios_modelo))
println(
    "Separación entre periodos: ",
    anios_modelo[2] - anios_modelo[1],
    " años",
)

@assert first(anios_modelo) == 2020
@assert last(anios_modelo) == 2420
@assert length(anios_modelo) == 81

println("✓ Horizonte temporal identificado")


# %% 11. Verificar dimensiones globales y regionales

println("\nDIMENSIONES DE RESULTADOS")
println("-"^70)

println("ECO2: ", size(resultado_cbopt.ECO2))
println("ECO2_R: ", size(resultado_cbopt.ECO2_R))
println("MIU: ", size(resultado_cbopt.MIU))
println("MIU_R: ", size(resultado_cbopt.MIU_R))
println("TATM: ", size(resultado_cbopt.TATM))
println("CPRICE_R: ", size(resultado_cbopt.CPRICE_R))
println("SCC: ", size(resultado_cbopt.scc))

@assert length(resultado_cbopt.ECO2) == 81
@assert size(resultado_cbopt.ECO2_R) == (81, 1)
@assert length(resultado_cbopt.MIU) == 81
@assert size(resultado_cbopt.MIU_R) == (81, 1)
@assert size(resultado_cbopt.CPRICE_R) == (81, 1)
@assert size(resultado_cbopt.scc) == (81, 1)

println("✓ Dimensión regional única confirmada")


# %% 12. Verificar algunos resultados oficiales

@assert isapprox(
    resultado_cbopt.ECO2[1],
    42.9;
    atol = 0.051,
)

@assert isapprox(
    resultado_cbopt.ECO2[7],
    37.1;
    atol = 0.051,
)

@assert isapprox(
    resultado_cbopt.MIU[1],
    0.05;
    atol = 0.0051,
)

@assert isapprox(
    resultado_cbopt.MIU[7],
    0.39;
    atol = 0.0051,
)

println("\n✓ Resultados básicos coinciden con las pruebas del paquete")


# %% 13. Inventariar todos los campos del resultado

filas_resultados = NamedTuple[]

for campo in keys(resultado_cbopt)

    valor = getproperty(
        resultado_cbopt,
        campo,
    )

    descripcion = describir_objeto(valor)

    push!(
        filas_resultados,
        (
            campo = string(campo),
            tipo = string(typeof(valor)),
            clase = descripcion.clase,
            dimensiones = descripcion.dimensiones,
            muestra = descripcion.muestra,
        ),
    )
end

tabla_campos_resultado = DataFrame(
    filas_resultados
)

sort!(
    tabla_campos_resultado,
    :campo,
)

ruta_campos_resultado = joinpath(
    DIRECTORIO_TABLAS,
    "01_campos_resultado_cbopt.csv",
)

CSV.write(
    ruta_campos_resultado,
    tabla_campos_resultado,
)

println("\nCampos entregados por el modelo:")
println(
    join(
        tabla_campos_resultado.campo,
        ", ",
    )
)

println("\nInventario guardado en:")
println(ruta_campos_resultado)

println("✓ Resultado NamedTuple explorado")


# %% 14. Seleccionar años relevantes

anios_clave = [
    2020,
    2050,
    2100,
    2150,
    2200,
]

indices_clave = [
    indice_para_anio(
        anio,
        anios_modelo,
    )
    for anio in anios_clave
]


# %% 15. Construir una tabla de indicadores

resumen_cbopt = DataFrame(
    anio = anios_clave,

    emisiones_co2_gtco2_anio = round.(
        resultado_cbopt.ECO2[indices_clave];
        digits = 3,
    ),

    mitigacion_porcentaje = round.(
        100 .* resultado_cbopt.MIU[indices_clave];
        digits = 2,
    ),

    temperatura_atmosferica_c = round.(
        resultado_cbopt.TATM[indices_clave];
        digits = 3,
    ),

    concentracion_co2_ppm = round.(
        resultado_cbopt.ppm[indices_clave];
        digits = 2,
    ),

    precio_carbono_2019usd_tco2 = round.(
        resultado_cbopt.CPRICE_R[
            indices_clave,
            1,
        ];
        digits = 2,
    ),

    costo_social_carbono_2019usd_tco2 = round.(
        resultado_cbopt.scc[
            indices_clave,
            1,
        ];
        digits = 2,
    ),

    producto_neto_billones_2019usd = round.(
        resultado_cbopt.Y[indices_clave];
        digits = 3,
    ),

    danos_billones_2019usd = round.(
        resultado_cbopt.DAMAGES[indices_clave];
        digits = 3,
    ),

    costo_abatimiento_billones_2019usd = round.(
        resultado_cbopt.ABATECOST[indices_clave];
        digits = 3,
    ),

    consumo_billones_2019usd = round.(
        resultado_cbopt.C[indices_clave];
        digits = 3,
    ),
)

println("\nRESUMEN DEL ESCENARIO cbopt")
println("-"^70)

pretty_table(resumen_cbopt)

ruta_resumen_cbopt = joinpath(
    DIRECTORIO_TABLAS,
    "01_resumen_cbopt_anios_clave.csv",
)

CSV.write(
    ruta_resumen_cbopt,
    resumen_cbopt,
)

println("\nResumen guardado en:")
println(ruta_resumen_cbopt)

println("✓ Indicadores principales extraídos")


# %% 16. Crear una nota de exploración en Markdown

ruta_nota = joinpath(
    DIRECTORIO_DOCUMENTACION,
    "01_exploracion_dicemodel.md",
)

open(ruta_nota, "w") do archivo

    println(
        archivo,
        "# Exploración inicial de DICEModel.jl",
    )

    println(archivo)

    println(
        archivo,
        "## Entorno",
    )

    println(archivo)

    println(
        archivo,
        "- Versión de Julia: `$(VERSION)`",
    )

    println(
        archivo,
        "- Versión de DICEModel: `$(version_dice)`",
    )

    println(
        archivo,
        "- Ambiente: `Project.toml` del repositorio.",
    )

    println(
        archivo,
        "- DICEModel se cargó correctamente desde el ambiente activo.",
    )

    println(archivo)

    println(
        archivo,
        "## Modelo explorado",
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
        "- Optimización resuelta: `$(resultado_cbopt.solved)`",
    )

    println(
        archivo,
        "- Estado: `$(resultado_cbopt.status)`",
    )

    println(
        archivo,
        "- Periodos: `$(length(anios_modelo))`",
    )

    println(
        archivo,
        "- Horizonte: `$(first(anios_modelo))–$(last(anios_modelo))`",
    )

    println(
        archivo,
        "- Regiones: `$(join(resultado_cbopt.pars.regions, ", "))`",
    )

    println(archivo)

    println(
        archivo,
        "## Archivos generados",
    )

    println(archivo)

    println(
        archivo,
        "- `outputs/tables/01_parametros_dice2023.csv`",
    )

    println(
        archivo,
        "- `outputs/tables/01_escenarios_oficiales.csv`",
    )

    println(
        archivo,
        "- `outputs/tables/01_campos_resultado_cbopt.csv`",
    )

    println(
        archivo,
        "- `outputs/tables/01_resumen_cbopt_anios_clave.csv`",
    )

    println(archivo)

    println(
        archivo,
        "## Observaciones",
    )

    println(archivo)

    println(
        archivo,
        "- DICE se representa internamente como un modelo regional ",
        "con una sola región denominada `World`.",
    )

    println(
        archivo,
        "- Las variables agregadas son vectores temporales.",
    )

    println(
        archivo,
        "- Las variables terminadas en `_R` incluyen explícitamente ",
        "la dimensión regional.",
    )

    println(
        archivo,
        "- Los resultados se entregan como una tupla nombrada.",
    )

    println(
        archivo,
        "- Los parámetros originales también se conservan en ",
        "`resultado.pars`.",
    )

end

println("\nNota de exploración guardada en:")
println(ruta_nota)

println("✓ Documentación generada")


# %% 17. Resultado final

println("\n", "="^70)
println("EXPLORACIÓN TERMINADA CORRECTAMENTE")
println("="^70)

println("\nArchivos creados:")

println("1. ", ruta_parametros)
println("2. ", ruta_escenarios)
println("3. ", ruta_campos_resultado)
println("4. ", ruta_resumen_cbopt)
println("5. ", ruta_nota)

println(
    "\nDICEModel.jl está listo para definir ",
    "el escenario de referencia y la modificación.",
)