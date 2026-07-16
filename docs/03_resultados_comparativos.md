# Resultados comparativos

## Simulaciones

- Referencia: escenario oficial `cbopt`.
- Modificada: trayectoria propia de `miuup` y restricción `TATM ≤ 2.6 °C`.

## Hitos

- Temperatura máxima de referencia: `2.601 °C` en `2110`.
- Temperatura máxima modificada: `2.6 °C` en `2110`.
- Primer año con emisiones no positivas en referencia: `2120`.
- Primer año con emisiones no positivas en modificada: `2120`.
- Primer año con mitigación de aproximadamente 100 % en referencia: `2120`.
- Primer año con mitigación de aproximadamente 100 % en modificada: `2120`.

## Resultados para 2100

| Indicador | Unidad | Referencia | Modificada | Diferencia |
|---|---|---:|---:|---:|
| Emisiones de CO₂ | GtCO₂/año | 15.892 | 15.218 | -0.674 |
| Mitigación óptima | % | 84.004 | 84.68 | 0.677 |
| Temperatura atmosférica | °C | 2.581 | 2.581 | 0.0 |
| Concentración de CO₂ | ppm | 569.243 | 569.087 | -0.156 |
| Precio del carbono | USD 2019/tCO₂ | 370.655 | 375.443 | 4.788 |
| Daños económicos | billones USD 2019 | 19.136 | 19.139 | 0.003 |
| Consumo | billones USD 2019 | 593.727 | 593.645 | -0.082 |

## Horizonte de simulación y visualización

El modelo se resolvió con su horizonte completo de 81 periodos quinquenales, entre 2020 y 2420.

Las figuras principales se limitan a 2020–2200 para priorizar el periodo de mayor relevancia climática y de política pública.

Esta selección es únicamente visual: las simulaciones y los archivos CSV conservan el horizonte completo.

Después de 2200, las trayectorias están cada vez más influidas por los límites de mitigación, las emisiones negativas y las condiciones terminales del modelo.

## Figuras generadas

- `outputs/figures/03_temperatura_atmosferica.png`
- `outputs/figures/03_emisiones_co2.png`
- `outputs/figures/03_precio_carbono.png`
- `outputs/figures/03_trayectoria_miuup.png`

Las figuras principales para la nota técnica serán temperatura atmosférica y emisiones de CO₂. El precio del carbono y la trayectoria de `miuup` quedarán como resultados complementarios.
