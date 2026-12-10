# Blink Delivery: Sistema de Gestión de Domicilios

Proyecto Integrador de la asignatura **Base de Datos I**.

## Integrante

- Iván Camilo Hernández (Grupo 07)

## Descripción

Blink Delivery es la base de datos de una plataforma de domicilios. Permite administrar
clientes, direcciones, restaurantes, categorías, productos, domiciliarios, pedidos y
calificaciones.

Hoy la información para pedir comida a domicilio está repartida entre distintos medios, y el
cliente no puede comparar con facilidad tipo de comida, precios, disponibilidad y
calificaciones, ni saber en qué estado va su pedido. La plataforma centraliza esa información
y la mantiene relacionada: cada pedido queda asociado a la dirección de entrega (y por ella al
cliente que lo hace), al restaurante que lo prepara, a los productos que incluye y al
domiciliario que lo lleva.

La base de datos debe poder responder preguntas como:

- ¿Cuáles son los restaurantes mejor calificados?
- ¿Qué productos ofrece cada restaurante, a qué precio y con qué disponibilidad?
- ¿Qué pedidos ha hecho un cliente y qué productos incluye cada uno?
- ¿Qué pedidos están en proceso de entrega?

## Alcance

- El enfoque principal es la experiencia del cliente: buscar, comparar y pedir.
- El seguimiento del pedido se hace por estados, no por geolocalización en tiempo real (SP06).
- Un pedido es de un solo restaurante y tiene como máximo un domiciliario (RN09, RN10).
- Las recomendaciones automáticas de restaurantes o productos son una funcionalidad opcional
  y no forman parte del núcleo del sistema (SP07).

## Tecnologías y herramientas utilizadas

- PostgreSQL 18 y pgAdmin 4
- Git y GitHub
- Mermaid (esquema relacional)
- SVG (diagrama EER)
- Microsoft Excel (diccionario de datos)

## Estructura del repositorio

```text
docs/
├── 1.PlanteamientoDelProblema.md
├── 2.RequisitosySupuestos.md
├── Diagrama-EER.svg
├── EsquemaRelacional.md
├── diccionario_datos_domicilios  2.xlsx
├── CorreccionesEntrega1.md
├── AuditoriaNormalizacion.md
├── ReglasPendientes.md
├── ReglasIntegridad.md
├── ProcedimientosYDisparadores.md
├── Entrega3.md
├── DeclaracionIA.md
├── Indices.md
├── PlanRespaldos.md
├── Interfaz_Web.md
└── evidencias/
migraciones/
├── 001_crear_personas_y_roles.sql
├── ...
├── 009_barrio_de_la_direccion.sql
├── 010_reglas_de_integridad.sql
└── 011_bitacora_y_procedimientos.sql
seeds/
├── Datos_Personas_Roles.sql
├── Datos_restaurantes_y_categorias.sql
├── Datos_direcciones.sql
├── Datos_productos.sql
├── Datos_pedidos.sql
└── Datos_calificaciones.sql
consultas/
├── banco_consultas.sql
├── consultas_join.sql
├── diagnostico_integridad.sql
└── transacciones.sql
pruebas/
├── comprobar.sql
├── rechazos_restricciones.sql
├── pruebas_reglas.sql
├── transacciones_resultado.sql
├── datos_incoherentes.sql
├── concurrencia/
└── ejecutar_pruebas.sh
```

## Documentación

