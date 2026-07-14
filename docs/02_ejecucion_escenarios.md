# Ejecución de escenarios DICE2023

## Fecha

`2026-07-13 21:14`

## Escenario de referencia

Se ejecutó el escenario oficial `cbopt`, correspondiente al óptimo costo-beneficio.

- Estado: `LOCALLY_SOLVED`
- Temperatura máxima: `2.6011 °C`
- Año del máximo: `2110`

## Escenario modificado

La trayectoria del límite superior de mitigación se definió mediante:

`miuup[t] = min(0.05 + 0.07 × (t - 1), 1.10)`

También se impuso la restricción:

`TATM ≤ 2.6 °C`

- Estado: `LOCALLY_SOLVED`
- Temperatura máxima: `2.6 °C`
- Año del máximo: `2110`

## Interpretación

`miuup` representa el límite superior permitido para la tasa de mitigación. La trayectoria efectiva de mitigación continúa siendo determinada por la optimización del modelo.

El límite de 2.6 °C corresponde a los últimos dos dígitos del año de titulación, 2026.

## Archivos generados

- `outputs/tables/02_series_escenarios.csv`
- `outputs/tables/02_trayectorias_miuup.csv`
- `outputs/tables/02_configuracion_escenarios.csv`
- `outputs/tables/02_resumen_anios_clave.csv`
