#!/usr/bin/env bash
# Uso: sudo ./init_headnode.sh <BRIDGE_HN> <UPLINK_A_OFS> <INET_IF>
# Ej.: sudo ./init_headnode.sh br-hn ens4 ens3
set -euo pipefail

BR=${1:-br-hn}
UPLINK=${2:-ens4}
INET=${3:-ens3}

# Paquetes (idempotente)
export DEBIAN_FRONTEND=noninteractive
apt-get update -y
apt-get install -y openvswitch-switch dnsmasq iproute2 iptables tcpdump

echo "==> Creando/asegurando bridge ${BR}"
ovs-vsctl --may-exist add-br "${BR}"
ip link set "${BR}" up

echo "==> Conectando uplink ${UPLINK} como TRUNK (100,200,300) hacia el OFS"
ip addr flush dev "${UPLINK}" || true
ip link set "${UPLINK}" up
ovs-vsctl --if-exists del-port "${UPLINK}"
ovs-vsctl --may-exist add-port "${BR}" "${UPLINK}"
ovs-vsctl set port "${UPLINK}" trunks=100,200,300

echo "==> Habilitando forwarding"
sysctl -w net.ipv4.ip_forward=1 >/dev/null

# (No metemos reglas FORWARD genéricas aquí; eso lo hace el script de conectividad)
echo "[OK] HeadNode listo: bridge=${BR} uplink(trunk)=${UPLINK} WAN=${INET}"
ovs-vsctl show