| Archivo | Contenido |
|---|---|
| `1.PlanteamientoDelProblema.md` | Contexto, problemática, propuesta de solución y resultado esperado |
| `2.RequisitosySupuestos.md` | Requisitos, reglas de negocio, preguntas de análisis y supuestos |
| `Diagrama-EER.svg` | Diagrama entidad-relación extendido |
| `EsquemaRelacional.md` | Esquema relacional con claves, tipos y política de borrado |
| `diccionario_datos_domicilios  2.xlsx` | Diccionario de datos de todas las tablas |
| `CorreccionesEntrega1.md` | Cambios hechos a partir de las observaciones de la Entrega 1 |
| `AuditoriaNormalizacion.md` | Dependencias funcionales y forma normal de cada tabla |
| `ReglasPendientes.md` | Estado de las reglas que dependen de otras tablas |
| `ReglasIntegridad.md` | Cada regla con su mecanismo en la base, sus pruebas y el orden de aplicación |
| `ProcedimientosYDisparadores.md` | Procedimientos, disparadores, transacciones, anomalías con dos usuarios y guion de la sustentación |
| `Entrega3.md` | Dónde está cada punto de la rúbrica de la Entrega 3 |
| `DeclaracionIA.md` | Uso de inteligencia artificial y cómo se verificó |
| `Indices.md` | Índices que PostgreSQL crea por cada llave primaria y `unique` |
| `PlanRespaldos.md` | Respaldo y restauración de la base, con sus evidencias en `evidencias/` |
| `Interfaz_Web.md` | Interfaz web anterior; ya no está en el repositorio |

## Requisitos

El detalle está en `docs/2.RequisitosySupuestos.md`:

- **Requisitos funcionales (RF01 a RF16):** gestión de personas, clientes, direcciones,
  restaurantes, categorías, productos, pedidos y su detalle, domiciliarios y su asignación,
  seguimiento e historial de pedidos, calificaciones y disponibilidad.
- **Requisitos no funcionales (RNF01 a RNF06):** integridad, persistencia, escalabilidad,
  disponibilidad, mantenibilidad y seguridad.
- **Reglas de negocio (RN01 a RN27):** cardinalidades entre entidades, estados permitidos,
  condiciones para calificar y reglas de la generalización de Persona.
- **Supuestos (SP01 a SP11).**

## Modelo de datos

### Entidades

| Tabla | Qué representa |
|---|---|
| `persona` | Datos personales (nombre, apellido y teléfono), registrados una sola vez |
| `cliente` | Rol de cliente de una persona: correo, contraseña y fecha de registro |
| `domiciliario` | Rol de domiciliario de una persona: vehículo, estado y fecha de registro |
| `direccion` | Direcciones de entrega de cada cliente |
| `restaurante` | Restaurantes de la plataforma, con su estado y calificación promedio |
| `categoria` | Tipos de comida |
| `restaurante_categoria` | Relación muchos a muchos entre restaurantes y categorías |
| `producto` | Productos del menú de cada restaurante, con precio y disponibilidad |
| `pedido` | Pedido a un restaurante en una dirección del cliente, con domiciliario, estado y total; el cliente es el dueño de la dirección |
| `detalle_pedido` | Productos de cada pedido, con cantidad y precio unitario de la compra |
| `calificacion` | Puntuación de 1 a 5 al restaurante o al domiciliario (`tipo`) de un pedido entregado |
| `historial_estado_pedido` | Bitácora de cada cambio de estado de un pedido (011) |

### Generalización de Persona

Cliente y Domiciliario son subtipos de Persona. La generalización es **total y solapada**
(RN25): toda persona es cliente, domiciliario o ambos, y una misma persona puede tener los dos
roles sin duplicar sus datos. `id_cliente` e `id_domiciliario` son a la vez clave primaria y
clave foránea hacia `persona.id_persona` (SP11).

### Estados

| Tabla | Valores permitidos |
|---|---|
| `pedido` | recibido, aceptado, en preparación, asignado, en camino, entregado, cancelado |
| `restaurante` | abierto, cerrado |
| `domiciliario` | disponible, en entrega, inactivo |
| `domiciliario.vehiculo` | moto, bicicleta, carro |

### Restricciones

Las migraciones protegen los datos con:

- Claves primarias y claves foráneas en todas las relaciones.
- `not null` en los datos obligatorios y `unique` donde no se admiten repetidos, como el correo
  del cliente o una calificación de cada tipo por pedido.
