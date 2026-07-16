# Exploración de tres escenarios DICE2023

## Carácter del análisis

Esta comparación es exploratoria. La prueba técnica principal continúa siendo `cbopt` frente al escenario personalizado.

- Fecha: `2026-07-15 22:11`
- Rama de Git: `exploracion/tres-escenarios`

## Escenarios

1. `base`: trayectoria oficial asociada a políticas actuales.
2. `cbopt`: óptimo costo-beneficio oficial.
3. `miuup_personalizado_t26`: trayectoria propia de `miuup` y restricción `TATM ≤ 2.6 °C`.

## Comparación para 2100

| Indicador | Unidad | Base | cbopt | Personalizado | Personalizado − base | Personalizado − cbopt |
|---|---|---:|---:|---:|---:|---:|
| Emisiones de CO₂ | GtCO₂/año | 75.693 | 15.892 | 15.218 | -60.475 | -0.674 |
| Mitigación efectiva | % | 21.94 | 84.004 | 84.68 | 62.741 | 0.677 |
| Temperatura atmosférica | °C | 3.555 | 2.581 | 2.581 | -0.974 | 0.0 |
| Concentración de CO₂ | ppm | 774.93 | 569.243 | 569.087 | -205.843 | -0.156 |
| Precio del carbono | USD 2019/tCO₂ | 43.257 | 370.655 | 375.443 | 332.186 | 4.788 |
| Daños económicos | billones USD 2019 | 35.435 | 19.136 | 19.139 | -16.296 | 0.003 |
| Costo de abatimiento | billones USD 2019 | 0.423 | 14.237 | 14.536 | 14.113 | 0.299 |
| Consumo | billones USD 2019 | 590.764 | 593.727 | 593.645 | 2.881 | -0.082 |

## Archivos generados
- `outputs/figures/04_temperatura_horizonte_completo.png`
- `outputs/figures/04_emisiones_horizonte_completo.png`

- `outputs/tables/04_series_tres_escenarios.csv`
- `outputs/tables/04_configuracion_tres_escenarios.csv`
- `outputs/tables/04_hitos_tres_escenarios.csv`
- `outputs/tables/04_comparacion_2100_tres_escenarios.csv`
- `outputs/figures/04_temperatura_tres_escenarios.png`
- `outputs/figures/04_emisiones_tres_escenarios.png`
- `outputs/figures/04_precio_carbono_tres_escenarios.png`
- `outputs/figures/04_mitigacion_efectiva_tres_escenarios.png`

## Nota metodológica

No se comparó el parámetro `miuup` entre los tres escenarios porque el escenario `base` también se define mediante restricciones sobre el precio del carbono. En su lugar se comparó la mitigación efectiva resultante `MIU`.

Las simulaciones conservan el horizonte completo de `2020` a `2420`. Las gráficas principales se limitan a 2200, mientras que las figuras de horizonte completo se incluyen únicamente como diagnóstico de largo plazo.

Después de 2200, los resultados están cada vez más influidos por emisiones negativas sostenidas, límites de mitigación y condiciones terminales. Por ello, no se interpretan como proyecciones realistas.
