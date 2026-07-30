#!/bin/bash
# Evita que el script continúe si un comando falla o si se usa una variable no definida
set -euo pipefail

# --- CARGAR VARIABLES DE ENTORNO ---
ENV_PATH="$(dirname "$0")/.env"
if [ -f "$ENV_PATH" ]; then
    echo "[+] Cargando configuración desde $ENV_PATH"
    export $(grep -v '^#' "$ENV_PATH" | xargs)
else
    echo "[-] ADVERTENCIA: Archivo .env no encontrado. Se usarán variables del sistema." >&2
fi

# Validar que las variables críticas de la base de datos existan en el .env
: "${SQL_SERVER_HOST:? 'Error: SQL_SERVER_HOST no definido en el .env'}"
: "${SQL_SERVER_DB:? 'Error: SQL_SERVER_DB no definido en el .env'}"
: "${SQL_SERVER_USER:? 'Error: SQL_SERVER_USER no definido en el .env'}"
: "${SQL_SERVER_PASSWORD:? 'Error: SQL_SERVER_PASSWORD no definido en el .env'}"

# --- CONFIGURACIÓN DE LÍMITES (Con valores por defecto si no existen en el .env) ---
# Si las variables no están definidas, adoptamos 8 MB y 45 segundos como defaults seguros.
MAX_FILE_SIZE_MB="${MAX_FILE_SIZE_MB:-8}"
TIMEOUT_SECONDS="${TIMEOUT_SECONDS:-45}"

# Constante fija del negocio
CTAB="BANNER_INICIO"

# Validar argumentos de entrada
if [ "$#" -ne 2 ]; then
    echo "[-] Error: Faltan parámetros obligatorios." >&2
    echo "    Uso: $0 <RUTA_ARCHIVO> <CELE_CODELE>" >&2
    echo "    Ejemplo: $0 /home/user/imagen.png 02" >&2
    exit 1
fi

FILE_TO_UPLOAD="$1"
CELE="$2"
SQL_TMP_FILE=$(mktemp /tmp/update_XXXXXX.sql)

# 1. VALIDACIÓN Y DIAGNÓSTICO DE ARCHIVO
if [ ! -f "$FILE_TO_UPLOAD" ]; then
    echo "[-] Error: El archivo '$FILE_TO_UPLOAD' no existe o no es válido." >&2
    rm -f "$SQL_TMP_FILE"
    exit 1
fi

# Verificar tamaño del archivo frente al límite configurado
FILE_SIZE_BYTES=$(stat -c%s "$FILE_TO_UPLOAD")
FILE_SIZE_MB=$(( FILE_SIZE_BYTES / 1024 / 1024 ))

echo "[+] Analizando archivo: $FILE_TO_UPLOAD ($FILE_SIZE_MB MB)"

if [ "$FILE_SIZE_MB" -gt "$MAX_FILE_SIZE_MB" ]; then
    echo "[-] ERROR: El archivo pesa $FILE_SIZE_MB MB, lo cual supera el límite máximo permitido de $MAX_FILE_SIZE_MB MB en el .env." >&2
    echo "    Por favor, optimice o comprima la imagen antes de intentar subirla para evitar saturar el motor SQL." >&2
    rm -f "$SQL_TMP_FILE"
    exit 1
fi

# 2. DIAGNÓSTICO DE DOCKER (Asegurar que la imagen existe localmente para evitar esperas invisibles)
DOCKER_IMAGE="mcr.microsoft.com/mssql-tools"
echo "[+] Verificando imagen de Docker local..."
if ! docker image inspect "$DOCKER_IMAGE" >/dev/null 2>&1; then
    echo "[!] La imagen '$DOCKER_IMAGE' no está en el caché local."
    echo "[!] Descargando imagen de Docker de forma interactiva para ver el progreso..."
    docker pull "$DOCKER_IMAGE"
fi

# 3. DIAGNÓSTICO DE RED (Intentar conectar al puerto de SQL Server antes de lanzar Docker)
echo "[+] Diagnosticando conexión de red a $SQL_SERVER_HOST en el puerto 1433..."
if command -v nc &> /dev/null; then
    if ! nc -z -w 5 "$SQL_SERVER_HOST" 1433; then
        echo "[-] ERROR DE RED: No se puede alcanzar a $SQL_SERVER_HOST en el puerto 1433." >&2
        echo "    Verifica que la IP sea correcta y que no haya restricciones de firewall." >&2
        rm -f "$SQL_TMP_FILE"
        exit 1
    fi
    echo "[+] Conexión de red exitosa."
else
    echo "[!] 'nc' (netcat) no está instalado. Omitiendo pre-chequeo de red rápido."
fi

# 4. CONVERSIÓN A HEXADECIMAL
echo "[+] Convirtiendo archivo a formato Hexadecimal..."
# tr -d '\n' asegura que xxd no deje saltos de línea molestos en strings muy largos
HEX_DATA=$(xxd -p -c 0 "$FILE_TO_UPLOAD" | tr -d '\n')

if [ -z "$HEX_DATA" ]; then
    echo "[-] Error: Falló la conversión del archivo a hexadecimal." >&2
    rm -f "$SQL_TMP_FILE"
    exit 1
fi

# Generar la query estructurada con bloqueos preventivos y controlados
cat <<EOF > "$SQL_TMP_FILE"
SET NOCOUNT ON;
-- Si otra transacción bloquea la tabla, fallará tras 10 segundos en lugar de esperar por siempre
SET LOCK_TIMEOUT 10000;

BEGIN TRY
    UPDATE IDOSGD.SI_ELEMENTO
    SET BL_DOC = 0x$HEX_DATA
    WHERE CTAB_CODTAB = '$CTAB' AND CELE_CODELE = '$CELE';

    IF @@ROWCOUNT = 0
    BEGIN
        RAISERROR (N'[-] SQL_WARNING: No se encontró ningún registro que coincida con CTAB: %s y CELE: %s', 16, 1, '$CTAB', '$CELE');
    END
    ELSE
    BEGIN
        PRINT '[OK] Registro actualizado exitosamente.';
    END
END TRY
BEGIN CATCH
    DECLARE @Err NVARCHAR(4000) = ERROR_MESSAGE();
    RAISERROR (N'[-] SQL_ERROR: %s', 16, 1, @Err);
END CATCH
EOF

echo "[+] Actualizando registro [CTAB: $CTAB, CELE: $CELE] en la base de datos..."

# 5. EJECUCIÓN CONTROLADA EN DOCKER
# -l 10 : Fuerza un timeout de login en SQL Server tras 10 segundos (evita congelamientos de red eternos)
# -t $TIMEOUT_SECONDS : Tiempo de espera de respuesta del query configurado dinámicamente
if ! docker run --rm \
    --network host \
    -v "$SQL_TMP_FILE:/tmp/query.sql:ro" \
    "$DOCKER_IMAGE" \
    /opt/mssql-tools/bin/sqlcmd \
    -S "$SQL_SERVER_HOST" \
    -d "$SQL_SERVER_DB" \
    -U "$SQL_SERVER_USER" \
    -P "$SQL_SERVER_PASSWORD" \
    -l 10 \
    -t "$TIMEOUT_SECONDS" \
    -b -V 16 \
    -i "/tmp/query.sql"; then

    echo "[-] Error: Falló la ejecución del UPDATE en SQL Server." >&2
    rm -f "$SQL_TMP_FILE"
    exit 1
fi

rm -f "$SQL_TMP_FILE"
echo "[+] Transacción completada con éxito."