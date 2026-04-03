-- ============================================================
-- PARTE 2: Configurar endpoint y certificado en MIRROR
-- Ejecutar en: MIRROR
-- ============================================================

USE master;
GO

IF NOT EXISTS (SELECT * FROM sys.symmetric_keys WHERE name = '##MS_DatabaseMasterKey##')
BEGIN
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'MasterKey@Mirror123';
END
GO

IF NOT EXISTS (SELECT * FROM sys.certificates WHERE name = 'CERT_MIRROR')
BEGIN
    CREATE CERTIFICATE CERT_MIRROR
        WITH SUBJECT = 'Certificado Endpoint Mirror';
END
GO

IF NOT EXISTS (SELECT * FROM sys.database_mirroring_endpoints)
BEGIN
    CREATE ENDPOINT ENDPOINT_MIRRORING
        STATE = STARTED
        AS TCP (LISTENER_PORT = 5022)
        FOR DATABASE_MIRRORING (
            AUTHENTICATION = CERTIFICATE CERT_MIRROR,
            ENCRYPTION = REQUIRED ALGORITHM AES,
            ROLE = ALL
        );
END
ELSE
BEGIN
    ALTER ENDPOINT ENDPOINT_MIRRORING STATE = STARTED;
END
GO

-- Exportar certificado del MIRROR al volumen compartido
BACKUP CERTIFICATE CERT_MIRROR
    TO FILE = '/backup/cert_mirror.cer';
GO

PRINT '>>> Endpoint MIRROR configurado. Certificado exportado a /backup/cert_mirror.cer';
GO

SELECT name, state_desc, role_desc
FROM sys.database_mirroring_endpoints;
GO
