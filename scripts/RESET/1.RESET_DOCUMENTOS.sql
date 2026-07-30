-- ============================================================
-- SCRIPT DE LIMPIEZA TOTAL - SGD 4.7
-- Esquema: IDOSGD_HSJL.IDOSGD
--
-- ORDEN: respeta todas las FK (hojas -> raíz)
-- ============================================================

USE SGD_HH;
GO

BEGIN TRANSACTION;
SET XACT_ABORT ON;
GO

-- ============================================================
-- PASO 0: Desactivar chequeo de FK temporalmente para
--          auto-referencias (TDTV_DESTINOS)
-- ============================================================
ALTER TABLE IDOSGD.TDTV_DESTINOS NOCHECK CONSTRAINT FK_TDTV_DESTINOS_04;
GO

-- ============================================================
-- PASO 1: TABLAS HOJA - Sin dependientes
-- ============================================================

-- Historia / Auditoría
DELETE FROM IDOSGD.TDTV_REMITOS_HIS;
DELETE FROM IDOSGD.TDTV_DESTINOS_HIS;
DELETE FROM IDOSGD.TDTV_ANEXOS_HIS;
DELETE FROM IDOSGD.TDTR_REFERENCIA_HIS;
DELETE FROM IDOSGD.TDTD_GUIA_MP_HIS;
DELETE FROM IDOSGD.TDTS_AUDITORIA;
DELETE FROM IDOSGD.TDTV_ESTADOS_MOV;
DELETE FROM IDOSGD.TDTV_VISUALIZA_DOC;

-- Denuncias
DELETE FROM IDOSGD.TD_DOC_SUST_DENUNCIA;
DELETE FROM IDOSGD.TD_DEST_DENUNCIA;
DELETE FROM IDOSGD.TD_DENUNCIA;

-- Mensajería
DELETE FROM IDOSGD.TD_DET_MENSAJERIA;
DELETE FROM IDOSGD.TD_MENSAJERIA;

-- Tracking
DELETE FROM IDOSGD.TDTR_AVANCE;
DELETE FROM IDOSGD.TDTR_ARBOL_SEG;
DELETE FROM IDOSGD.TDTR_DET_FISCALIZACION;

-- Notificaciones job detalle
DELETE FROM IDOSGD.TDTD_NOTIFICACION_JOB_DET;
DELETE FROM IDOSGD.TDTC_NOTIFICACION_JOB;
DELETE FROM IDOSGD.TDTC_NOTIFICACION_LOG;

-- Resúmenes / estadísticas
DELETE FROM IDOSGD.TDTX_RESUMEN_DOC;
DELETE FROM IDOSGD.TDTX_RESUMEN_DEP;
DELETE FROM IDOSGD.TDTX_RESUMEN_DEP_TEM;

-- Guías mesa de partes (detalle)
DELETE FROM IDOSGD.TDTD_GUIA_MP;
DELETE FROM IDOSGD.TDTC_GUIA_MP;

-- Interoperabilidad (documentos externos)
DELETE FROM IDOSGD.IOTDTD_DOC_PRINCIPAL;
DELETE FROM IDOSGD.IOTDTD_ANEXO;
DELETE FROM IDOSGD.IOTDTM_DOC_EXTERNO;
DELETE FROM IDOSGD.IOTDTC_RECEPCION;
DELETE FROM IDOSGD.IOTDTC_DESPACHO;

GO

-- ============================================================
-- PASO 2: TABLAS CON FK A TDTV_DESTINOS
-- ============================================================

-- Referencias (FK a DESTINOS y a REMITOS)
DELETE FROM IDOSGD.TDTR_REFERENCIA;

-- Destino detalle
DELETE FROM IDOSGD.TDTV_DESTINO_DETALLE;

GO

-- ============================================================
-- PASO 3: TDTV_DESTINOS (auto-referencia ya desactivada)
-- ============================================================

