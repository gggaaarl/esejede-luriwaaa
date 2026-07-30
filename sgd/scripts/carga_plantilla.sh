#!/bin/bash
set -euo pipefail

if [ "$#" -ne 3 ]; then
    echo "[-] Uso: $0 <CO_TIPO_DOC> <CO_DEP> <NOMBRE_ARCHIVO_DOCX>" >&2
    exit 1
fi

CO_TIPO_DOC="$1"
CO_DEP="$2"
FILE_NAME="$3"

DIRECTORIO_PLANTILLAS="/home/daregu/plantillas"
LOCAL_PATH="$DIRECTORIO_PLANTILLAS/$FILE_NAME"

if [ ! -f "$LOCAL_PATH" ]; then
    echo "[-] ERROR: El archivo $LOCAL_PATH no existe." >&2
    exit 1
fi

echo "[+] Convirtiendo $FILE_NAME a hexadecimal..."
HEX_DATA=$(xxd -p -c 0 "$LOCAL_PATH")

SQL_TMP_FILE="/tmp/carga_plantilla_efimera.sql"

echo "[+] Generando consulta SQL en archivo temporal..."
cat << EOF > "$SQL_TMP_FILE"
SET NOCOUNT ON;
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

echo "[+] Ejecutando mssql-tools de forma efímera..."

# Se monta el archivo generado y se lee mediante el parámetro -i para evitar congelamientos
if ! docker run --rm \
    --add-host=host.docker.internal:host-gateway \
    -v "$SQL_TMP_FILE:/tmp/query.sql:ro" \
    mcr.microsoft.com/mssql-tools \
    /opt/mssql-tools/bin/sqlcmd \
    -S "host.docker.internal" \
    -d "IDOSGD_HSJL" \
    -U "sa" \
    -P "Sql12345678Desa" \
    -b -V 16 \
    -i "/tmp/query.sql" 2>&1; then

    echo "[-] Error: Falló la ejecución del query en SQL Server." >&2
    rm -f "$SQL_TMP_FILE"
    exit 1
fi

rm -f "$SQL_TMP_FILE"
echo "[+] Proceso finalizado. Contenedor eliminado automáticamente."