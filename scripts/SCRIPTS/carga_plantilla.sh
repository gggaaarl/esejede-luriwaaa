#!/bin/bash
set -euo pipefail

# --- CARGAR VARIABLES DE ENTORNO ---
ENV_PATH="$(dirname "$0")/.env"
if [ -f "$ENV_PATH" ]; then
    echo "[+] Cargando configuración desde $ENV_PATH"
    # Alistar un entorno limpio leyendo línea por línea
    while IFS= read -r line || [ -n "$line" ]; do
        # Ignorar comentarios y líneas vacías
        [[ "$line" =~ ^#.*$ ]] && continue
        [[ -z "$line" ]] && continue

        # Evaluar y exportar de forma segura
        export "$line"
    done < "$ENV_PATH"
else
    echo "[-] ADVERTENCIA: Archivo .env no encontrado. Se usarán variables de entorno del sistema." >&2
fi

# Validar que las variables críticas existan
: "${DIRECTORIO_PLANTILLAS:? 'Error: DIRECTORIO_PLANTILLAS no definido en el .env'}"
: "${SQL_SERVER_HOST:? 'Error: SQL_SERVER_HOST no definido en el .env'}"
: "${SQL_SERVER_DB:? 'Error: SQL_SERVER_DB no definido en el .env'}"
: "${SQL_SERVER_USER:? 'Error: SQL_SERVER_USER no definido en el .env'}"
: "${SQL_SERVER_PASSWORD:? 'Error: SQL_SERVER_PASSWORD no definido en el .env'}"

# --- VALIDACIÓN DE ARGUMENTOS ---
if [ "$#" -ne 2 ]; then
    echo "[-] Uso: $0 <CO_TIPO_DOC> <NOMBRE_ARCHIVO_DOCX>" >&2
    exit 1
fi

CO_TIPO_DOC="$1"
CO_DEP="00000"
FILE_NAME="$2"
LOCAL_PATH="$DIRECTORIO_PLANTILLAS/$FILE_NAME"

if [ ! -f "$LOCAL_PATH" ]; then
    echo "[-] ERROR: El archivo $LOCAL_PATH no existe." >&2
    exit 1
fi

# Verificar tamaño antes de proceder (Dinámico por .env, por defecto 10MB)
MAX_SIZE_MB=${MAX_FILE_SIZE_MB:-10}
FILE_SIZE=$(stat -c%s "$LOCAL_PATH")
echo "[+] Tamaño del archivo: $FILE_SIZE bytes"
if [ "$FILE_SIZE" -gt $((MAX_SIZE_MB * 1024 * 1024)) ]; then
    echo "[-] ADVERTENCIA: Archivo supera los ${MAX_SIZE_MB}MB, puede causar cuelgues." >&2
fi

echo "[+] Convirtiendo $FILE_NAME a hexadecimal..."
HEX_DATA=$(xxd -p "$LOCAL_PATH" | tr -d '\n')

SQL_TMP_FILE="/tmp/carga_plantilla_efimera.sql"
echo "[+] Generando consulta SQL en archivo temporal..."

cat << 'EOF_SCRIPT' > "$SQL_TMP_FILE"
SET NOCOUNT ON;
SET LOCK_TIMEOUT 30000;
EOF_SCRIPT

cat << EOF >> "$SQL_TMP_FILE"
BEGIN TRY
    MERGE IDOSGD.TDTR_PLANTILLA_DOCX AS target
    USING (SELECT '$CO_DEP' AS CO_DEP, '$CO_TIPO_DOC' AS CO_TIPO_DOC, 0x$HEX_DATA AS BL_DOC) AS source
    ON (target.CO_DEP = source.CO_DEP AND target.CO_TIPO_DOC = source.CO_TIPO_DOC)
    WHEN MATCHED THEN
        UPDATE SET BL_DOC = source.BL_DOC, NOM_ARCHIVO = '$FILE_NAME', FE_MODI = GETDATE(), US_MODI = 'SQL_TOOLS_HOST'
    WHEN NOT MATCHED THEN
        INSERT (CO_TIPO_DOC, CO_DEP, BL_DOC, NOM_ARCHIVO, ES_DOC, FE_CREA, US_CREA)
        VALUES (source.CO_TIPO_DOC, source.CO_DEP, source.BL_DOC, '$FILE_NAME', '1', GETDATE(), 'SQL_TOOLS_HOST');
    PRINT '[OK] Plantilla cargada exitosamente.';
END TRY
BEGIN CATCH
    DECLARE @Err NVARCHAR(4000) = ERROR_MESSAGE();
    RAISERROR (N'[-] SQL_ERROR: %s', 16, 1, @Err);
END CATCH
EOF

echo "[+] Tamaño del SQL generado: $(stat -c%s "$SQL_TMP_FILE") bytes"
echo "[+] Ejecutando mssql-tools de forma efímera..."

# Variables de tiempo de ejecución dinámicas
EXEC_TIMEOUT=${TIMEOUT_SECONDS:-120}

if ! timeout "$EXEC_TIMEOUT" docker run --rm \
    --network host \
    -v "$SQL_TMP_FILE:/tmp/query.sql:ro" \
    mcr.microsoft.com/mssql-tools \
    /opt/mssql-tools/bin/sqlcmd \
    -S "$SQL_SERVER_HOST" \
    -d "$SQL_SERVER_DB" \
    -U "$SQL_SERVER_USER" \
    -P "$SQL_SERVER_PASSWORD" \
    -l 30 \
    -t 90 \
    -b -V 16 \
    -i "/tmp/query.sql" 2>&1; then
    echo "[-] Error: Falló la ejecución del query en SQL Server." >&2
    rm -f "$SQL_TMP_FILE"
    exit 1
fi

rm -f "$SQL_TMP_FILE"
echo "[+] Proceso finalizado. Contenedor eliminado automáticamente."