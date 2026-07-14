using Pkg

println("="^60)
println("UNAM DICE MODEL — ENVIRONMENT CHECK")
println("="^60)

println("Julia version: ", VERSION)
println("Active project: ", Base.active_project())
println("Working directory: ", pwd())
println("Primary depot: ", first(DEPOT_PATH))
println("Threads: ", Threads.nthreads())

println("\nProject dependencies:")
Pkg.status()

println("\nLoading packages...")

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

@assert VERSION >= v"1.10"
@assert Base.active_project() !== nothing
@assert isfile(Base.active_project())

expected_depot = normpath(raw"D:\Julia\depot")
current_depot = normpath(first(DEPOT_PATH))

@assert current_depot == expected_depot

println("\n", "="^60)
println("ENVIRONMENT READY FOR THE TECHNICAL TEST")
println("="^60)
