#!/bin/bash
# =============================================================================
# smoke-test.sh - Pruebas básicas de humo (smoke tests) del HomeLab
# Se ejecuta en la rama 'test' antes de promover a 'main'
# =============================================================================
set -euo pipefail

ERRORES=0

check_service() {
  local nombre="$1"
  local url="$2"
  echo -n "Probando $nombre ($url)... "
  if curl -fsS --max-time 10 "$url" >/dev/null 2>&1; then
    echo "OK"
  else
    echo "FALLO"
    ERRORES=$((ERRORES + 1))
  fi
}

echo "=============================================="
echo "  SMOKE TESTS - HomeLab"
echo "=============================================="

# Servicios LXC (Proxmox LAN)
check_service "Pi-hole admin" "http://192.168.1.20/admin"
check_service "Uptime Kuma" "http://192.168.1.22:3001"

# Servicios Docker (VM 1000)
check_service "Nextcloud" "http://192.168.1.30:8080"
check_service "Home Assistant" "http://192.168.1.30:8123"
check_service "Portainer" "http://192.168.1.30:9000"
check_service "Immich" "http://192.168.1.30:2283"

echo ""
echo "=============================================="
if [ "$ERRORES" -eq 0 ]; then
  echo "  TODOS LOS SMOKE TESTS PASARON"
  exit 0
else
  echo "  SE DETECTARON $ERRORES FALLO(S)"
  exit 1
fi