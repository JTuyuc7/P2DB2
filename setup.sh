#!/usr/bin/env bash
# =============================================================================
# setup.sh - Automatiza la configuracion completa de SQL Server Database Mirroring
# =============================================================================
set -euo pipefail

# Cargar variables de entorno
source .env

SA_PASS="${SA_PASSWORD}"
SQLCMD_PRINCIPAL="docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P ${SA_PASS} -No"
SQLCMD_MIRROR="docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P ${SA_PASS} -No"

# Colores
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

log()     { echo -e "${GREEN}[OK]${NC} $1"; }
info()    { echo -e "${CYAN}[INFO]${NC} $1"; }
warn()    { echo -e "${YELLOW}[WARN]${NC} $1"; }
error()   { echo -e "${RED}[ERROR]${NC} $1"; exit 1; }
step()    { echo -e "\n${CYAN}========================================${NC}"; \
            echo -e "${CYAN}  $1${NC}"; \
            echo -e "${CYAN}========================================${NC}"; }

wait_for_sql() {
    local container=$1
    local label=$2
    local max_attempts=30
    local attempt=0

    info "Esperando que ${label} este listo..."
    until docker exec "${container}" /opt/mssql-tools18/bin/sqlcmd \
        -S localhost -U sa -P "${SA_PASS}" -Q "SELECT 1" -No &>/dev/null; do
        attempt=$((attempt + 1))
        if [ "${attempt}" -ge "${max_attempts}" ]; then
            error "${label} no respondio despues de ${max_attempts} intentos."
        fi
        echo -n "."
        sleep 3
    done
    echo ""
    log "${label} esta listo."
}

run_sql_principal() {
    local script=$1
    local desc=$2
    info "PRINCIPAL: ${desc}"
    docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
        -S localhost -U sa -P "${SA_PASS}" \
        -i "/scripts/${script}" -No || error "Fallo ejecutando ${script} en PRINCIPAL"
    log "Completado: ${desc}"
}

run_sql_mirror() {
    local script=$1
    local desc=$2
    info "MIRROR: ${desc}"
    docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
        -S localhost -U sa -P "${SA_PASS}" \
        -i "/scripts/${script}" -No || error "Fallo ejecutando ${script} en MIRROR"
    log "Completado: ${desc}"
}

run_sql_inline_principal() {
    local query=$1
    local desc=$2
    info "PRINCIPAL: ${desc}"
    docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
        -S localhost -U sa -P "${SA_PASS}" \
        -Q "${query}" -No || error "Fallo query en PRINCIPAL"
}

run_sql_inline_mirror() {
    local query=$1
    local desc=$2
    info "MIRROR: ${desc}"
    docker exec sql-mirror /opt/mssql-tools18/bin/sqlcmd \
        -S localhost -U sa -P "${SA_PASS}" \
        -Q "${query}" -No || error "Fallo query en MIRROR"
}

# =============================================================================
# MAIN
# =============================================================================

step "PASO 1/8 - Levantando contenedores"
mkdir -p ./backup && chmod 777 ./backup
docker compose up -d
log "Contenedores iniciados."

step "PASO 2/8 - Esperando que SQL Server este disponible"
wait_for_sql "sql-principal" "PRINCIPAL"
wait_for_sql "sql-mirror"    "MIRROR"

step "PASO 3/8 - Crear BD VentasDB, tablas y datos de prueba en PRINCIPAL"
run_sql_principal "principal/01_init_db.sql" "Crear VentasDB con tablas y datos"

step "PASO 4/8 - Configurar endpoints de mirroring con certificados"
run_sql_principal "principal/02_endpoint.sql"  "Crear endpoint y certificado en PRINCIPAL"
run_sql_mirror    "mirror/01_endpoint.sql"      "Crear endpoint y certificado en MIRROR"

step "PASO 5/8 - Backup completo del PRINCIPAL"
run_sql_principal "principal/03_backup.sql" "Backup completo + log de VentasDB"

step "PASO 6/8 - Restaurar en MIRROR con NORECOVERY"
run_sql_mirror "mirror/02_restore.sql" "Restaurar VentasDB con NORECOVERY"

step "PASO 7/8 - Intercambiar certificados entre servidores"
run_sql_principal "shared/04_exchange_certs_principal.sql" "Importar cert MIRROR en PRINCIPAL"
run_sql_mirror    "shared/04_exchange_certs_mirror.sql"    "Importar cert PRINCIPAL en MIRROR"

step "PASO 8/8 - Iniciar Database Mirroring"
info "Configurando PARTNER en MIRROR -> apunta a PRINCIPAL..."
run_sql_inline_mirror \
    "USE master; ALTER DATABASE VentasDB SET PARTNER = 'TCP://sql-principal:5022';" \
    "MIRROR: SET PARTNER = PRINCIPAL"

info "Configurando PARTNER en PRINCIPAL -> apunta a MIRROR..."
run_sql_inline_principal \
    "USE master; ALTER DATABASE VentasDB SET PARTNER = 'TCP://sql-mirror:5022';" \
    "PRINCIPAL: SET PARTNER = MIRROR"

info "Configurando modo High Safety (SAFETY FULL)..."
run_sql_inline_principal \
    "USE master; ALTER DATABASE VentasDB SET SAFETY FULL;" \
    "PRINCIPAL: modo High Safety"

echo ""
echo -e "${GREEN}============================================${NC}"
echo -e "${GREEN}  Mirroring configurado exitosamente!${NC}"
echo -e "${GREEN}============================================${NC}"
echo ""

info "Verificando estado del mirroring..."
docker exec sql-principal /opt/mssql-tools18/bin/sqlcmd \
    -S localhost -U sa -P "${SA_PASS}" -No \
    -Q "SELECT DB_NAME(database_id) AS BD, mirroring_state_desc AS Estado, mirroring_role_desc AS Rol, mirroring_safety_level_desc AS Modo FROM sys.database_mirroring WHERE mirroring_state IS NOT NULL;"

echo ""
echo -e "${CYAN}Conexion al PRINCIPAL:${NC} localhost:1433"
echo -e "${CYAN}Conexion al MIRROR:${NC}    localhost:1434"
echo -e "${CYAN}Usuario:${NC} sa  |  ${CYAN}Password:${NC} ${SA_PASS}"
echo ""
echo -e "${YELLOW}Proximos pasos:${NC}"
echo "  - Ejecutar scripts de prueba en scripts/tests/"
echo "  - Ver README.md para instrucciones detalladas"
echo ""
