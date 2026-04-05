# Proyecto No. 2 - Database Mirroring en SQL Server

**Base de Datos 2 | Ing. Angel Atilio Maltez C.**

Implementacion de **SQL Server Database Mirroring** (High Safety / High Performance) usando Docker para garantizar la disponibilidad de la base de datos `VentasDB`.

---

## Arquitectura

```
┌─────────────────────┐         ┌─────────────────────┐
│   sql-principal     │◄───────►│    sql-mirror       │
│   (PRINCIPAL)       │  :5022  │    (MIRROR)         │
│   localhost:1433    │         │    localhost:1434    │
└─────────────────────┘         └─────────────────────┘
         │                                │
         └──────────┬──────────────────--─┘
                    │
            shared-backup volume
          (certificados + backups)
```

- **Modo**: High Safety (`SAFETY FULL`) — transacciones sincronas, failover manual
- **Autenticacion**: Certificados (no requiere dominio Windows)
- **Puerto mirroring**: 5022 (interno en ambos contenedores)

---

## Requisitos

- [Docker Desktop](https://www.docker.com/products/docker-desktop/) instalado y corriendo
- Al menos 4 GB de RAM disponibles para Docker
- Puertos `1433`, `1434`, `5022`, `5023` libres en el host

---

## Inicio rapido

```bash
# 1. Clonar / entrar al directorio del proyecto
cd proyecto_2

# 2. Ejecutar el script de configuracion completa
./setup.sh
```

El script realiza automaticamente todos los pasos:
1. Levanta los contenedores
2. Crea `VentasDB` con tablas y datos de prueba
3. Configura endpoints con certificados en ambos servidores
4. Realiza backup en PRINCIPAL y restaura en MIRROR con `NORECOVERY`
5. Intercambia certificados entre servidores
6. Inicia el mirroring en modo **High Safety**

---

## Configuracion manual (paso a paso)

Todos los scripts se ejecutan directamente dentro de los contenedores usando `sqlcmd`.
No se necesita instalar nada adicional en el host.

> **Nota:** El flag `-No` desactiva la validacion del certificado SSL, requerido en `sqlcmd` v18+.

Los comandos se muestran en dos versiones:
- **Mac/Linux** — terminal bash/zsh, continuacion de linea con `\`, background con `&`
- **Windows** — PowerShell, continuacion de linea con `` ` ``, background con `Start-Job`

### Paso 1 — Levantar contenedores

**Mac/Linux:**
```bash
mkdir -p ./backup && chmod 777 ./backup
docker compose up -d
```

**Windows (PowerShell):**
```powershell
New-Item -ItemType Directory -Force -Path .\backup | Out-Null
docker compose up -d
```

Verificar que ambos esten listos (estado `healthy`):

```bash
docker compose ps
```

> SQL Server tarda ~30 segundos en iniciar. Si el estado es `starting`, espera y vuelve a ejecutar `docker compose ps`.

### Paso 2 — Crear BD y datos (PRINCIPAL)

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 \
  -i /scripts/principal/01_init_db.sql -No
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 `
  -i /scripts/principal/01_init_db.sql -No
```

**Validar:** la salida debe mostrar `Clientes: 10`, `Productos: 5`, `Ventas: 5`.

### Paso 3 — Configurar endpoints con certificados

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 \
  -i /scripts/principal/02_endpoint.sql -No

docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 \
  -i /scripts/mirror/01_endpoint.sql -No
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 `
  -i /scripts/principal/02_endpoint.sql -No

docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 `
  -i /scripts/mirror/01_endpoint.sql -No
```

**Validar:** ambos endpoints deben mostrar `STARTED`:
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "SELECT name, state_desc, role_desc FROM sys.database_mirroring_endpoints;"

docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "SELECT name, state_desc, role_desc FROM sys.database_mirroring_endpoints;"
```

### Paso 4 — Backup y restauracion

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 \
  -i /scripts/principal/03_backup.sql -No

docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 \
  -i /scripts/mirror/02_restore.sql -No
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 `
  -i /scripts/principal/03_backup.sql -No

docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 `
  -i /scripts/mirror/02_restore.sql -No
```

**Validar:** VentasDB debe estar en `RESTORING` en el MIRROR:

**Mac/Linux:**
```bash
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "SELECT name, state_desc FROM sys.databases WHERE name = 'VentasDB';"
```

**Windows (PowerShell):**
```powershell
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "SELECT name, state_desc FROM sys.databases WHERE name = 'VentasDB';"
```

### Paso 5 — Intercambiar certificados

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 \
  -i /scripts/shared/04_exchange_certs_principal.sql -No

docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 \
  -i /scripts/shared/04_exchange_certs_mirror.sql -No
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 `
  -i /scripts/shared/04_exchange_certs_principal.sql -No

docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 `
  -i /scripts/shared/04_exchange_certs_mirror.sql -No
```

**Validar:** PRINCIPAL debe tener `CERT_PRINCIPAL` y `CERT_MIRROR_PUB`, MIRROR debe tener `CERT_MIRROR` y `CERT_PRINCIPAL_PUB`:
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "SELECT name FROM sys.certificates WHERE name LIKE 'CERT_%';"

docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "SELECT name FROM sys.certificates WHERE name LIKE 'CERT_%';"
```

### Paso 6 — Preparar direcciones de red

Ambos contenedores estan en la misma red Docker (`mirroring-net`), por lo que **en teoria** pueden resolverse por hostname (`sql-principal`, `sql-mirror`). En la practica, SQL Server a veces no resuelve correctamente el hostname del partner al momento de configurar el mirroring, por lo que se recomienda usar IPs como fallback.

**Intento con hostnames (mas limpio):**

Si los hostnames funcionan no necesitas hacer nada — usalos directamente en el Paso 7 tal como estan.

**Fallback con IPs (si el hostname falla con error 1418):**

**Mac/Linux:**
```bash
IP_PRINCIPAL=$(docker inspect sql-principal --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}')
IP_MIRROR=$(docker inspect sql-mirror --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}')
echo "PRINCIPAL: $IP_PRINCIPAL  |  MIRROR: $IP_MIRROR"
```

**Windows (PowerShell):**
```powershell
$IP_PRINCIPAL = docker inspect sql-principal --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}'
$IP_MIRROR = docker inspect sql-mirror --format '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}'
Write-Host "PRINCIPAL: $IP_PRINCIPAL  |  MIRROR: $IP_MIRROR"
```

> Las variables solo viven en la sesion actual de la terminal. Si cierras la terminal antes del Paso 7, repite este paso.

### Paso 7 — Iniciar mirroring

> **Importante:** Los dos comandos `SET PARTNER` deben ejecutarse casi simultaneamente. El primer comando (MIRROR) se bloquea esperando al segundo (PRINCIPAL).

**Opcion A — Hostnames (intentar primero):**

```bash
# Mac/Linux
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER = 'TCP://sql-principal:5022';" & \
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER = 'TCP://sql-mirror:5022';"
```

```powershell
# Windows (PowerShell)
Start-Job -ScriptBlock {
  docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
    -S localhost -U sa -P Admin@123456 -No `
    -Q "USE master; ALTER DATABASE VentasDB SET PARTNER = 'TCP://sql-principal:5022';"
}
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER = 'TCP://sql-mirror:5022';"
```

**Opcion B — IPs (si la Opcion A falla con error 1418):**

Asegurate de haber ejecutado el Paso 6 para tener las variables `$IP_PRINCIPAL` e `$IP_MIRROR` disponibles.

```bash
# Mac/Linux
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER = 'TCP://$IP_PRINCIPAL:5022';" & \
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER = 'TCP://$IP_MIRROR:5022';"
```

```powershell
# Windows (PowerShell)
Start-Job -ScriptBlock {
  param($ip)
  docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
    -S localhost -U sa -P Admin@123456 -No `
    -Q "USE master; ALTER DATABASE VentasDB SET PARTNER = 'TCP://${ip}:5022';"
} -ArgumentList $IP_PRINCIPAL
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER = 'TCP://${IP_MIRROR}:5022';"
```

**Validar:** el mirroring debe estar `SYNCHRONIZED`:

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "SELECT DB_NAME(database_id) AS BD, mirroring_state_desc AS Estado, mirroring_role_desc AS Rol FROM sys.database_mirroring WHERE mirroring_state IS NOT NULL;"
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "SELECT DB_NAME(database_id) AS BD, mirroring_state_desc AS Estado, mirroring_role_desc AS Rol FROM sys.database_mirroring WHERE mirroring_state IS NOT NULL;"
```