- `check` para estados, puntuaciones, cantidades y valores no negativos.
- Todas las restricciones tienen nombre propio (`cliente_es_persona`, `vehiculo_valido`...), así el
  mensaje del servidor dice qué regla se incumplió. La lista está en `docs/EsquemaRelacional.md`.
- `default` para valores iniciales, como el estado `recibido` del pedido.
- Política de borrado:
  - **Restringir** cuando el registro forma parte del historial (pedidos, entregas,
    calificaciones, ventas) o cuando quitar un rol debe ser una acción explícita.
  - **Cascada** solo para lo que no existe sin su padre: dirección, línea de pedido,
    calificación, producto, `restaurante_categoria` y la bitácora de estados.
  - **Poner en nulo** la categoría de un producto cuando se borra la categoría (008): el producto
    sigue en el menú.

### Reglas de integridad

Algunas reglas dependen de otras filas o de otras tablas. Desde la migración 010 las cumple la
base de datos con disparadores (`docs/ReglasIntegridad.md`):

- RN09: un pedido solo tiene productos de su mismo restaurante.
- RN12 y RN24: solo se califica un pedido entregado, una vez a su restaurante y una vez a su
  domiciliario, si tuvo uno.
- RN25: no hay personas sin rol.
- RN26: el domiciliario debe tener teléfono.
- RN27: el pedido va a una dirección del mismo cliente. Se cumple por estructura: el cliente del
  pedido es el dueño de su dirección, y un disparador impide cambiar ese dueño.
- Una sola dirección principal por cliente.
- Un pedido calificado no cambia de estado, dirección, restaurante ni domiciliario.
- El total del pedido es la suma de su detalle.
- El promedio del restaurante coincide con sus calificaciones.

## Normalización

`docs/AuditoriaNormalizacion.md` revisa cada tabla: claves candidatas, dependencias
funcionales y forma normal alcanzada.

- Todas las tablas están en 3FN y en BCNF: en cada una, todo determinante es clave candidata.
- Hasta la Entrega 2, `pedido` estaba en 2FN: `pedido.id_cliente` dependía de `id_direccion`
  (dependencia transitiva). `calificacion` no llegaba a 2FN: al admitir dos calificaciones por
  pedido, `id_pedido` quedó como parte de la clave, y `id_cliente` e `id_restaurante` dependían
  solo de esa parte (dependencia parcial). Se quitaron esas columnas (010 y 007): el cliente de un pedido es el dueño de su dirección, y el
  cliente y el restaurante de una calificación son los de su pedido.
- Los datos derivados (`pedido.total` y `restaurante.calificacion_promedio`) se guardan por
  rendimiento. Desde 010, unos disparadores rechazan un total que no cuadra y recalculan el
  promedio.

## Base de datos

### Migraciones

La carpeta `migraciones/` contiene el esquema de la base de datos en scripts numerados.

| Archivo | Contenido |
|---|---|
| `001_crear_personas_y_roles.sql` | Tablas `persona`, `cliente` y `domiciliario` |
| `002_crear_direcciones.sql` | Tabla `direccion` |
| `003_crear_restaurantes_y_categorias.sql` | Tablas `restaurante`, `categoria` y `restaurante_categoria` |
| `004_crear_productos.sql` | Tabla `producto` |
| `005_crear_pedidos.sql` | Tablas `pedido` y `detalle_pedido` |
| `006_crear_calificaciones.sql` | Tabla `calificacion` |
| `007_calificacion_por_tipo.sql` | Calificación al restaurante y al domiciliario del mismo pedido; calificacion en BCNF |
| `008_categoria_del_producto.sql` | Categoría opcional del producto |
| `009_barrio_de_la_direccion.sql` | Barrio opcional de la dirección |
| `010_reglas_de_integridad.sql` | Reglas de negocio entre tablas con disparadores; pedido en BCNF |
| `011_bitacora_y_procedimientos.sql` | Bitácora de estados del pedido y procedimientos del negocio |

