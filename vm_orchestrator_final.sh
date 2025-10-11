#!/usr/bin/env bash
# ============================================================
#  vm_orchestrator_final.sh
#  Autor: Nilo Rkel Cori Ramos
#  Propósito: ejecutar Fase 1 (creación de topología y VMs)
#              + Fase 2 (configuración DHCP, NAT, salida a Internet)
#  Ejecutable desde tu PC local
# ============================================================

set -euo pipefail

# Configuración de conexión principal (Gateway/HeadNode)
HEADNODE="ubuntu@10.20.12.43"

# Puertos SSH para cada servidor remoto
PORT_FASE1_OFS=5805
PORT_FASE1_W1=5802
PORT_FASE1_W2=5803
PORT_FASE1_W3=5804
PORT_FASE2_HEAD=5801

# Colores para output
GREEN="\e[32m"
BLUE="\e[36m"
RESET="\e[0m"

echo -e "${BLUE}===== VALIDANDO SCRIPTS DE FASE 1 Y FASE 2 =====${RESET}"
test -x ./vm_orchestrator_fase1.sh || { echo "❌ Falta vm_orchestrator_fase1.sh"; exit 1; }
test -x ./vm_orchestrator_fase2.sh || { echo "❌ Falta vm_orchestrator_fase2.sh"; exit 1; }
echo -e "${GREEN}[OK] Ambos scripts están presentes y ejecutables.${RESET}"

echo -e "${BLUE}===== EJECUTANDO FASE 1 (Topología y VMs) =====${RESET}"
./vm_orchestrator_fase1.sh

echo -e "${BLUE}===== EJECUTANDO FASE 2 (DHCP y salida a Internet) =====${RESET}"
./vm_orchestrator_fase2.sh

echo -e "${GREEN}=========================================================="
echo -e "✅ LABORATORIO COMPLETO CONFIGURADO CON ÉXITO"
echo -e "   - Topología de red (OFS + Workers + HeadNode)"
echo -e "   - VMs creadas y asociadas a VLANs 100/200/300"
echo -e "   - DHCP y salida a Internet funcionales (ping 8.8.8.8)"
echo -e "==========================================================${RESET}"