> Si el estado es `SYNCHRONIZING` espera unos segundos y repite la validacion.

Configurar modo High Safety:

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "USE master; ALTER DATABASE VentasDB SET SAFETY FULL;"
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "USE master; ALTER DATABASE VentasDB SET SAFETY FULL;"
```

> Para **High Performance** (asincrono) usar `SET SAFETY OFF` en lugar de `SET SAFETY FULL`.

---

## Diferencia entre modos de mirroring

### High Safety — `SAFETY FULL` (sincrono)

Cada transaccion en el PRINCIPAL debe ser **confirmada por el MIRROR** antes de que el PRINCIPAL la considere confirmada. El flujo es:

```
PRINCIPAL escribe → envia log al MIRROR → espera ACK del MIRROR → confirma al cliente
```

- **Ventaja:** cero perdida de datos en caso de falla — el MIRROR siempre tiene exactamente los mismos datos que el PRINCIPAL.
- **Desventaja:** si el MIRROR no responde (lentitud de red, sobrecarga), el PRINCIPAL se **bloquea** esperando indefinidamente. Las sesiones quedan en estado `DBMIRROR_DBM_EVENT` y los writes dejan de funcionar hasta que el MIRROR responde o se mata la sesion.
- **En entornos Docker** con recursos limitados este bloqueo es mas frecuente porque el MIRROR puede tardar en procesar los logs.
- **Failover:** manual (sin testigo). El MIRROR no asume el rol de PRINCIPAL automaticamente.

Para cambiar a High Safety:

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "USE master; ALTER DATABASE VentasDB SET SAFETY FULL;"
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "USE master; ALTER DATABASE VentasDB SET SAFETY FULL;"
```

