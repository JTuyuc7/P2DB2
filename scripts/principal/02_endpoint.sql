-- ============================================================
-- PARTE 2: Configurar endpoint y certificado en PRINCIPAL
-- Ejecutar en: PRINCIPAL
-- ============================================================

USE master;
GO

-- Master key (necesaria para cifrar el certificado)
IF NOT EXISTS (SELECT * FROM sys.symmetric_keys WHERE name = '##MS_DatabaseMasterKey##')
BEGIN
    CREATE MASTER KEY ENCRYPTION BY PASSWORD = 'MasterKey@Principal123';
END
GO

-- Certificado de autenticacion del endpoint
IF NOT EXISTS (SELECT * FROM sys.certificates WHERE name = 'CERT_PRINCIPAL')
BEGIN
    CREATE CERTIFICATE CERT_PRINCIPAL
        WITH SUBJECT = 'Certificado Endpoint Principal';
END
GO

-- Endpoint de mirroring
IF NOT EXISTS (SELECT * FROM sys.database_mirroring_endpoints)
BEGIN
    CREATE ENDPOINT ENDPOINT_MIRRORING
        STATE = STARTED
        AS TCP (LISTENER_PORT = 5022)
        FOR DATABASE_MIRRORING (
            AUTHENTICATION = CERTIFICATE CERT_PRINCIPAL,
            ENCRYPTION = REQUIRED ALGORITHM AES,
            ROLE = ALL
        );
END
ELSE
BEGIN
    ALTER ENDPOINT ENDPOINT_MIRRORING STATE = STARTED;
END
GO

-- Exportar certificado al volumen compartido para enviarlo al MIRROR
BACKUP CERTIFICATE CERT_PRINCIPAL
    TO FILE = '/backup/cert_principal.cer';
GO

PRINT '>>> Endpoint PRINCIPAL configurado. Certificado exportado a /backup/cert_principal.cer';
GO

SELECT name, state_desc, role_desc
FROM sys.database_mirroring_endpoints;
GO
