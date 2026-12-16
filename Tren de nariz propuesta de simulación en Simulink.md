# Tren de nariz: propuesta de simulación en Simulink

Dec 15, 2026 · @Hiroki Yamada

## Resumen

El modelo final `TrenNariz_Sim.slx` ya está construido en `ProyectoFInal`: corre la retracción completa de 0° a 90°, con la gravedad en −Z, y muestra en pantalla los ángulos de los eslabones.

- **Se conserva la importación de Onshape.** `TrenNariz_Base.slx` queda intacto y un script aplica cinco correcciones sobre una copia.
- **La geometría coincide con los planos.** La diferencia máxima con la hoja 3 es de 0.049 mm y 0.030°.
- **La pata gira 90° y la rodilla K cierra de 165.2° a 19.1°.** La tabla completa está en «Ángulos de los eslabones principales».
- **El actuador principal llega a 10.9 kN** al final de la retracción. El downlock usa 0.6 kN para desbloquear. Se suponen 6 s de recorrido, sin carga aerodinámica ni fricción.

&#91;image: Tren de nariz en Simscape a 0°, cerca de 45° y a 90°, con el fuselaje translúcido\]

Modelo en Simscape: bloqueado a 0°, a media retracción (cerca de 45°) y retraído a 90°.

## Qué pide la rúbrica a la simulación

El criterio C5 vale 15% y, si el modelo no corre, la calificación final del proyecto queda limitada a 6. Estos son los requisitos del nivel 10 y cómo se cubren.

| Requisito de C5 para 10 | Cómo se cubre |
| --- | --- |
| Importado de Onshape sin reconstrucción manual | Se parte de `smimport`; los cambios los aplica un script y quedan documentados |
| Mapeo de juntas verificado | Tabla de las 21 juntas al final del documento |
| Movimiento de entrada y ciclo completo | Giro del jury en B, de bloqueado a retraído |
| Ángulos, velocidades y aceleraciones registrados y graficados | Subsistema de medición con unidades y etiquetas |
| Fuerza o par de entrada requerido | Fuerza calculada en el actuador principal y en el downlock |
| Reacciones en las juntas | Sensores en T, A, K, L, C y E |
| Gravedad y masas correctas | Gravedad en −Z; masas comparadas con los planos |
| Archivos e instrucciones reproducibles | Un script que construye, corre y grafica |

La rúbrica fija dos límites al uso de IA:

- **C3 y C6 los hace el equipo.** La derivación a mano y la comparación entre cálculo, GeoGebra y Simscape no pueden salir de una IA. Si la verificación se genera con IA, la calificación máxima es 7. De aquí solo puede salir la columna «Simscape».
- **C7 exige bitácora.** Esta sesión debe registrarse con el prompt exacto, el resultado, su evaluación y cómo se verificó.

## Correcciones al modelo importado

Tal como sale de `smimport`, el modelo se detiene con `Model not assembled: position violation`. `construir_tren.m` aplica las cinco correcciones sin tocar la importación.

| Problema | Evidencia | Corrección | Estado |
| --- | --- | --- | --- |
| La gravedad apuntaba en la dirección equivocada | `[0 -9.80665 0]` es paralela a los pasadores; en el ensamble la vertical es Z | `[0 0 -9.80665]` | Aplicada |
| El modelo no ensamblaba | Los lazos del jury, el downlock y el resorte tienen de 2 a 8 nm de error a lo largo del pasador. Las revolutas no pueden absorberlo | Una cilíndrica por lazo: J (n13), Q (n11) y J del resorte (n12) | Aplicada |
| El jury se exportó en su punto muerto | Distancia B–K de 451.99983 mm, con un máximo de 452 mm | Iniciar bloqueado a 177.8°, como en los planos | Aplicada |
| El amortiguador quedó 165 mm más extendido que en los planos | P03 está desplazado −165 mm en Z | Iniciar en carrera 0 y bloquear esa junta | Aplicada |
| Falta P17, el separador del pasador J | No aparece en el XML exportado, aunque P17.step sí está en la carpeta | Se agrega desde P17.step, fijo a P07 como indica la hoja 5 | Aplicada |

Con la gravedad mal orientada la animación se ve igual, pero la fuerza máxima del actuador sale de 5.2 kN en lugar de 10.9 kN.

La hoja 5 de los planos sugiere juntas esféricas en Q y en el extremo J del resorte. Se probaron y el modelo sigue sin ensamblar, porque una esférica no permite desplazamiento axial.

