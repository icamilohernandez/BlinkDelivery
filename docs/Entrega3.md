# Entrega 3

Dónde está cada punto de la rúbrica.

| Punto | Dónde | Resumen |
|---|---|---|
| Consultas con JOIN | [consultas_join.sql](../consultas/consultas_join.sql) | Seis consultas, cada una con su pregunta y las filas esperadas. La 1 une cuatro tablas (pedido, direccion, persona y restaurante) y la 5 tres; la 2 y la 4 son reuniones externas de varias tablas que conservan a los que no tienen ninguno; la 2 y la 3 ponen la condición sobre la tabla de la derecha en el `on`, y la 3b muestra qué cambia si va en el `where`. |
| Normalización | [AuditoriaNormalizacion.md](AuditoriaNormalizacion.md) | Claves y dependencias funcionales de cada tabla, y por qué cada una está en 3FN y en BCNF. `pedido` estaba en 2FN (dependencia transitiva) y `calificacion` no llegaba a 2FN (dependencia parcial); se llevaron a BCNF en 010 y 007 quitando esas columnas. |
| Procedimientos | [011_bitacora_y_procedimientos.sql](../migraciones/011_bitacora_y_procedimientos.sql), [ProcedimientosYDisparadores.md](ProcedimientosYDisparadores.md#procedimientos) | `asignar_domiciliario`, `cancelar_pedido` y `calificar_restaurante`. Se llaman con `call`, comprueban que exista lo que reciben, fallan con `raise exception` y sus parámetros empiezan con `p_`. |
| Disparadores | [010_reglas_de_integridad.sql](../migraciones/010_reglas_de_integridad.sql), [011](../migraciones/011_bitacora_y_procedimientos.sql), [ProcedimientosYDisparadores.md](ProcedimientosYDisparadores.md#disparadores) | Disparadores `before` que rechazan (RN09, RN12, RN26, RN27 y cambios a un pedido calificado) y `after` para la bitácora y el promedio. Los de RN25 y del total se aplazan hasta el commit. Se justifica cada decisión. |
| Transacciones | [transacciones.sql](../consultas/transacciones.sql) | Una transacción que confirma, una que se deshace con `rollback` y una con `rollback to savepoint`, con lo que queda de cada una, y qué pasa si una sentencia falla dentro de una transacción. |
| Sustentación | [ProcedimientosYDisparadores.md](ProcedimientosYDisparadores.md#guion-de-la-sustentación) | Procedimiento que falla, disparador que actúa, transacción deshecha, y anomalía con dos usuarios evitada con `serializable`. |
| Guiones en orden sobre una base vacía | [ReglasIntegridad.md](ReglasIntegridad.md#orden-de-aplicación), [ejecutar_pruebas.sh](../pruebas/ejecutar_pruebas.sh) | El script reconstruye la base desde cero en ese orden y corre todas las pruebas. |
| Declaración de IA | [DeclaracionIA.md](DeclaracionIA.md) | Qué se hizo con IA y cómo se verificó. |
| Repositorio | [README.md](../README.md) | Historial con commits de todas las entregas, sin credenciales, scripts numerados en el orden de ejecución. |
| Pruebas | [ejecutar_pruebas.sh](../pruebas/ejecutar_pruebas.sh) | Rechazos de cada tipo de restricción, pruebas de cada regla, transacciones, datos incoherentes y dos sesiones. Resultado: 94 OK y 0 FALLO. |

Las reglas de integridad, con su mecanismo y sus pruebas, están en
[ReglasIntegridad.md](ReglasIntegridad.md). El diagnóstico de los datos existentes está en
[diagnostico_integridad.sql](../consultas/diagnostico_integridad.sql).
