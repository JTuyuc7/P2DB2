-- ============================================================
-- PARTE 2: Intercambio de certificados - Ejecutar en MIRROR
-- Permite que PRINCIPAL se autentique contra el endpoint del MIRROR
-- ============================================================

USE master;
GO

IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'LOGIN_PRINCIPAL')
BEGIN
    CREATE LOGIN LOGIN_PRINCIPAL WITH PASSWORD = 'LoginPrincipal@123';
END
GO

IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'USER_PRINCIPAL')
BEGIN
    CREATE USER USER_PRINCIPAL FOR LOGIN LOGIN_PRINCIPAL;
END
GO

-- Importar el certificado del PRINCIPAL
IF NOT EXISTS (SELECT * FROM sys.certificates WHERE name = 'CERT_PRINCIPAL_PUB')
BEGIN
    CREATE CERTIFICATE CERT_PRINCIPAL_PUB
        AUTHORIZATION USER_PRINCIPAL
        FROM FILE = '/backup/cert_principal.cer';
END
GO

GRANT CONNECT ON ENDPOINT::ENDPOINT_MIRRORING TO LOGIN_PRINCIPAL;
GO

PRINT '>>> MIRROR: certificado del PRINCIPAL importado. LOGIN_PRINCIPAL puede conectarse al endpoint.';
GO
