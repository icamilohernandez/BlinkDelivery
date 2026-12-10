# Esquema relacional

Las 12 tablas de la base después de la migración 011, con sus claves y relaciones. `pedido` no
guarda el cliente: el cliente es el dueño de su dirección. `calificacion` llega al restaurante y
al domiciliario por su pedido.

```mermaid
erDiagram
    persona ||--o| cliente : "se especializa en"
    persona ||--o| domiciliario : "se especializa en"
    cliente ||--o{ direccion : "registra"
    direccion ||--o{ pedido : "es destino de"
    restaurante ||--o{ producto : "ofrece"
    restaurante ||--o{ pedido : "prepara"
    restaurante ||--o{ restaurante_categoria : "se clasifica en"
    categoria ||--o{ restaurante_categoria : "agrupa"
    domiciliario |o--o{ pedido : "entrega"
    pedido ||--|{ detalle_pedido : "contiene"
    producto ||--o{ detalle_pedido : "aparece en"
    pedido ||--o{ calificacion : "habilita"
    categoria |o--o{ producto : "clasifica"
    pedido ||--|{ historial_estado_pedido : "registra"

    persona {
        integer id_persona PK
        varchar nombre "60, no nulo"
        varchar apellido "60, no nulo"
        varchar telefono "20, nulo - obligatorio si es domiciliario"
    }

    cliente {
        integer id_cliente PK,FK "persona.id_persona - no se genera aparte - ON DELETE RESTRICT: quitar el rol debe ser explicito"
        varchar correo "120, unico"
        varchar contrasena_hash "255, cifrada"
        date fecha_registro "no nulo - alta como cliente"
    }

    direccion {
        integer id_direccion PK
        integer id_cliente FK "cliente.id_cliente - ON DELETE CASCADE: entidad debil del cliente"
        varchar alias "40, nulo - Casa, Trabajo"
        varchar direccion_texto "200, no nulo"
        varchar ciudad "60, no nulo"
        varchar referencia "150, nulo"
        varchar barrio "100, nulo - 009"
        boolean es_principal "true o nulo - una sola principal por cliente (010)"
    }

    restaurante {
        integer id_restaurante PK
        varchar nombre "100, no nulo"
        varchar descripcion "200, nulo"
        varchar telefono "20, nulo"
        varchar direccion_texto "200, no nulo"
        varchar ciudad "60, no nulo"
        varchar estado "20, abierto o cerrado"
        numeric calificacion_promedio "3-2, nulo - derivado"
        date fecha_registro "no nulo"
    }

    categoria {
        integer id_categoria PK
        varchar nombre "50, no nulo, unico"
    }

    restaurante_categoria {
        integer id_restaurante PK,FK "restaurante.id_restaurante - ON DELETE CASCADE: la asociacion no existe sin el restaurante"
        integer id_categoria PK,FK "categoria.id_categoria - ON DELETE RESTRICT: no se borra una categoria en uso"
    }

    producto {
        integer id_producto PK
        integer id_restaurante FK "restaurante.id_restaurante - ON DELETE CASCADE: el producto solo existe en el menu de su restaurante"
        varchar nombre "100, no nulo"
        varchar descripcion "200, nulo"
        numeric precio "10-2, no nulo"
        boolean disponible "no nulo"
        integer id_categoria FK "categoria.id_categoria - nulo - 008 - ON DELETE SET NULL: el producto sigue en el menu sin categoria"
    }

    domiciliario {
        integer id_domiciliario PK,FK "persona.id_persona - no se genera aparte - ON DELETE RESTRICT: quitar el rol debe ser explicito"
        varchar vehiculo "20, moto, bicicleta o carro"
        varchar estado "20, disponible, en entrega o inactivo"
        date fecha_registro "no nulo - alta como domiciliario"
    }

    pedido {
        integer id_pedido PK
        integer id_restaurante FK "restaurante.id_restaurante - ON DELETE RESTRICT: conserva historial de pedidos"
        integer id_domiciliario FK "domiciliario.id_domiciliario - nulo hasta ser asignado - ON DELETE RESTRICT: conserva quien entrego"
        integer id_direccion FK "direccion.id_direccion - su dueno es el cliente del pedido (010) - ON DELETE RESTRICT: conserva el destino del pedido"
        varchar estado "30, recibido a entregado"
        date fecha_pedido "no nulo"
        numeric total "10-2, no nulo"
        varchar notas "200, nulo"
    }

    detalle_pedido {
        integer id_detalle_pedido PK
        integer id_pedido FK "pedido.id_pedido - ON DELETE CASCADE: la linea es entidad debil del pedido"
        integer id_producto FK "producto.id_producto - ON DELETE RESTRICT: conserva lo vendido"
        integer cantidad "no nulo"
        numeric precio_unitario "10-2, congelado en la compra"
    }

    calificacion {
        integer id_calificacion PK
        integer id_pedido FK "pedido.id_pedido - cliente, restaurante y domiciliario salen del pedido - ON DELETE CASCADE: entidad debil del pedido"
        varchar tipo "15, restaurante o domiciliario - unico con id_pedido (007)"
        integer puntuacion "1 a 5"
        varchar comentario "200, nulo"
        date fecha "no nulo"
    }

    historial_estado_pedido {
        integer id_pedido PK,FK "pedido.id_pedido - 011 - ON DELETE CASCADE: la bitacora no existe sin su pedido"
        integer numero PK "orden del cambio dentro del pedido"
        varchar estado_anterior "30, nulo en el registro inicial"
        varchar estado_nuevo "30, no nulo"
        timestamptz fecha "no nulo - momento del cambio"
    }
```

