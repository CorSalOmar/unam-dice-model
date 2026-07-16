# ============================================================
# VERIFICACIÓN PORTABLE DEL ENTORNO
# ============================================================

using Pkg


# Configuración no interactiva para el backend gráfico GR.
# Evita errores en terminales, servidores o automatizaciones
# sin una interfaz gráfica disponible.
if !isinteractive() && !haskey(ENV, "GKSwstype")
    ENV["GKSwstype"] = "100"
end


const RAIZ_PROYECTO = realpath(
    joinpath(@__DIR__, "..")
)

const PROYECTO_ACTIVO =
    Base.active_project()


println("="^72)
println("VERIFICACIÓN DEL ENTORNO — PRUEBA TÉCNICA DICE")
println("="^72)

println("\nVersión de Julia:")
println("  ", VERSION)

println("\nRaíz del proyecto:")
println("  ", RAIZ_PROYECTO)

println("\nProyecto activo:")
println("  ", PROYECTO_ACTIVO)

println("\nDirectorio de trabajo:")
println("  ", pwd())

println("\nDepósito principal de Julia:")
println("  ", first(DEPOT_PATH))

println("\nNúmero de hilos:")
println("  ", Threads.nthreads())


# Verificaciones generales y portables.

@assert VERSION >= v"1.10" """
Se requiere Julia 1.10 o posterior.
"""

@assert PROYECTO_ACTIVO !== nothing """
No hay un ambiente de Julia activo.

Ejecute el script mediante:

julia --project=. src/00_check_environment.jl
"""

@assert isfile(PROYECTO_ACTIVO) """
No se encontró el archivo del proyecto activo:

$(PROYECTO_ACTIVO)
"""

@assert samefile(
    RAIZ_PROYECTO,
    dirname(PROYECTO_ACTIVO),
) """
El ambiente activo no corresponde a la raíz del repositorio.

Proyecto esperado:
$(RAIZ_PROYECTO)

Proyecto activo:
$(dirname(PROYECTO_ACTIVO))
"""

@assert !isempty(DEPOT_PATH) """
DEPOT_PATH está vacío.
"""

@assert isdir(first(DEPOT_PATH)) """
El depósito principal de Julia no existe:

$(first(DEPOT_PATH))
"""


println("\nDEPENDENCIAS DEL PROYECTO")
println("-"^72)

Pkg.status()


println("\nCARGA DE PAQUETES")
println("-"^72)

using DICEModel
println("DICEModel: OK")

using JuMP
println("JuMP: OK")

using Ipopt
println("Ipopt: OK")

using DataFrames
println("DataFrames: OK")

using CSV
println("CSV: OK")

using Plots
println("Plots: OK")

using PrettyTables
println("PrettyTables: OK")


println("\n", "="^72)
println("ENTORNO LISTO PARA LA PRUEBA TÉCNICA")
println("="^72)