Antes de corregir, el script comprueba que las 21 juntas unan las piezas que indican los planos. Si una nueva exportación cambia la numeración, se detiene y dice cuál junta no coincide.

## Materiales y masas

Los materiales sustitutos no afectan la simulación: las masas exportadas coinciden con las de los planos con diferencias menores a 3%. Las piezas móviles suman 153.1 kg, igual que en los planos, más 10.6 kg de pasadores.

| Piezas | Material en planos | Material en Onshape | Masa en planos (kg) | Masa exportada (kg) |
| --- | --- | --- | --- | --- |
| P01 | Acero ASTM A36 | Steel ASTM A36 | 301.63 | 302.35 |
| P02 | Acero AISI 4340 | Steel 4340 | 61.66 | 61.66 |
| P03 | Acero AISI 4340 | Steel 4340 | 38.13 | 38.13 |
| P04 | Equivalente 1.2 g/cm³ | Polyurethane | 41.59 | 41.59 |
| P05–P09, P11, P13, P14 | Al 7075-T6 | Aluminum - 7075 | 8.06 | 8.05 |
| P10, P12, P16 | Acero 4140 | Steel 4130 | 3.34 | 3.33 |
| P15 | Al 6061-T6 | Aluminum - 6061 | 0.30 | 0.31 |
| P17 | Al 6061-T6 | Aluminum - 6061 | 0.06 | 0.06, calculada desde P17.step |
| 15 pasadores | Acero 4140 | Steel 4340 | Sin dato | 10.61 |

En el informe conviene declarar dos cosas:

- **4130 en lugar de 4140.** La densidad es prácticamente la misma, así que la dinámica no cambia. La resistencia sí es distinta y solo importaría en un análisis de esfuerzos.
- **Poliuretano en P04.** Es un material equivalente para igualar la masa de rin y neumático, no el material real de la rueda.

## Modelo final en Simulink

### Cómo usarlo

- **Ver la animación:** abrir `TrenNariz_Sim.slx` y pulsar Run. Los ángulos aparecen en los `Display` del tablero.
- **Repetir todo el proceso:** ejecutar `correr_todo.m`, que importa, corrige, simula, grafica y exporta los videos.
- **Cambiar tiempo, resorte o transparencia del fuselaje:** editar `parametros_tren.m` y ejecutar `simular_tren`.
- **Volver a exportar de Onshape:** borrar `TrenNariz_Base.slx` y `TrenNariz_Datos.m`, y ejecutar `correr_todo.m`.

### Secuencia de la retracción

1. **Desbloqueo (0 a 1.4 s):** el downlock empuja el jury a través de su punto muerto. La pata casi no se mueve.
2. **Relevo (1.4 a 1.8 s):** entre 0.5° y 2° de la pata, el actuador principal toma la carga y el downlock la suelta.
3. **Retracción (1.8 a 6 s):** el actuador sube la pata hasta 90°, donde llega con velocidad cero.

El movimiento se impone con el giro del jury en B, de 48.5°, porque siempre crece. La longitud del actuador casi no cambia cerca del punto muerto, así que no define hacia qué lado sale el mecanismo.

### Bloques agregados

| Bloque | Contenido |
| --- | --- |
| `Giro_del_jury_en_B` | Posición, velocidad y aceleración impuestas en la junta B |
| `Fuerza_del_actuador` | Fuerza calculada que se aplica al actuador principal |
| `Mecanismo` | Importación de Onshape completa, resorte over-center de 8 N/mm y sensores |
| `Angulos` | Convierte los giros de cinco juntas en ángulos de eslabones, en grados |
| `Fuerzas_kN` | Empuje del actuador principal y del downlock |
| `Reacciones_kN` | Reacción en el plano en T, A, K, L, C y E |
| Tablero | Siete ángulos y dos fuerzas en pantalla, más tres gráficas |

### Cómo se calcula la fuerza del actuador

1. Una corrida de medición deja el actuador en 0 N y mide la fuerza que necesitaría el downlock por sí solo.
2. Con un grado de libertad y juntas sin fricción, la potencia es la misma: F\_act × v\_act = F\_dwl × v\_dwl. De ahí sale la fuerza del actuador.
3. La corrida final aplica esa fuerza. El downlock baja de 0.6 kN a menos de 0.06 kN, lo que confirma el cálculo.

&#91;image: Fuerza del actuador principal y del downlock contra el tiempo\]

El amortiguador y el giro de la rueda están bloqueados. El mecanismo completo tiene 3 grados de libertad y la retracción solo usa uno.

## Ángulos de los eslabones principales

