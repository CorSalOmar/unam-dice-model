# ============================================================
# EJECUCIÓN COMPLETA DE LA PRUEBA TÉCNICA
# ============================================================
#
# Este archivo reproduce el flujo principal:
#
# 00. Verificar el ambiente.
# 01. Explorar DICEModel.jl y el escenario cbopt.
# 02. Ejecutar los escenarios de referencia y modificado.
# 03. Analizar resultados y generar figuras.
#
# Cada script se ejecuta en un proceso Julia independiente
# para evitar conflictos entre constantes globales.
#
# Uso:
#
# julia --project=. src/run_all.jl
#
# ============================================================


using Pkg


# %% 1. Configuración

const RAIZ_PROYECTO_RUN = realpath(
    joinpath(@__DIR__, "..")
)

const DIRECTORIO_SRC_RUN = joinpath(
    RAIZ_PROYECTO_RUN,
    "src",
)

const ARCHIVOS_AMBIENTE_RUN = [
    joinpath(
        RAIZ_PROYECTO_RUN,
        "Project.toml",
    ),

    joinpath(
        RAIZ_PROYECTO_RUN,
        "Manifest.toml",
    ),
]


for ruta in ARCHIVOS_AMBIENTE_RUN

    @assert isfile(ruta) """
    No se encontró un archivo requerido del ambiente:

    $(ruta)
    """
end


# Permite usar GR sin una pantalla disponible.
if !isinteractive() && !haskey(ENV, "GKSwstype")
    ENV["GKSwstype"] = "100"
end


println("="^72)
println("PIPELINE REPRODUCIBLE — PRUEBA TÉCNICA DICE")
println("="^72)

println("\nRaíz del proyecto:")
println("  ", RAIZ_PROYECTO_RUN)

println("\nVersión de Julia:")
println("  ", VERSION)


# %% 2. Activar e instanciar el ambiente

println("\n", "-"^72)
println("ACTIVANDO EL AMBIENTE")
println("-"^72)

Pkg.activate(
    RAIZ_PROYECTO_RUN
)

Pkg.instantiate()
Pkg.precompile()

println("\nAmbiente activo:")
println("  ", Base.active_project())


# %% 3. Definir los scripts principales

const SCRIPTS_PRINCIPALES_RUN = [
    "00_check_environment.jl",
    "01_explorar_dicemodel.jl",
    "02_ejecutar_escenarios.jl",
    "03_analizar_y_graficar.jl",
]


# %% 4. Función de ejecución

"""
    ejecutar_script_run(nombre)

Ejecuta un script Julia en un proceso independiente,
utilizando el ambiente de la raíz del repositorio.
"""
function ejecutar_script_run(
    nombre::AbstractString,
)::Nothing

    ruta_script = joinpath(
        DIRECTORIO_SRC_RUN,
        nombre,
    )

    @assert isfile(ruta_script) """
    No se encontró el script:

    $(ruta_script)
    """

    println("\n", "="^72)
    println("EJECUTANDO: ", nombre)
    println("="^72)

    comando = `$(Base.julia_cmd()) --startup-file=no --project=$(RAIZ_PROYECTO_RUN) $(ruta_script)`

    cd(
        RAIZ_PROYECTO_RUN,
    ) do

        run(comando)
    end

    println("\n✓ Completado: ", nombre)

    return nothing
end


# %% 5. Ejecutar el pipeline

for script in SCRIPTS_PRINCIPALES_RUN
    ejecutar_script_run(script)
end


# %% 6. Comprobar salidas principales

const SALIDAS_REQUERIDAS_RUN = [
    joinpath(
        RAIZ_PROYECTO_RUN,
        "docs",
        "01_exploracion_dicemodel.md",
    ),

    joinpath(
        RAIZ_PROYECTO_RUN,
        "docs",
        "02_ejecucion_escenarios.md",
    ),

    joinpath(
        RAIZ_PROYECTO_RUN,
        "docs",
        "03_resultados_comparativos.md",
    ),

    joinpath(
        RAIZ_PROYECTO_RUN,
        "outputs",
        "tables",
        "02_series_escenarios.csv",
    ),

    joinpath(
        RAIZ_PROYECTO_RUN,
        "outputs",
        "tables",
        "03_hitos_comparativos.csv",
    ),

    joinpath(
        RAIZ_PROYECTO_RUN,
        "outputs",
        "figures",
        "03_temperatura_atmosferica.png",
    ),

    joinpath(
        RAIZ_PROYECTO_RUN,
        "outputs",
        "figures",
        "03_emisiones_co2.png",
    ),

    joinpath(
        RAIZ_PROYECTO_RUN,
        "outputs",
        "figures",
        "03_precio_carbono.png",
    ),

    joinpath(
        RAIZ_PROYECTO_RUN,
        "outputs",
        "figures",
        "03_trayectoria_miuup.png",
    ),
]


println("\n", "-"^72)
println("COMPROBANDO SALIDAS")
println("-"^72)

for ruta in SALIDAS_REQUERIDAS_RUN

    @assert isfile(ruta) """
    No se generó la salida esperada:

    $(ruta)
    """

    tamano_bytes = filesize(ruta)

    @assert tamano_bytes > 0 """
    La salida existe, pero está vacía:

    $(ruta)
    """

    println(
        "✓ ",
        relpath(
            ruta,
            RAIZ_PROYECTO_RUN,
        ),
        " — ",
        tamano_bytes,
        " bytes",
    )
end


# %% 7. Resultado final

println("\n", "="^72)
println("PIPELINE TERMINADO CORRECTAMENTE")
println("="^72)

println(
    "\nSe ejecutaron ",
    length(SCRIPTS_PRINCIPALES_RUN),
    " scripts.",
)

println(
    "Se verificaron ",
    length(SALIDAS_REQUERIDAS_RUN),
    " salidas.",
)

println(
    "\nLos resultados están listos.",
)