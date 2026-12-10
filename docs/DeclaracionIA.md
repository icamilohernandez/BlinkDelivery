# Declaración de uso de inteligencia artificial (Entrega 3)

> Borrador: revisarlo, completar la sección "Revisión" y corregir lo que no corresponda antes de
> entregar.

## Herramienta

Claude Code (Anthropic), un asistente de programación que trabaja sobre el repositorio.

## En qué se usó

- Redactar las migraciones
  [010_reglas_de_integridad.sql](../migraciones/010_reglas_de_integridad.sql) y
  [011_bitacora_y_procedimientos.sql](../migraciones/011_bitacora_y_procedimientos.sql), a partir
  de las reglas de negocio del proyecto (RN09, RN12, RN25, RN26, RN27, total del pedido y promedio
  del restaurante).
- Redactar las consultas de [consultas_join.sql](../consultas/consultas_join.sql),
  [diagnostico_integridad.sql](../consultas/diagnostico_integridad.sql) y
  [transacciones.sql](../consultas/transacciones.sql).
- Escribir las pruebas de la carpeta [pruebas/](../pruebas) y el script que las ejecuta.
- Dejar en el repositorio solo lo de la base de datos: se quitaron la aplicación Java, la interfaz
  web y su configuración.
- Adaptar los guiones para que corran en pgAdmin, sin comandos de psql.
- Llevar `pedido` y `calificacion` de 2FN a BCNF, quitando las columnas que dependían de otra que
  no es clave, y ajustar disparadores, consultas y pruebas.
- Revisar el esquema contra la rúbrica del corte 2: dar nombre propio a todas las restricciones,
  dejar las fechas en `date`, quitar de 007 a 009 lo que no se vio en clase (índices parciales,
  identidad, conversiones de tipo) y agregar las pruebas del servidor rechazando datos.
- Redactar la documentación de la entrega y actualizar la auditoría de normalización.

## Restricciones que se le dieron

- Usar solo lo visto en clase de Base de Datos I. Se le entregó la guía del corte 3 y la rúbrica.
- Seguir las recomendaciones del profesor:
  - rechazar con `before` y `raise exception`;
  - usar `after` para la bitácora;
  - aplazar hasta el commit las reglas que solo se cumplen al final de la transacción;
  - nombrar los parámetros con `p_`;
  - usar `serializable` y repetir la transacción ante el error 40001.
- No agregar columnas redundantes que rompan la 3FN.

Una primera versión de 010 usaba solo restricciones declarativas y una columna redundante en
`detalle_pedido`. Se descartó al revisarla contra la guía del corte 3 y la rúbrica.

## Cómo se verificó

Todo se ejecutó en un servidor PostgreSQL 18 local, sobre una base reconstruida desde cero en el
orden de las migraciones. El script [ejecutar_pruebas.sh](../pruebas/ejecutar_pruebas.sh):

1. Carga las migraciones 001 a 006, los datos semilla y las migraciones 007 a 009. Corre el
   diagnóstico, que no devuelve filas.
2. Aplica 010 y 011.
3. Ejecuta 11 pruebas de las restricciones de 001-009 rechazando datos (R01-R11) y 59 pruebas
   con SQL directo (T01-T59). Cada una declara si espera que la base acepte o rechace, y el
   script compara con el error real.
4. Ejecuta cinco casos con dos sesiones en paralelo (C1-C5). Muestran la anomalía con
   `read committed` y el error 40001 con `serializable`.
5. Corre el guion de transacciones y comprueba lo que queda de cada transacción (T60-T62).
6. Carga datos incoherentes en otra base. Comprueba que el diagnóstico los encuentra y que 010 se
   detiene sin dejar cambios.

Resultado: 94 OK y 0 FALLO. Además, cada archivo se envió completo como una sola consulta, como
lo hace pgAdmin, y solo dio los errores que las pruebas esperan. Los resultados de las consultas con JOIN se
compararon con las filas esperadas que anota cada consulta.

Lo que no se verificó:

- No se abrió pgAdmin: su forma de ejecutar se reprodujo enviando cada archivo completo como una
  sola consulta a PostgreSQL 18.

## Revisión

Responsable: Iván Camilo Hernández. Completar antes de entregar:

- Qué se leyó de cada migración y qué se cambió.
- En qué equipo se ejecutaron las pruebas y con qué resultado.
- Qué partes se explicarán en la sustentación.
