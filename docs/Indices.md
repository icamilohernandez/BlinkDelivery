# Documentación de Índices - BlinkDelivery

En el desarrollo de este proyecto y conforme a los temas vistos en clase sobre gestión de bases de datos relacionales, se ha optado por apoyarnos en los índices que PostgreSQL crea de forma automática por cada restricción de tipo **PRIMARY KEY** y **UNIQUE**.

Estos índices garantizan la unicidad de los datos y optimizan las búsquedas principales sin requerir instrucciones adicionales de indexación manual (`CREATE INDEX`).

## Índices automáticos en el esquema

A continuación se enlistan los índices generados por el motor de base de datos a partir de las migraciones (001 a 011). Cada uno lleva el nombre de su restricción:

| Tabla | Índice | Columna | Tipo / Origen |
| :--- | :--- | :--- | :--- |
| persona | persona_pk | id_persona | PRIMARY KEY |
| cliente | cliente_pk | id_cliente | PRIMARY KEY |
| cliente | correo_cliente_unico | correo | UNIQUE |
| domiciliario | domiciliario_pk | id_domiciliario | PRIMARY KEY |
| direccion | direccion_pk | id_direccion | PRIMARY KEY |
| direccion | direccion_con_su_cliente | id_direccion, id_cliente | UNIQUE (010) |
| direccion | direccion_principal_unica | id_cliente, es_principal | UNIQUE (010) |
| restaurante | restaurante_pk | id_restaurante | PRIMARY KEY |
| categoria | categoria_pk | id_categoria | PRIMARY KEY |
| categoria | nombre_categoria_unico | nombre | UNIQUE |
| restaurante_categoria | restaurante_categoria_pk | id_restaurante, id_categoria | PRIMARY KEY compuesta |
| producto | producto_pk | id_producto | PRIMARY KEY |
| pedido | pedido_pk | id_pedido | PRIMARY KEY |
| detalle_pedido | detalle_pedido_pk | id_detalle_pedido | PRIMARY KEY |
| calificacion | calificacion_pk | id_calificacion | PRIMARY KEY |
| calificacion | calificacion_domiciliario_unica | id_pedido, id_domiciliario | UNIQUE (007) |
| historial_estado_pedido | historial_estado_pedido_pk | id_pedido, numero | PRIMARY KEY compuesta (011) |

## Conclusión

El uso de llaves primarias y restricciones únicas asegura que el sistema mantenga la integridad referencial y un rendimiento eficiente en las consultas básicas de búsqueda por identificador o atributos únicos esenciales, cumpliendo estrictamente con los conceptos fundamentales evaluados en clase.