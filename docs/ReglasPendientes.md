# Reglas pendientes

Reglas de negocio que dependen de otras filas o de otras tablas. Desde la migración 010 todas las
cumple la base de datos. El detalle y las pruebas están en [ReglasIntegridad.md](ReglasIntegridad.md).

| Regla | Estado | Cómo |
|---|---|---|
| RN09: un pedido solo tiene productos de su mismo restaurante | Resuelta en 010 | Disparadores `before` sobre detalle_pedido, producto y pedido |
| RN12: solo se califica un pedido entregado, del mismo cliente y restaurante | Resuelta en 007 y 010 | Cliente y restaurante salen del pedido; disparadores `before` sobre calificacion y pedido |
| RN27: el pedido va a una dirección de su mismo cliente | Resuelta en 010 | El cliente del pedido sale de su dirección; disparadores `before` sobre direccion y pedido |
| Una sola dirección principal por cliente | Resuelta en 010 | es_principal en true o null y unique |
| RN25: no hay personas sin rol | Resuelta en 010 | Disparadores de restricción aplazados hasta el commit |
| RN26: el domiciliario debe tener teléfono | Resuelta en 010 | Disparadores `before` sobre domiciliario y persona |
| El total del pedido es la suma de su detalle | Resuelta en 010 | Disparadores de restricción aplazados hasta el commit |
| Todo pedido tiene al menos un producto | Resuelta en 010 | Los mismos disparadores aplazados |
| El promedio del restaurante coincide con sus calificaciones | Resuelta en 010 | Disparador `after` que lo recalcula |

Con el nivel de aislamiento por defecto, dos sesiones simultáneas pueden saltarse una regla con
disparador. Se evita con `serializable` y repitiendo la transacción ante el error 40001. Ver la
sección "Dos sesiones a la vez" de [ReglasIntegridad.md](ReglasIntegridad.md).