### High Performance — `SAFETY OFF` (asincrono)

El PRINCIPAL confirma la transaccion al cliente **sin esperar** al MIRROR. El log se envia al MIRROR en segundo plano.

```
PRINCIPAL escribe → confirma al cliente → envia log al MIRROR (asincrono)
```

- **Ventaja:** el PRINCIPAL nunca se bloquea por culpa del MIRROR — los writes son inmediatos independientemente del estado del MIRROR.
- **Desventaja:** si el PRINCIPAL falla antes de que el MIRROR reciba los ultimos logs, se pierden esas transacciones (perdida de datos potencial).
- **Failover:** siempre manual. Sin confirmacion sincrona no hay garantia de datos completos en el MIRROR.

Para cambiar a High Performance:

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "USE master; ALTER DATABASE VentasDB SET SAFETY OFF;"
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "USE master; ALTER DATABASE VentasDB SET SAFETY OFF;"
```

### Comparacion rapida

| Caracteristica         | High Safety (`FULL`)         | High Performance (`OFF`)       |
|------------------------|------------------------------|--------------------------------|
| Sincronizacion         | Sincrona                     | Asincrona                      |
| Perdida de datos       | Ninguna                      | Posible (ultimas transacciones)|
| Rendimiento de writes  | Menor (espera ACK)           | Mayor (no espera)              |
| Bloqueo si MIRROR lento| Si — writes se cuelgan       | No                             |
| Failover automatico    | Solo con WITNESS             | No disponible                  |
| Caso de uso            | Datos criticos, cero perdida | Alto volumen, mayor rendimiento|

---

**Validar estado final:**

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "SELECT DB_NAME(database_id) AS BD, mirroring_state_desc AS Estado, mirroring_role_desc AS Rol, mirroring_safety_level_desc AS Modo FROM sys.database_mirroring WHERE mirroring_state IS NOT NULL;"
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "SELECT DB_NAME(database_id) AS BD, mirroring_state_desc AS Estado, mirroring_role_desc AS Rol, mirroring_safety_level_desc AS Modo FROM sys.database_mirroring WHERE mirroring_state IS NOT NULL;"
```

Resultado esperado: `SYNCHRONIZED` | `PRINCIPAL` | `FULL`.

#### Si la BD queda en estado de transicion (error 952)

Ejecutar en MIRROR para resetear, luego repetir el Paso 4 y el Paso 7:
```bash
# Mac/Linux
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER OFF;"
```
```powershell
# Windows (PowerShell)
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER OFF;"
```

---

