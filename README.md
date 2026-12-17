# Skibidi Landing Gear: tren de aterrizaje de nariz retráctil

Diseño, cinemática y simulación de un tren de nariz que gira la pata de 0° a 90° y la bloquea extendida. El mecanismo se dimensionó en GeoGebra, se modeló en Onshape y se simuló en Simscape Multibody.

Proyecto semestral de Design of Robot Mechanics, ITAM, 2026.

**Equipo:** Francisco Emilio Cervantes Silva, Diego Angel Ferreira Azuara y Eduardo Hiroki Yamada Ortiz

**Modelo CAD:** [ensamble en Onshape](https://cad.onshape.com/documents/942a6ab45eebb9bfdec8c54c/w/c19aa3c817d8fa9a67e97baa/e/9bda9da6ea698f7020883fdb), de solo lectura y sin necesidad de cuenta

![Retracción del tren de nariz](simulacion/resultados/retraccion.gif)

## Resultados

| Pata | Brace superior | Brace inferior | Jury superior | Jury inferior | Rodilla K | Jury en J |
| --- | --- | --- | --- | --- | --- | --- |
| 0° | −122.4° | −107.6° | −66.6° | −64.4° | 165.2° | 177.8° |
| 45° | −145.4° | −35.5° | −29.1° | −126.2° | 70.1° | 82.9° |
| 90° | −171.5° | −10.6° | −18.1° | −169.4° | 19.1° | 28.7° |

Los ángulos de los eslabones se miden desde la horizontal. Rodilla K y jury en J son ángulos internos.

| Magnitud | Valor |
| --- | --- |
| Fuerza máxima del actuador principal | 10.9 kN |
| Fuerza del downlock para desbloquear | 0.6 kN |
| Velocidad máxima de la pata | 37.5 °/s |
| Reacción máxima, en el trunnion T | 11.3 kN |
| Desviación máxima entre cálculo analítico, GeoGebra y Simscape | 0.0048° |

## Contenido

| Carpeta o archivo | Para qué sirve |
| --- | --- |
| [Reporte_tren_de_nariz.pdf](Reporte_tren_de_nariz.pdf) | Reporte técnico, con sus anexos |
| [Presentacion_tren_de_nariz.pptx](Presentacion_tren_de_nariz.pptx) | Presentación, con animaciones |
| `geogebra/` | Modelo paramétrico y capturas de las pruebas de longitudes, del seguro y de los recorridos |
| `cinematica/` | Derivación a mano (`Derivacion_a_mano.pdf`), script `C3_cinematica.m`, tablas y gráficas. `Cinematica_lazo_TAKL_a_mano.pdf` es la primera versión de las hojas, sin corregir |
| `onshape/` | Imagen del ensamble con la pata a 0° |
| `simulacion/` | Modelo de Simscape Multibody, scripts, piezas y resultados |
| `verificacion/` | Comparación de los ángulos K y J en las tres fuentes |

### Archivos de la simulación

| Archivo | Para qué sirve |
| --- | --- |
| `TrenNariz_Sim.slx` | Modelo final, con sensores y tablero |
| `TrenNariz_Base.slx`, `Assembly1.*`, `*.step` | Importación original de Onshape, sin corregir |
| `construir_tren.m` | Importa, verifica las 21 juntas y aplica las correcciones |
| `calibrar_perfil.m`, `calibrar_fuerza.m` | Movimiento de entrada y fuerza del actuador |
| `simular_tren.m`, `graficar_tren.m`, `animar_tren.m` | Resultados, gráficas y videos |
| `resultados/` | Tablas CSV, gráficas, diagramas y videos |

## Cómo ejecutarlo

La simulación requiere MATLAB R2026b con Simulink, Simscape y Simscape Multibody. Los archivos de `simulacion/` deben quedar juntos.

- **Ver la animación:** abre `simulacion/TrenNariz_Sim.slx` y pulsa Run.
- **Obtener los resultados:** en MATLAB, entra a `simulacion/` y ejecuta `simular_tren`.
- **Repetir todo el proceso:** ejecuta `correr_todo`.
- **Cambiar el tiempo, el resorte o la gravedad:** edita `parametros_tren.m` y ejecuta `simular_tren`. Solo pulsar Run usa la fuerza calculada para los valores anteriores.
- **Cinemática:** entra a `cinematica/` y ejecuta `C3_cinematica`. No necesita toolboxes.

## Correcciones a la importación

1. Gravedad en −Z; `smimport` la deja en −Y, paralela a los pasadores.
2. Tres revolutas cambiadas a cilíndricas para que los lazos cierren.
3. Jury bloqueado a 177.8° al inicio, en lugar de su punto muerto.
4. Amortiguador en carrera 0 y bloqueado durante la retracción.
5. Separador P17 agregado desde `P17.step`, fijo a P07.

## Límites

- La retracción dura 6 s, el requisito del proyecto. Las fuerzas y las velocidades dependen de ese tiempo; los ángulos, no.
- No se incluyen carga aerodinámica ni fricción.

## Uso de IA

El modelo de Simulink, los scripts de la simulación y los planos v3 se hicieron con Claude. También se usó para revisar la cinemática y las interferencias, armar la hoja de verificación y redactar partes del reporte y de la presentación. Está declarado en la sección 5.2 y en los anexos del reporte.
