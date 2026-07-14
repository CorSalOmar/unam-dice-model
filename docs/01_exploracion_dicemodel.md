# Exploración inicial de DICEModel.jl

## Entorno

- Versión de Julia: `1.10.11`
- Versión de DICEModel: `0.2.1`
- Proyecto activo: `d:\PruebasTecnicas\unam-dice-model\Project.toml`
- Código fuente local: `D:\Julia\depot\packages\DICEModel\YiTQJ\src\DICEModel.jl`

## Modelo explorado

Se ejecutó el escenario oficial `cbopt`, correspondiente al óptimo costo-beneficio.

- Optimización resuelta: `true`
- Estado: `LOCALLY_SOLVED`
- Periodos: `81`
- Horizonte: `2020–2420`
- Regiones: `World`

## Archivos generados

- `outputs/tables/01_parametros_dice2023.csv`
- `outputs/tables/01_escenarios_oficiales.csv`
- `outputs/tables/01_campos_resultado_cbopt.csv`
- `outputs/tables/01_resumen_cbopt_anios_clave.csv`

## Observaciones

- DICE se representa internamente como un modelo regional con una sola región denominada `World`.
- Las variables agregadas son vectores temporales.
- Las variables terminadas en `_R` incluyen explícitamente la dimensión regional.
- Los resultados se entregan como una tupla nombrada.
- Los parámetros originales también se conservan en `resultado.pars`.