## Pruebas (Parte 3)

### Prueba 1 — Verificar estado del mirroring

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 \
  -i /scripts/tests/01_verify_sync.sql -No
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 `
  -i /scripts/tests/01_verify_sync.sql -No
```

Resultado esperado: `Estado = SYNCHRONIZED`, `Rol = PRINCIPAL`, `Modo = FULL`.

### Prueba 2 — Insertar registros en PRINCIPAL y validar sincronizacion

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 \
  -i /scripts/tests/02_insert_test.sql -No
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 `
  -i /scripts/tests/02_insert_test.sql -No
```

> El MIRROR no acepta consultas directas mientras esta en modo espejo. Los datos insertados en el PRINCIPAL se sincronizan en tiempo real al MIRROR y se verifican despues del failover.

> **Si el INSERT se queda colgando:** esto ocurre en modo High Safety (`SAFETY FULL`) porque el PRINCIPAL espera confirmacion del MIRROR antes de completar cada escritura. En entornos Docker con recursos limitados el MIRROR puede volverse lento y causar bloqueos indefinidos. Para resolver esto, cambia a modo High Performance en otra terminal y luego reintenta la insercion:
>
> **Mac/Linux:**
> ```bash
> docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
>   -S localhost -U sa -P Admin@123456 -No \
>   -Q "USE master; ALTER DATABASE VentasDB SET SAFETY OFF;"
> ```
>
> **Windows (PowerShell):**
> ```powershell
> docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
>   -S localhost -U sa -P Admin@123456 -No `
>   -Q "USE master; ALTER DATABASE VentasDB SET SAFETY OFF;"
> ```

### Prueba 3 — Simular caida del servidor principal

Detener el contenedor PRINCIPAL para simular una falla brusca:

**Mac/Linux:**
```bash
docker stop sql-principal
```

**Windows (PowerShell):**
```powershell
docker stop sql-principal
```

Verificar el estado del MIRROR — en modo High Safety sin testigo queda `DISCONNECTED`:

**Mac/Linux:**
```bash
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "SELECT DB_NAME(database_id) AS BD, mirroring_state_desc AS Estado, mirroring_role_desc AS Rol FROM sys.database_mirroring WHERE mirroring_state IS NOT NULL;"
```

**Windows (PowerShell):**
```powershell
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "SELECT DB_NAME(database_id) AS BD, mirroring_state_desc AS Estado, mirroring_role_desc AS Rol FROM sys.database_mirroring WHERE mirroring_state IS NOT NULL;"
```

> **Resultado esperado:** `DISCONNECTED`. Sin testigo (WITNESS) no hay failover automatico — el MIRROR detecta que el PRINCIPAL no responde pero no puede asumir el rol de PRINCIPAL por su cuenta.

### Prueba 4 — Verificar datos en el MIRROR despues del failover

Para acceder a los datos hay que promover el MIRROR manualmente a PRINCIPAL:

**Mac/Linux:**
```bash
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER FORCE_SERVICE_ALLOW_DATA_LOSS;"
```

**Windows (PowerShell):**
```powershell
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER FORCE_SERVICE_ALLOW_DATA_LOSS;"
```

Luego verificar que los datos insertados en la Prueba 2 estan disponibles:

**Mac/Linux:**
```bash
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 \
  -i /scripts/tests/03_simulate_failover.sql -No
```

**Windows (PowerShell):**
```powershell
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 `
  -i /scripts/tests/03_simulate_failover.sql -No
```

Resultado esperado: el MIRROR ahora muestra `Rol = PRINCIPAL` y los datos de Clientes incluyen los registros insertados en la Prueba 2.

### Reanudar mirroring despues de restaurar el PRINCIPAL

**Mac/Linux:**
```bash
# 1. Volver a levantar el PRINCIPAL
docker start sql-principal

# 2. Reanudar el mirroring desde el servidor activo (antes MIRROR, ahora PRINCIPAL)
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No \
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER RESUME;"
```

**Windows (PowerShell):**
```powershell
# 1. Volver a levantar el PRINCIPAL
docker start sql-principal

# 2. Reanudar el mirroring desde el servidor activo (antes MIRROR, ahora PRINCIPAL)
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No `
  -Q "USE master; ALTER DATABASE VentasDB SET PARTNER RESUME;"
