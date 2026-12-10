#!/usr/bin/env bash
# Reconstruye una base local desde cero y ejecuta todas las pruebas de las migraciones 010 y 011.
# Uso (desde la raíz del repositorio):
#   PGHOST=localhost PGPORT=5432 PGUSER=postgres bash pruebas/ejecutar_pruebas.sh
# Borra y crea las bases blink_pruebas y blink_incoherente: no lo apunte a una base en uso.

set -u
cd "$(dirname "$0")/.."

base=blink_pruebas
salida=$(mktemp -d)

cargar() {
    for archivo in "$@"; do
        psql -X -q -v ON_ERROR_STOP=1 -d "$base_actual" -f "$archivo" || { echo "Falló $archivo"; exit 1; }
    done
}

cargar_hasta_009() {
    base_actual=$1
    dropdb --if-exists "$1" 2>/dev/null; createdb "$1" || exit 1
    cargar migraciones/00{1,2,3,4,5,6}_*.sql \
           seeds/Datos_Personas_Roles.sql seeds/Datos_restaurantes_y_categorias.sql \
           seeds/Datos_direcciones.sql seeds/Datos_productos.sql \
           seeds/Datos_pedidos.sql seeds/Datos_calificaciones.sql \
           migraciones/00{7,8,9}_*.sql
}

# Corre un archivo mostrando cada línea leída, así aparecen los comentarios de las pruebas.
correr() {
    psql -X -q -a -v VERBOSITY=verbose -d "$base" -f "$1"
}

# Lee la salida de psql y compara cada prueba ("-- Xnn acepta|rechaza <texto> ...")
# con los errores que aparecieron hasta la prueba siguiente.
evaluar() {
    awk '
        function cerrar() {
            if (nombre == "") return
            if (esperado == "acepta") ok = (errores == "")
            else ok = (index(errores, texto) > 0)
            print (ok ? "OK    " : "FALLO ") linea (ok || errores == "" ? "" : "  -> " errores)
        }
        /^-- [TCR][0-9]+[AB]? (acepta|rechaza)/ {
            cerrar()
            nombre = $2; esperado = $3; texto = $4; linea = substr($0, 4); errores = ""
            next
        }
        /ERROR/ { errores = errores $0 " " }
        END { cerrar() }
    ' "$@"
}

# Cada fila del diagnóstico es un dato que incumple una regla; la primera columna dice cuál.
diagnosticar() {
    filas=$(psql -X -q -A -t -d "$1" -f consultas/diagnostico_integridad.sql 2>&1)
    if [ -z "$filas" ]; then echo "      sin filas"; else echo "$filas" | sed 's/^/      /'; fi
}

echo "== 1. Base con 001-009 y los seeds"
cargar_hasta_009 "$base"

echo "== 2. Diagnóstico antes de 010 (no debe devolver filas)"
diagnosticar "$base"

echo "== 3. Migraciones 010 y 011"
cargar migraciones/010_reglas_de_integridad.sql migraciones/011_bitacora_y_procedimientos.sql \
       pruebas/comprobar.sql

echo "== 4. Restricciones de 001-009 rechazando datos"
correr pruebas/rechazos_restricciones.sql > "$salida/r.txt" 2>&1
evaluar "$salida/r.txt"

echo "== 5. Pruebas SQL de 010 y 011"
correr pruebas/pruebas_reglas.sql > "$salida/sql.txt" 2>&1
evaluar "$salida/sql.txt"

echo "== 6. Pruebas con dos sesiones"
cargar pruebas/concurrencia/preparar.sql
for caso in rn09_read_committed rn09_serializable promedio_read_committed promedio_serializable principal; do
    correr "pruebas/concurrencia/${caso}_a.sql" > "$salida/a.txt" 2>&1 &
    correr "pruebas/concurrencia/${caso}_b.sql" > "$salida/b.txt" 2>&1
    wait
    evaluar "$salida/a.txt"
    evaluar "$salida/b.txt"
    if [ -f "pruebas/concurrencia/${caso}_despues.sql" ]; then
        correr "pruebas/concurrencia/${caso}_despues.sql" > "$salida/d.txt" 2>&1
        evaluar "$salida/d.txt"
    fi
done

echo "== 7. Guion de transacciones"
correr consultas/transacciones.sql > "$salida/t.txt" 2>&1
if grep -aq ERROR "$salida/t.txt"; then
    echo "FALLO el guion de transacciones dio errores:"; grep -a ERROR "$salida/t.txt"
else
    echo "OK    el guion de transacciones corre completo sin errores"
fi
correr pruebas/transacciones_resultado.sql > "$salida/t.txt" 2>&1
evaluar "$salida/t.txt"

echo "== 8. Datos incoherentes: el diagnóstico los encuentra y 010 se detiene sin aplicar nada"
cargar_hasta_009 blink_incoherente
cargar pruebas/datos_incoherentes.sql
diagnosticar blink_incoherente
psql -X -q -v ON_ERROR_STOP=1 -d blink_incoherente -f migraciones/010_reglas_de_integridad.sql 2>&1 \
    | grep -E 'ERROR|DETAIL|DETALLE' | sed 's/^/      /'
if psql -X -d blink_incoherente -c '\d pedido' | grep -q pedido_direccion_del_cliente; then
    echo "FALLO 010 dejó cambios a medias"
else
    echo "OK    010 se detuvo sin dejar cambios"
fi

rm -rf "$salida"