Entre bloqueado y retraído, el brace superior gira −49.1°, el brace inferior +97.0°, el jury superior +48.5° y el jury inferior −105.0°. Son resultados de Simscape; la tabla cada 5° está en resultados/angulos\_cada\_5\_grados.csv.

| Pata θ (°) | Brace sup. A–K (°) | Brace inf. K–L (°) | Jury sup. B–J (°) | Jury inf. J–K (°) | Rodilla K (°) | Jury en J (°) | Carrera actuador (mm) | Fuerza actuador (kN) |
| --- | --- | --- | --- | --- | --- | --- | --- | --- |
| 0, bloqueado | −122.4 | −107.6 | −66.6 | −64.4 | 165.2 | 177.8 | 1.0 | No aplica |
| 15 | −135.3 | −75.0 | −36.8 | −107.6 | 119.7 | 109.1 | 30.3 | 2.9 |
| 30 | −140.9 | −53.8 | −32.1 | −118.3 | 92.9 | 93.8 | 64.6 | 4.1 |
| 45 | −145.4 | −35.5 | −29.1 | −126.2 | 70.1 | 82.9 | 101.0 | 5.4 |
| 60 | −149.9 | −19.4 | −26.4 | −133.9 | 49.5 | 72.5 | 136.9 | 6.7 |
| 75 | −156.4 | −7.5 | −23.1 | −144.4 | 31.1 | 58.8 | 170.0 | 8.3 |
| 90, retraído | −171.5 | −10.6 | −18.1 | −169.4 | 19.1 | 28.7 | 198.7 | 10.9 |

&#91;image: Ángulos de los eslabones y ángulos internos contra el ángulo de la pata\]

**Convención:** vista frontal con X a la derecha y Z hacia arriba. El ángulo de cada eslabón se mide desde +X, en sentido antihorario, del primer pivote al segundo. La pata mide 0° extendida y 90° retraída. Rodilla K y jury en J son ángulos internos entre eslabones.

Los signos de las juntas importadas no son uniformes. Con q en grados y medida desde la posición bloqueada:

- Pata: θ = −q(n1)
- Brace superior A–K: −122.4 − q(n5)
- Brace inferior K–L: −107.6 + θ − q(n6)
- Jury superior B–J: −66.6 − q(n10)
- Jury inferior J–K: −64.4 − q(n5) + q(n8)

### Otros resultados

- Velocidad máxima de la pata: 37.5 °/s. Aceleración máxima: 32.8 °/s².
- Velocidad máxima del actuador: 91.5 mm/s.
- Fuerza máxima del downlock durante el desbloqueo: 0.6 kN.
- Reacciones máximas: 11.3 kN en T, 10.9 kN en C y en E, 0.8 kN en L y en K, 0.6 kN en A.

Las fuerzas, velocidades y aceleraciones dependen de los 6 s supuestos; los ángulos no.

### Revisión interna

- Las longitudes del actuador, del downlock y del resorte coinciden con la hoja 3 a 0°, 45° y 90°.
- El trabajo de los dos actuadores, 1115.9 J, es igual a la energía potencial ganada, 1064.0 J, más la del resorte, 51.9 J.

Esta revisión la hizo la IA sobre su propio modelo, así que **no cuenta como C6**. El equipo debe repetir la comparación con su derivación y su GeoGebra.

## Plan de trabajo

- [x] Corregir gravedad, juntas, posición inicial y amortiguador
- [x] Construir `TrenNariz_Sim.slx` y verificar las 21 juntas
- [x] Simular el ciclo completo y exportar gráficas, tablas y videos
- [x] Agregar P17, el separador del pasador J, y repetir la simulación
- [ ] Definir el tiempo de retracción en los requisitos de C1
- [ ] Comparar con la derivación a mano y GeoGebra, sin IA (C6)
- [ ] Completar la bitácora de IA (C7): verificación del equipo, sesiones anteriores y reflexión

### Por decidir

- ¿En cuántos segundos debe retraerse el tren? Los planos no lo indican; aquí se supusieron 6 s.
- ¿La fuerza del actuador debe incluir carga aerodinámica o fricción? Hoy solo incluye peso, inercia y resorte.

## Mapeo de juntas importadas

Las 21 juntas corresponden a los mates de la hoja 5. La única diferencia es `Revoluci_n8`: el jury inferior gira sobre el pasador K, que está fijo a P05 y no a P06. El eje es el mismo y el movimiento no cambia.