```

---
## Recuperacion despues del failover

### Comportamiento de los roles tras un failover forzado

Cuando se ejecuta `FORCE_SERVICE_ALLOW_DATA_LOSS` en el MIRROR para promoverlo a PRINCIPAL, los roles quedan **invertidos permanentemente** hasta que se haga un switchback manual:

```
ANTES del failover:
 sql-principal → PRINCIPAL (acepta writes)
 sql-mirror → MIRROR (replica en segundo plano)

DESPUES de docker stop sql-principal + FORCE_SERVICE_ALLOW_DATA_LOSS:
 sql-mirror → PRINCIPAL (promovido, acepta writes)
 sql-principal → MIRROR (cuando vuelve a subir, se reconecta como mirror)
```

> El contenedor que "fallo" no pierde sus datos al hacer `docker stop` + `docker start`,
> porque la capa de escritura del contenedor se conserva entre reinicios.
> Los datos **solo se pierden** con `docker compose down` (que elimina el contenedor).

---

### Escenario A — Reanudar mirroring despues de `docker stop` / `docker start`

Los datos persisten. Solo hay que reconectar el canal de mirroring.

**Paso 1 — Levantar el contenedor que fallo:**

**Mac/Linux:**
```bash
docker start sql-principal
```

**Windows (PowerShell):**
```powershell
docker start sql-principal
```

**Paso 2 — Esperar que SQL Server este listo:**

**Mac/Linux:**
```bash
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
 -S localhost -U sa -P Admin@123456 -No \
 -Q "SELECT 1"
```

**Windows (PowerShell):**
```powershell
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd `
 -S localhost -U sa -P Admin@123456 -No `
 -Q "SELECT 1"
```

**Paso 3 — Reanudar el mirroring desde el PRINCIPAL activo** (quien sea que sea PRINCIPAL ahora):

**Mac/Linux:**
```bash
# Si sql-mirror es ahora el PRINCIPAL (roles invertidos):
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
 -S localhost -U sa -P Admin@123456 -No \
 -Q "USE master; ALTER DATABASE VentasDB SET PARTNER RESUME;"
```

**Windows (PowerShell):**
```powershell
# Si sql-mirror es ahora el PRINCIPAL (roles invertidos):
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
 -S localhost -U sa -P Admin@123456 -No `
 -Q "USE master; ALTER DATABASE VentasDB SET PARTNER RESUME;"
```

SQL Server sincroniza automaticamente las transacciones pendientes al servidor que regresa.

**Paso 4 — Validar que el mirroring volvio a `SYNCHRONIZED`:**

**Mac/Linux:**
```bash
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
 -S localhost -U sa -P Admin@123456 -No \
 -Q "SELECT DB_NAME(database_id) AS BD, mirroring_state_desc, mirroring_role_desc FROM sys.database_mirroring WHERE mirroring_state IS NOT NULL;"
```

**Windows (PowerShell):**
```powershell
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
 -S localhost -U sa -P Admin@123456 -No `
 -Q "SELECT DB_NAME(database_id) AS BD, mirroring_state_desc, mirroring_role_desc FROM sys.database_mirroring WHERE mirroring_state IS NOT NULL;"
```

**Paso 5 (Opcional) — Devolver los roles al estado original** (switchback):

**Mac/Linux:**
```bash
# Ejecutar desde el PRINCIPAL actual para hacer failover limpio al original
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
 -S localhost -U sa -P Admin@123456 -No \
 -Q "USE master; ALTER DATABASE VentasDB SET PARTNER FAILOVER;"
```

**Windows (PowerShell):**
```powershell
# Ejecutar desde el PRINCIPAL actual para hacer failover limpio al original
docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd `
 -S localhost -U sa -P Admin@123456 -No `
 -Q "USE master; ALTER DATABASE VentasDB SET PARTNER FAILOVER;"
```

Despues de esto: `sql-principal` vuelve a ser PRINCIPAL y `sql-mirror` vuelve a ser MIRROR.

---

### Escenario B — Recuperacion despues de `docker compose down`

Los contenedores se destruyen y los datos **se pierden**. Hay que reconstruir desde cero.

**Mac/Linux:**
```bash
# Reset completo
docker compose down
docker compose up -d

# Luego repetir los pasos de configuracion manual desde el Paso 2
```

**Windows (PowerShell):**
```powershell
# Reset completo
docker compose down
docker compose up -d