Los scripts deben ejecutarse en orden, porque algunas tablas dependen de otras mediante claves
foráneas.

### Datos semilla

La carpeta `seeds/` contiene los datos de prueba del sistema. Se cargan después de la
migración 006 y antes de la 007, en este orden:

1. `Datos_Personas_Roles.sql`: personas, clientes y domiciliarios.
2. `Datos_restaurantes_y_categorias.sql`: restaurantes, categorías y su relación.
3. `Datos_direcciones.sql`: direcciones de los clientes.
4. `Datos_productos.sql`: productos de cada restaurante.
5. `Datos_pedidos.sql`: pedidos y su detalle.
6. `Datos_calificaciones.sql`: calificaciones de los pedidos.

Todas las tablas tienen cinco filas o más, y los datos incluyen los tres casos:

- **Se relaciona con varias:** Sazón Costeño (restaurante 1) tiene seis productos; La Brasa del
  Prado está en dos categorías; varios clientes tienen más de un pedido.
- **No se relaciona con ninguna:** la categoría Vegetariana no tiene restaurantes; Wok Express no
  tiene pedidos ni calificaciones; el domiciliario Ricardo Molina no ha entregado pedidos; los
  clientes 10 y 11 no han hecho pedidos.
- **El servidor rechaza un dato:** `pruebas/rechazos_restricciones.sql` muestra un rechazo por cada
  tipo de restricción (`check`, `unique`, llave primaria, `not null` y llave foránea con
  `restrict`), y un borrado en cascada.

### Banco de consultas

`consultas/banco_consultas.sql` contiene las consultas de negocio, cada una con la pregunta
que responde:

| Consulta | Pregunta |
|---|---|
| C01 | ¿Qué pedidos se han entregado, del más antiguo al más reciente? |
| C02 | ¿Qué pedidos fueron cancelados? |
| C03 | ¿Qué pedidos ha hecho Valentina Rojas, del más antiguo al más reciente? |
| C04 | ¿Qué productos ofrece Sazón Costeño, del más barato al más caro? |
| C05 | ¿Qué productos no están disponibles para la venta? |
| C06 | ¿Qué restaurantes están abiertos y cuál es su calificación promedio? |
| C07 | ¿Cuánto se ha vendido en total en pedidos entregados? |
| C08 | ¿Cuántas unidades se han vendido del arroz con coco y pescado frito? |
| C09 | ¿Qué calificaciones de 3 o menos estrellas se han recibido? |
| C10 | ¿Qué domiciliarios están disponibles y en qué vehículo trabajan? |

Se ejecutan después de las migraciones y de los datos semilla. Cada consulta se ejecuta por
separado.

### Consultas de la Entrega 3

| Archivo | Contenido |
|---|---|
| `consultas_join.sql` | Consultas con JOIN, cada una con su pregunta y las filas esperadas |
| `diagnostico_integridad.sql` | Una consulta por regla: devuelve los datos que la incumplen. Se corre antes de 010 |
| `transacciones.sql` | Transacción que confirma, una que se deshace y una con `rollback to savepoint`, y qué pasa si una sentencia falla |

### Índices

El proyecto usa los índices que PostgreSQL crea por cada llave primaria y cada `unique`. El
detalle está en `docs/Indices.md`.

## Cómo reconstruir la base de datos

1. Crear una base de datos vacía en PostgreSQL.
2. Ejecutar las migraciones de la `001` a la `006`, en orden.
3. Ejecutar los datos semilla de `seeds/`, en el orden indicado arriba.
4. Ejecutar las migraciones `007`, `008` y `009`.
5. Ejecutar `consultas/diagnostico_integridad.sql`: no debe devolver filas.
6. Ejecutar las migraciones `010` y `011`. Los seeds van antes, porque no cumplen lo que exige 010.
7. Ejecutar `banco_consultas.sql`, `consultas_join.sql` y `transacciones.sql`. El diagnóstico ya no
   se corre: usa `pedido.id_cliente`, que 010 quita.