| Junta en Simulink | Mate en planos | Piezas |
| --- | --- | --- |
| `Revoluci_n1` | Rev\_Trunnion (T) | P01–P02 |
| `Revoluci_n2` | Rev\_E | P02–P10 |
| `Revoluci_n3` | Rev\_C | P01–P09 |
| `Revoluci_n4` | Rev\_F | P01–P11 |
| `Revoluci_n5` | Rev\_A | P05–P01 |
| `Revoluci_n6` | Rev\_L | P02–P06 |
| `Revoluci_n7` | Rev\_Rodilla (K) | P05–P06 |
| `Revoluci_n8` | Rev\_K\_Jury | Pasador K–P08 |
| `Revoluci_n9` | Rev\_S | P15–P01 |
| `Revoluci_n10` | Rev\_B | P01–P07 |
| `Revoluci_n11` | Rev\_Q | P12–P07 |
| `Revoluci_n12` | Rev\_J\_Res | P07–P16 |
| `Revoluci_n13` | Rev\_J | P08–P07 |
| `Revoluci_n14` | Rev\_U | P02–P13 |
| `Revoluci_n15` | Rev\_M | P14–P13 |
| `Revoluci_n16` | Rev\_D | P14–P03 |
| `Revoluci_n17` | Rev\_W | P03–P04 |
| `Cil_ndrico1` | Sld\_Actuador | P09–P10 |
| `Cil_ndrico2` | Sld\_Downlock | P11–P12 |
| `Cil_ndrico3` | Sld\_Resorte | P15–P16 |
| `ControlDeslizante1` | Sld\_Amortiguador | P02–P03 |

## Bitácora de IA: prompts

Esta conversación usó tres prompts, todos del 15 de diciembre de 2026, con Claude Opus 5.5 en Claude Code conectado a MATLAB R2026b.

Cada prompt aparece dos veces. El **prompt exacto** es lo que se envió, con su ortografía original, y es el que pide la rúbrica. La **versión pulida** la redactó Claude después y no se envió.

| No. | Fase | Propósito | Extracto del resultado | ¿Correcto? (equipo) | Cómo lo verificó el equipo |
| --- | --- | --- | --- | --- | --- |
| 1 | Simulación (C5) | Proponer la animación y la medición de ángulos | «Propongo conservar tu modelo importado de Onshape, corregirle cuatro cosas y moverlo desde el jury» |  |  |
| 2 | Simulación (C5) | Construir la versión final y corregir la gravedad | «El modelo corre de 0° a 90° con la gravedad hacia abajo (−Z)» |  |  |
| 3 | CAD y documentación (C4, C7) | Incorporar P17 y registrar prompts y errores | P17 agregado al modelo y estas dos secciones |  |  |

Las dos últimas columnas las llena el equipo con su propia verificación, sin IA.

### Prompt 1: propuesta

**Exacto** (se omite solo la ruta local de los dos PDF)

```
@"planos_tren_nariz_v3.pdf" @"rubric_semester_project_mechanism_rev.pdf"
Considera este proyecto

ten la siguiente información, ya lo tengo en matlab en simulink ahora quiero hacer la animación de que se retraiga el mecanismo además que voy a querer los grados de los links más importantes

Qué material quedó en cada pieza (todos de la Onshape Material Library)

Piezas	Material en tu lista	Material asignado en Onshape
P01	Acero ASTM A36	Steel ASTM A36
P02, P03	AISI 4340	Steel 4340
P04	Equivalente 1.2 g/cm³	Polyurethane ⚠️
P05–P09, P11, P13, P14	Al 7075‑T6	Aluminum - 7075 ⚠️
P10, P12, P16	Acero 4140	Steel 4130 ⚠️
P15, P17	Al 6061‑T6	Aluminum - 6061 ⚠️
Los 15 pasadores	Acero (tú escogías)	Steel 4340

esta es la rubrica del proyecto entonces dime que propones hacer en simulink 

documenta todo en un doc
```

**Versión pulida**

> Adjunto los planos v3 del tren de nariz, la rúbrica del proyecto y la tabla de materiales asignados en Onshape. El ensamble ya está importado en Simulink.
>
> Propón cómo animar la retracción del mecanismo y cómo obtener, en grados, los ángulos de los eslabones principales. Relaciona la propuesta con los criterios de la rúbrica y documenta todo en un doc.

**Qué mejora:** pone primero el contexto y los adjuntos, separa las dos peticiones y dice cómo se evaluará el resultado.

### Prompt 2: construcción

**Exacto**

```
si, construyela, corrige los errores orienta bien la gravedad
```

**Versión pulida**

