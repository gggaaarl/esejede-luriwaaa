-- IDENTIFICAR LOS DOCUMENTOS A INSERTAR
--carta,informe,memorando,memo multiple, nota informativa, oficio, oficio multiple, re. admi, re. directoral
--002,    003,    020,    234             ,040            , 001   , 042           , 038       ,032

-- INSERCION DE DOCUMENTOS SELECCIONADOS A TODAS LAS DEPENDENCIAS DISPONIBLES
INSERT INTO IDOSGD.SITM_DOC_DEPENDENCIA (
    CO_DEP,
    CO_TIP_DOC,
    ES_ELI,
    CO_USE_CRE,
    FE_USE_CRE,
    CO_USE_MOD,
    FE_USE_MOD,
    ES_OBL_FIRMA
)
SELECT
    DEP.CO_DEPENDENCIA AS CO_DEP,
    DOCS.CDOC_TIPDOC AS CO_TIP_DOC,
    '0' AS ES_ELI,             -- Nota: Usualmente '0' significa 'No eliminado' y '1' 'Eliminado'. Ajusta a '1' si tu sistema lo requiere al revés.
    'ADMIN' AS CO_USE_CRE,
    GETDATE() AS FE_USE_CRE,
    'ADMIN' AS CO_USE_MOD,
    GETDATE() AS FE_USE_MOD,
    '1' AS ES_OBL_FIRMA        -- Se alinea al valor por defecto que tiene tu tabla
FROM (
    -- 1. Universo de Dependencias Activas
    SELECT CO_DEPENDENCIA
    FROM IDOSGD.RHTM_DEPENDENCIA
    WHERE IN_BAJA = '0'
) AS DEP
CROSS JOIN (
    -- 2. Universo de los 18 Documentos seleccionados
    SELECT CDOC_TIPDOC
    FROM IDOSGD.SI_MAE_TIPO_DOC
    WHERE CDOC_TIPDOC IN ('001', '003', '020', '234', '040', '001', '042', '038', '032', '304')
) AS DOCS
WHERE NOT EXISTS (
    -- Control de duplicados para evitar romper la Clave Primaria (PK_SITM_DOC_DEPENDENCIA)
    SELECT 1
    FROM IDOSGD.SITM_DOC_DEPENDENCIA EXISTE
    WHERE EXISTE.CO_DEP     = DEP.CO_DEPENDENCIA
    AND EXISTE.CO_TIP_DOC = DOCS.CDOC_TIPDOC
);

-- Verificación del total de registros insertados
SELECT @@ROWCOUNT AS Total_Documentos_Por_Dependencia_Insertados;


-- DESHABILITAR FIRMA PARA HOJA DE ENVIO EN TODAS LAS DEPENDENCIAS.
UPDATE IDOSGD.SITM_DOC_DEPENDENCIA SET ES_OBL_FIRMA = 0 WHERE CO_TIP_DOC = '304'



-- INSERTAR MOTIVOS POR CADA DOCUMENTO
INSERT INTO IDOSGD.TDTX_MOTI_DOCU_DEPE (CO_DEP, CO_TIP_DOC, CO_MOT)
SELECT
    DEP.CO_DEPENDENCIA AS CO_DEP,
    DOCS.CDOC_TIPDOC AS CO_TIP_DOC,
    MOT.CO_MOT AS CO_MOT
FROM (
    -- 1. Universo de Dependencias Activas
    SELECT CO_DEPENDENCIA
    FROM IDOSGD.RHTM_DEPENDENCIA
    WHERE IN_BAJA = '0' -- Solo oficinas vigentes
) AS DEP
CROSS JOIN (
    -- 2. Universo de los 18 Documentos seleccionados
    SELECT CDOC_TIPDOC
    FROM IDOSGD.SI_MAE_TIPO_DOC
    WHERE CDOC_TIPDOC IN ('001', '003', '020', '234', '040', '001', '042', '038', '032', '304')
) AS DOCS
CROSS JOIN (
    -- 3. Universo de todos los Motivos
    SELECT CO_MOT
    FROM IDOSGD.TDTR_MOTIVO
) AS MOT
WHERE NOT EXISTS (
    -- Control de duplicados: Si la combinación ya existe por una inserción previa, la ignora.
    SELECT 1
    FROM IDOSGD.TDTX_MOTI_DOCU_DEPE EXISTE
    WHERE EXISTE.CO_DEP     = DEP.CO_DEPENDENCIA
    AND EXISTE.CO_TIP_DOC = DOCS.CDOC_TIPDOC
    AND EXISTE.CO_MOT     = MOT.CO_MOT
);

-- Verificación del total de registros insertados en la transacción
SELECT @@ROWCOUNT AS Total_Combinaciones_Insertadas;