`bash pruebas/ejecutar_pruebas.sh` hace todo esto sobre una base local con psql y corre las
pruebas. Resultado: 94 OK y 0 FALLO.

### En pgAdmin

- Las migraciones, los seeds, `transacciones.sql` y los archivos de `pruebas/concurrencia/` se
  abren en el Query Tool y se corren completos con F5.
- pgAdmin solo muestra el resultado de la última consulta. En `banco_consultas.sql`,
  `consultas_join.sql` y `diagnostico_integridad.sql` se selecciona una consulta y se presiona F5.
- Para las pruebas, primero se corre `pruebas/comprobar.sql`. En `rechazos_restricciones.sql` y
  `pruebas_reglas.sql` se corre una prueba a la vez, seleccionándola desde su comentario: pgAdmin se detiene en el primer error, y
  varias pruebas esperan uno.
- Pruebas de dos sesiones: se corre `preparar.sql`; luego el archivo `_a` en una pestaña y, antes
  de que termine (espera 10 segundos), el `_b` en otra; al final, el `_despues`.

Cada archivo se ejecuta una sola vez. Si se ejecuta dos veces, los datos semilla fallan por
claves repetidas y hay que recrear la base.

## Entregas

### Entrega 1

- Planteamiento del problema
- Requisitos, preguntas y supuestos
- Diagrama EER
- Esquema relacional
- Diccionario de datos inicial

### Entrega 2

- Correcciones de la Entrega 1
- Migraciones del esquema
- Datos semilla
- Auditoría de normalización
- Banco de consultas
- Índices
- Diccionario de datos actualizado

#### Correcciones de la Entrega 1

Cliente y Domiciliario repetían los mismos datos personales (nombre, apellido y teléfono). Si
una persona era cliente y también domiciliario, sus datos quedaban registrados dos veces y
podían contradecirse. Se incorporó el supertipo **Persona**, con Cliente y Domiciliario como
subtipos, en una generalización total y solapada (RN25).

Cambios por documento:

- **Diagrama EER:** se agregó Persona con `id_persona`, `nombre`, `apellido` y `teléfono`.
  Cliente y Domiciliario heredan esos datos. `teléfono` pasó de atributo multivaluado a
  atributo simple.
- **Esquema relacional:** se agregó la relación `persona`. `id_cliente` e `id_domiciliario`
  son a la vez clave primaria y clave foránea hacia `persona.id_persona`. Se documentó la
  política de borrado de todas las claves foráneas.
- **Diccionario de datos:** se agregaron las columnas de `persona`, se quitaron los datos
  personales de `cliente` y `domiciliario` y se agregó `vehiculo` a `domiciliario`.
- **Requisitos y supuestos:** se agregaron RF16, RN25, RN26 (el teléfono es obligatorio para el
  domiciliario) y SP11 (un único registro por persona).

El detalle está en `docs/CorreccionesEntrega1.md`.

### Entrega 3

- Consultas con JOIN
- Normalización a BCNF de todas las tablas
- Reglas de integridad con disparadores
- Procedimientos del negocio y bitácora de estados
- Guion de transacciones y anomalías con dos usuarios
- Declaración de uso de IA

El detalle está en `docs/Entrega3.md`.

#### Qué se quitó del repositorio

Para la Entrega 3 el repositorio quedó solo con la base de datos. Se quitaron la aplicación Java
(`src/`, `pom.xml`, `Dockerfile`), la interfaz web (`frontend/`, `index.html` y la configuración de
Node y Vite), los archivos de datos de la aplicación (`data/`) y la configuración de herramientas
(`.ai/`). Siguen en el historial de git, antes del commit `chore: dejar solo lo relacionado con la
base de datos`.

## Control de versiones

- `main`: versión entregada del proyecto.
- Los commits usan un prefijo de tipo: `feat`, `doc`, `fix`, `test`, `chore`.
- El historial conserva el trabajo de todas las entregas.
