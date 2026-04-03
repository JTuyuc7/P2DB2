-- ============================================================
-- PARTE 2: Intercambio de certificados - Ejecutar en PRINCIPAL
-- Permite que MIRROR se autentique contra el endpoint del PRINCIPAL
-- ============================================================

USE master;
GO

-- Crear login para que el MIRROR pueda conectarse al endpoint
IF NOT EXISTS (SELECT * FROM sys.server_principals WHERE name = 'LOGIN_MIRROR')
BEGIN
    CREATE LOGIN LOGIN_MIRROR WITH PASSWORD = 'LoginMirror@123';
END
GO

IF NOT EXISTS (SELECT * FROM sys.database_principals WHERE name = 'USER_MIRROR')
BEGIN
    CREATE USER USER_MIRROR FOR LOGIN LOGIN_MIRROR;
END
GO

-- Importar el certificado del MIRROR (que el MIRROR exporto en el paso anterior)
IF NOT EXISTS (SELECT * FROM sys.certificates WHERE name = 'CERT_MIRROR_PUB')
BEGIN
    CREATE CERTIFICATE CERT_MIRROR_PUB
        AUTHORIZATION USER_MIRROR
        FROM FILE = '/backup/cert_mirror.cer';
END
GO

-- Conceder permiso de conexion al endpoint
GRANT CONNECT ON ENDPOINT::ENDPOINT_MIRRORING TO LOGIN_MIRROR;
GO

PRINT '>>> PRINCIPAL: certificado del MIRROR importado. LOGIN_MIRROR puede conectarse al endpoint.';
GO
