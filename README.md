# Skibidi Landing Gear: tren de aterrizaje de nariz retráctil

Simulación de la retracción de un tren de nariz, de 0° a 90°, a partir de un ensamble de Onshape importado en Simscape Multibody. Calcula los ángulos de los eslabones, las fuerzas de los actuadores y las reacciones en los pasadores.

Proyecto semestral de Design of Robot Mechanics, ITAM, 2026.

**Equipo:** _por completar_

![Retracción del tren de nariz](resultados/retraccion.gif)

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

## Cómo ejecutarlo

Requiere MATLAB R2026b con Simulink, Simscape y Simscape Multibody.

- **Ver la animación:** abre `TrenNariz_Sim.slx` y pulsa Run.
- **Repetir todo el proceso:** ejecuta `correr_todo.m`.
- **Cambiar el tiempo, el resorte o la transparencia:** edita `parametros_tren.m` y ejecuta `simular_tren`.

## Contenido

| Archivo | Para qué sirve |
| --- | --- |
| `TrenNariz_Sim.slx` | Modelo final, con sensores y tablero |
| `TrenNariz_Base.slx`, `Assembly1.*`, `*.step` | Importación original de Onshape, sin corregir |
| `construir_tren.m` | Importa, verifica las 21 juntas y aplica las correcciones |
| `calibrar_perfil.m`, `calibrar_fuerza.m` | Movimiento de entrada y fuerza del actuador |
| `simular_tren.m`, `graficar_tren.m`, `animar_tren.m` | Resultados, gráficas y videos |
| `resultados/` | Tablas CSV, gráficas, diagramas y videos |
| [Documentación](Tren%20de%20nariz%20propuesta%20de%20simulaci%C3%B3n%20en%20Simulink.md) | Explicación completa y bitácora de IA |

## Correcciones a la importación

1. Gravedad en −Z; `smimport` la deja en −Y, paralela a los pasadores.
2. Tres revolutas cambiadas a cilíndricas para que los lazos cierren.
3. Jury bloqueado a 177.8° al inicio, en lugar de su punto muerto.
4. Amortiguador en carrera 0 y bloqueado durante la retracción.
5. Separador P17 agregado desde `P17.step`, fijo a P07.

## Supuestos y límites

- La retracción dura 6 s. Es un supuesto y afecta las fuerzas y velocidades, no los ángulos.
- No se incluyen carga aerodinámica ni fricción.

## Uso de IA

El modelo de Simulink y los scripts se construyeron con Claude. Los prompts, los errores y sus soluciones están en la [documentación](Tren%20de%20nariz%20propuesta%20de%20simulaci%C3%B3n%20en%20Simulink.md).
