#!/bin/bash
# =============================================================================
# post-install.sh - Configuración post-instalación de Proxmox VE
# HomeLab - Dell OptiPlex 7050 (i5, 32 GB RAM)
# =============================================================================
set -euo pipefail

echo "[+] Actualizando paquetes de Proxmox..."
apt update && apt upgrade -y

echo "[+] Instalando herramientas básicas..."
apt install -y curl wget vim git sudo bash-completion htop iotop

echo "[+] Configurando zona horaria (America/Bogota)..."
timedatectl set-timezone America/Bogota

echo "[+] Habilitando y verificando NTP..."
timedatectl set-ntp true

echo "[+] Instalación post-Proxmox completada."
echo "[+] Acceda a la web UI: https://<IP_PROXMOX>:8006"