## Nombres de las restricciones

Todas las restricciones tienen nombre propio, así el mensaje del servidor dice qué regla se
incumplió.

| Tabla | Llave primaria | Llaves foráneas | unique y check |
|---|---|---|---|
| persona | `persona_pk` | | |
| cliente | `cliente_pk` | `cliente_es_persona` | `correo_cliente_unico` |
| domiciliario | `domiciliario_pk` | `domiciliario_es_persona` | `vehiculo_valido`, `estado_domiciliario_valido` |
| direccion | `direccion_pk` | `direccion_de_un_cliente` | `direccion_principal_unica`, `principal_solo_verdadero` (010) |
| restaurante | `restaurante_pk` | | `estado_restaurante_valido`, `promedio_en_escala` |
| categoria | `categoria_pk` | | `nombre_categoria_unico` |
| restaurante_categoria | `restaurante_categoria_pk` | `categoria_de_un_restaurante`, `restaurante_de_una_categoria` | |
| producto | `producto_pk` | `producto_de_un_restaurante`, `producto_en_categoria` (008) | `precio_positivo` |
| pedido | `pedido_pk` | `pedido_a_un_restaurante`, `pedido_con_un_domiciliario`, `pedido_con_direccion` | `estado_pedido_valido`, `total_no_negativo` |
| detalle_pedido | `detalle_pedido_pk` | `detalle_de_un_pedido`, `detalle_con_producto` | `cantidad_positiva`, `precio_unitario_positivo` |
| calificacion | `calificacion_pk` | `calificacion_de_un_pedido` | `puntuacion_en_escala`, `tipo_calificacion_valido` y `calificacion_por_tipo_unica` (007) |
| historial_estado_pedido | `historial_estado_pedido_pk` | `historial_de_un_pedido` | |

`pedido_de_un_cliente` (005) y `calificacion_de_un_cliente` y `calificacion_a_un_restaurante` (006)
se quitaron con sus columnas al llevar `pedido` (010) y `calificacion` (007) a BCNF. Ver
[AuditoriaNormalizacion.md](AuditoriaNormalizacion.md).
