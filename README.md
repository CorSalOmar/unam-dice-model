# Prueba técnica UNAM — DICEModel.jl

Ejercicio técnico para la postulación al puesto de **asistente de investigación en modelación geoespacial**.

El proyecto reproduce un escenario oficial de DICE2023 y lo compara con una simulación personalizada que modifica explícitamente la trayectoria permitida de mitigación e impone una restricción de temperatura.

## Objetivo

Evaluar las diferencias climáticas y económicas entre:

1. El escenario oficial `cbopt` de DICEModel.jl.
2. Una simulación personalizada con:
   - una fórmula propia para `miuup`;
   - una restricción atmosférica de `TATM ≤ 2.6 °C`.

DICEModel.jl es una implementación en Julia/JuMP del modelo integrado clima-economía DICE/RICE.

Repositorio del modelo:

<https://github.com/sylvaticus/DICEModel.jl>

## Escenario de referencia

La simulación oficial se ejecuta mediante:

```julia
run_dice_scenario("cbopt")
```

`cbopt` representa el escenario de optimización costo-beneficio de DICE2023.

## Escenario personalizado

La trayectoria del límite superior de mitigación se define como:

```text
miuup[t] = min(0.05 + 0.07 × (t − 1), 1.10)
```

donde:

- `t = 1` corresponde a 2020;
- cada periodo representa cinco años;
- el límite parte de 5 %;
- aumenta siete puntos porcentuales por periodo;
- alcanza un máximo de 110 %.

`miuup` representa el límite superior permitido para la tasa de mitigación. La mitigación efectiva continúa siendo determinada por la optimización.

La simulación también impone:

```text
TATM ≤ 2.6 °C
```

El valor de 2.6 °C se deriva de los últimos dos dígitos del año de titulación: 2026.

## Resultados principales

El modelo se resuelve con 81 periodos quinquenales entre 2020 y 2420.

| Indicador | `cbopt` | Personalizado |
|---|---:|---:|
| Temperatura máxima | 2.601 °C | 2.600 °C |
| Año de temperatura máxima | 2110 | 2110 |
| Emisiones en 2100 | 15.892 GtCO₂/año | 15.218 GtCO₂/año |
| Mitigación en 2100 | 84.004 % | 84.680 % |
| Precio del carbono en 2100 | 370.655 USD 2019/tCO₂ | 375.443 USD 2019/tCO₂ |
| Primer año con emisiones no positivas | 2120 | 2120 |

La diferencia térmica es pequeña porque el escenario oficial `cbopt` ya alcanza un máximo muy próximo al límite impuesto.

## Horizonte de análisis

Las simulaciones conservan el horizonte completo de DICE2023:

```text
2020–2420
```

Las figuras principales se limitan a:

```text
2020–2200
```

Esta selección es únicamente visual. Después de 2200 las trayectorias están cada vez más influidas por emisiones negativas sostenidas, límites de mitigación y condiciones terminales del modelo.

## Ambiente reproducible

El ambiente está definido por:

```text
Project.toml
Manifest.toml
```

Versiones principales:

```text
Julia       1.10.11
DICEModel   0.2.1
```

El `Manifest.toml` conserva las versiones exactas de todas las dependencias.

## Reproducción rápida

Después de clonar el repositorio, entra en su directorio:

```powershell
cd unam-dice-model
```

Instancia y precompila el ambiente:

```powershell
julia --project=. -e 'using Pkg; Pkg.instantiate(); Pkg.precompile()'
```

Ejecuta el flujo completo:

```powershell
julia --project=. "src\run_all.jl"
```

El pipeline:

1. verifica el ambiente;
2. explora la interfaz de DICEModel.jl;
3. ejecuta `cbopt`;
4. ejecuta el escenario personalizado;
5. calcula indicadores comparativos;
6. genera tablas;
7. genera las figuras.

## Ejecución manual

También es posible ejecutar cada etapa por separado:

```powershell
julia --project=. "src\00_check_environment.jl"
julia --project=. "src\01_explorar_dicemodel.jl"
julia --project=. "src\02_ejecutar_escenarios.jl"
julia --project=. "src\03_analizar_y_graficar.jl"
```

## Estructura

```text
unam-dice-model/
├── data/
│   ├── raw/
│   └── processed/
├── docs/
├── outputs/
│   ├── figures/
│   └── tables/
├── report/
├── src/
├── .gitattributes
├── .gitignore
├── Manifest.toml
├── Project.toml
└── README.md
```

### Scripts principales

```text
src/00_check_environment.jl
src/01_explorar_dicemodel.jl
src/02_ejecutar_escenarios.jl
src/03_analizar_y_graficar.jl
src/run_all.jl
```

### Figuras principales

```text
outputs/figures/03_temperatura_atmosferica.png
outputs/figures/03_emisiones_co2.png
```

### Figuras complementarias

```text
outputs/figures/03_precio_carbono.png
outputs/figures/03_trayectoria_miuup.png
```

## Rama exploratoria

La rama:

```text
exploracion/tres-escenarios
```

añade el escenario oficial `base` como referencia contextual y compara:

```text
base
cbopt
escenario personalizado
```

Esta exploración no sustituye la comparación principal de la prueba técnica.

## Limitaciones

- Ipopt reporta soluciones `LOCALLY_SOLVED`. No garantiza un óptimo global.
- `miuup` es un límite superior, no la mitigación efectiva.
- La diferencia térmica frente a `cbopt` es pequeña porque el escenario oficial ya se aproxima a 2.6 °C.
- DICE representa el clima y la economía mundial mediante relaciones agregadas.
- Los resultados de muy largo plazo dependen de emisiones negativas, límites del modelo y condiciones terminales.
- Las simulaciones no deben interpretarse como pronósticos deterministas.

## Atribución

Este ejercicio utiliza DICEModel.jl y no modifica el código fuente del paquete. Las simulaciones personalizadas se implementan mediante su interfaz pública `run_dice`.