# Luego repetir los pasos de configuracion manual desde el Paso 2
```

---

### Comparacion de persistencia de datos

| Accion | Contenedor destruido | Datos persisten | Que hacer para reanudar |
|--------|----------------------|-----------------|-------------------------|
| `docker stop` + `docker start` | No | **Si** | Solo `PARTNER RESUME` |
| `docker compose down` (sin `-v`) | Si | No | Repetir desde Paso 2 |
| `docker compose down -v` | Si + volumenes | No | Repetir desde Paso 1 |
| Servidor real falla y vuelve | No aplica | **Si** | Solo `PARTNER RESUME` |

> **Nota conceptual:** en produccion el comportamiento equivale siempre al Escenario A —
> los archivos `.mdf` y `.ldf` viven en disco persistente. SQL Server usa el
> **log de transacciones** para identificar y replicar exactamente las transacciones
> que le faltan al servidor recuperado, sin necesidad de reinstalar ni reconfigurar.

---

## Estructura del proyecto

```
proyecto_2/
├── docker-compose.yml
├── .env                                # Credenciales (SA_PASSWORD)
├── setup.sh                            # Script de configuracion automatica
├── README.md
└── scripts/
    ├── principal/
    │   ├── 01_init_db.sql              # Crear VentasDB, tablas, datos de prueba
    │   ├── 02_endpoint.sql             # Endpoint + certificado del PRINCIPAL
    │   └── 03_backup.sql              # Backup full + log
    ├── mirror/
    │   ├── 01_endpoint.sql             # Endpoint + certificado del MIRROR
    │   └── 02_restore.sql             # Restaurar con NORECOVERY
    ├── shared/
    │   ├── 04_exchange_certs_principal.sql  # Importar cert MIRROR en PRINCIPAL
    │   └── 04_exchange_certs_mirror.sql     # Importar cert PRINCIPAL en MIRROR
    ├── 05_start_mirroring.sql          # Referencia de comandos de mirroring
    └── tests/
        ├── 01_verify_sync.sql          # Verificar estado y sincronizacion
        ├── 02_insert_test.sql          # Prueba de insercion y replicacion
        └── 03_simulate_failover.sql    # Simular falla y failover
```

---

## Comandos utiles

Los siguientes comandos son iguales en Mac/Linux y Windows:

```bash
# Ver logs de los contenedores
docker compose logs -f sql-principal
docker compose logs -f sql-mirror

# Detener todo
docker compose down

# Detener y eliminar volumenes (reset completo)
docker compose down -v
```

Sesion interactiva de sqlcmd:

**Mac/Linux:**
```bash
docker exec -it sql-principal /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No

docker exec -it sql-mirror /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P Admin@123456 -No
```

**Windows (PowerShell):**
```powershell
docker exec -it sql-principal /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No

docker exec -it sql-mirror /opt/mssql-tools18/bin/sqlcmd `
  -S localhost -U sa -P Admin@123456 -No
```

---

## Analisis (Parte 4)

| Pregunta | Respuesta |
|----------|-----------|
| Modo configurado | High Safety (`SAFETY FULL`) — transacciones confirmadas en ambos servidores |
| Failover | Manual (sin testigo). Con WITNESS configurado seria automatico |
| Conexiones de usuario | Se interrumpen momentaneamente durante el failover; la app debe reconectar al nuevo principal |
| Ventajas del mirroring | Alta disponibilidad, configuracion relativamente simple, sin licencias adicionales |
| Desventajas | Depreciado desde SQL Server 2012, MIRROR no acepta lecturas, un solo BD por sesion de mirroring |
| Limitaciones vs Always On | Always On: multiples replicas legibles, bases de datos multiples, mejor RTO/RPO, soportado activamente |

---

## Notas importantes

- Database Mirroring esta **depreciado** desde SQL Server 2012 pero sigue funcional en SQL Server 2019.
- El servidor MIRROR **no acepta conexiones de lectura** (a diferencia de Always On Availability Groups).
- Para failover automatico se necesita un tercer contenedor como **WITNESS**.
- En produccion se recomienda usar **Always On Availability Groups** para nuevas implementaciones.

---

**Fecha de entrega:** Martes 7 y Jueves 9 de Abril 2026