-- Primero limpiamos las auto-referencias
UPDATE IDOSGD.TDTV_DESTINOS
   SET NU_ANN_REF = NULL, NU_EMI_REF = NULL, NU_DES_REF = NULL
 WHERE NU_ANN_REF IS NOT NULL;

DELETE FROM IDOSGD.TDTV_DESTINOS;

GO

-- ============================================================
-- PASO 4: TABLAS CON FK DIRECTA A TDTV_REMITOS
-- ============================================================

DELETE FROM IDOSGD.TDTV_ARCHIVO_DOC;
DELETE FROM IDOSGD.TDTV_ANEXOS;
DELETE FROM IDOSGD.TDTV_ANEXOS_HIS;
DELETE FROM IDOSGD.TDTX_REMITOS_RESUMEN;
DELETE FROM IDOSGD.TDTV_NOTIFICACIONES;
DELETE FROM IDOSGD.TDTV_PERSONAL_VB;
DELETE FROM IDOSGD.TDTV_BANDEJA_REC;
DELETE FROM IDOSGD.SEG_USUARIOS_LOG;
DELETE FROM IDOSGD.SEG_USUARIOS_ACCESO;
GO

-- ============================================================
-- PASO 5: TABLA CENTRAL TDTV_REMITOS
--          (limpiar FK a TDTC_EXPEDIENTE primero)
-- ============================================================

UPDATE IDOSGD.TDTV_REMITOS
   SET NU_ANN_EXP = NULL, NU_SEC_EXP = NULL, NU_DET_EXP = NULL
 WHERE NU_ANN_EXP IS NOT NULL;

DELETE FROM IDOSGD.TDTV_REMITOS;

GO

-- ============================================================
-- PASO 6: EXPEDIENTES
-- ============================================================

DELETE FROM IDOSGD.TDTX_REQUISITO_EXPEDIENTE;
DELETE FROM IDOSGD.TDTC_EXPEDIENTE;

GO

-- ============================================================
-- PASO 7: REACTIVAR FK DESACTIVADAS
-- ============================================================

ALTER TABLE IDOSGD.TDTV_DESTINOS WITH CHECK CHECK CONSTRAINT FK_TDTV_DESTINOS_04;
GO

-- ============================================================
-- PASO 8: RESETEAR SECUENCIAS (IDENTITY)
-- ============================================================

-- Secuencia de NU_EMI
DBCC CHECKIDENT ('IDOSGD.TAB_SEC_REMITOS_NU_EMI', RESEED, 0);
-- Secuencia de CO_REF
DBCC CHECKIDENT ('IDOSGD.TAB_SEC_REFERENCIA_CO_REF', RESEED, 0);
-- Secuencia de asignación funcionario
DBCC CHECKIDENT ('IDOSGD.TAB_SEC_ASIGNACION_FUNCIONARIO_CO', RESEED, 0);

GO

-- ============================================================
-- PASO 9: VERIFICAR QUE QUEDÓ LIMPIO
-- ============================================================

SELECT 'TDTV_REMITOS' AS tabla, COUNT(*) AS registros FROM IDOSGD.TDTV_REMITOS
UNION ALL
SELECT 'TDTV_DESTINOS', COUNT(*) FROM IDOSGD.TDTV_DESTINOS
UNION ALL
SELECT 'TDTV_ARCHIVO_DOC', COUNT(*) FROM IDOSGD.TDTV_ARCHIVO_DOC
UNION ALL
SELECT 'TDTV_ANEXOS', COUNT(*) FROM IDOSGD.TDTV_ANEXOS
UNION ALL
SELECT 'TDTR_REFERENCIA', COUNT(*) FROM IDOSGD.TDTR_REFERENCIA
UNION ALL
SELECT 'TDTC_EXPEDIENTE', COUNT(*) FROM IDOSGD.TDTC_EXPEDIENTE
UNION ALL
SELECT 'TAB_SEC_REMITOS_NU_EMI', COUNT(*) FROM IDOSGD.TAB_SEC_REMITOS_NU_EMI
ORDER BY 1;

GO

COMMIT TRANSACTION;
GO