> Sí, construye la versión final en `ProyectoFInal`, con el script, las gráficas y el video con los ángulos en pantalla. Corrige los errores que encontraste en el modelo importado y orienta la gravedad hacia abajo, en −Z.

**Qué mejora:** nombra los entregables y la carpeta, y da la dirección de la gravedad en lugar de «bien».

**Cambio respecto al prompt 1:** pasa de pedir una propuesta a autorizar la construcción, y señala la gravedad como corrección obligatoria.

### Prompt 3: P17 y bitácora

**Exacto**

```
Ya te agregue el p17 

en el mismo claude doc documenta en un punto aparte los prompts (pero chulealos) y tus errores y como se solucionaron
```

**Versión pulida**

> Ya agregué `P17.step` a la carpeta del proyecto; incorpóralo al modelo.
>
> En el mismo documento, agrega una sección aparte con los prompts que usé, redactados con más claridad, y con los errores que cometiste y cómo se solucionó cada uno.

**Qué mejora:** indica qué archivo se agregó y qué hacer con él, y separa las dos peticiones.

**Cambio respecto al prompt 2:** pasa de construir a documentar, y pide registrar también los errores.

## Errores de la IA y cómo se solucionaron

Hubo nueve errores y todos se corrigieron. Los más graves fueron el 6 y el 7, porque el modelo corría sin avisos y mostraba datos equivocados.

| No. | Error | Cómo se detectó | Solución |
| --- | --- | --- | --- |
| 1 | Diagnóstico equivocado: se culpó a los valores iniciales de las juntas de que el modelo no ensamblara | Varias pruebas con otros valores iniciales siguieron fallando | Se midió el error de cierre de cada lazo. La causa eran 2 a 8 nm a lo largo de los pasadores, que las revolutas no absorben |
| 2 | La hoja 5 de los planos, generada con IA en una sesión anterior, recomienda juntas esféricas en Q y en el extremo J del resorte | Con esféricas el modelo tampoco ensambla | Se usaron cilíndricas, que sí permiten el desplazamiento axial |
| 3 | Signo invertido en los ángulos del brace superior y del jury inferior. Con la pata a 90°, la rodilla K daba 117° | No coincidía con los 19.1° de la hoja 3 | Se revisó qué pieza es la base de cada junta y se corrigieron los signos |
| 4 | Reacciones infladas en la primera versión: 2.0 kN en L y K, y 1.3 kN en A | El actuador tomaba toda la carga de golpe a 0.5°, junto al punto muerto | Relevo gradual entre 0.5° y 2°. Quedaron en 0.8 kN y 0.6 kN |
| 5 | El tablero mostraba 55 kN en el downlock y 0 kN en el actuador al final | Revisión del diagrama: el downlock no puede cargar solo con la pata | Se calcula la fuerza del actuador por potencia y se aplica en la misma corrida |
| 6 | `parametros_tren.m` buscaba los archivos de calibración en la carpeta actual. Al abrir el modelo desde otra, reaparecían los 55 kN sin ningún aviso | Prueba en frío: MATLAB vacío y otra carpeta | Rutas absolutas respecto al propio script |
| 7 | Un video salió desfasado: marcaba 17.1° y la pata se veía casi vertical | Comparación de un cuadro del video con su número | `animar_tren.m` simula de nuevo y se detiene si los parámetros cambiaron |
| 8 | El video se leía antes de terminar de escribirse y el archivo tenía 0 bytes | Error de `VideoReader` | Un temporizador espera a que el archivo se pueda abrir |
| 9 | Fallas de código menores: un script llamado `ver.m` tapaba una función de MATLAB y se intentó pasar señales de sensores por etiquetas de conexión | Mensajes de error al ejecutar | Se renombró el script y se usaron bloques Goto y From |

Los errores del modelo importado, como la gravedad en −Y, no son de la IA: vienen de `smimport` y de la exportación. Están en «Correcciones al modelo importado».

### Lo que falta para cerrar C7

- Estas detecciones las hizo Claude con sus propias pruebas. El equipo debe confirmar cada una por su cuenta.
- El registro solo cubre esta conversación. Faltan las sesiones anteriores, como la de los planos v3 y la de materiales en Onshape.
- La rúbrica pide además los historiales exportados y una reflexión de máximo una página, escrita por el equipo.

Fuentes: `planos_tren_nariz_v3.pdf` (hojas 1 a 24), `rubric_semester_project_mechanism_rev.pdf`, `Assembly1.xml` y `Assembly1_DataFile.m`.
