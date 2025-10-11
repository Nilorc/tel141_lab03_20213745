#!/usr/bin/env bash
# Uso:
# sudo ./net_create.sh <NS_NAME> <BR> <VLAN_ID> <SUBNET_CIDR> <GW_IP> <DHCP_START> <DHCP_END>
# Ej.:
# sudo ./net_create.sh vlan100ns br-hn 100 192.168.10.0/24 192.168.10.1 192.168.10.50 192.168.10.200
set -euo pipefail

NS="$1"; BR="$2"; VLAN="$3"; SUBNET="$4"; GW="$5"; DHCP_START="$6"; DHCP_END="$7"

# Derivar octeto .2 para el NS (asumimos /24)
NS_IP="$(echo "$GW" | awk -F. '{print $1"."$2"."$3".2"}')"

# Nombres cortos (<=15 chars)
VETH_HOST="v${VLAN}h"      # lado host (va al OVS/bridge)
VETH_NS="v${VLAN}n"        # lado namespace
GW_IF="v${VLAN}gw"         # puerto interno gateway (HeadNode)

echo "==> Preparando VLAN ${VLAN} en ${BR} | NS=${NS} SUBNET=${SUBNET} GW=${GW}"

# Limpieza previa idempotente
ip netns del "${NS}" 2>/dev/null || true
ovs-vsctl --if-exists del-port "${BR}" "${VETH_HOST}" || true
ip link del "${VETH_HOST}" 2>/dev/null || true
ovs-vsctl --if-exists del-port "${BR}" "${GW_IF}" || true
ip link del "${GW_IF}" 2>/dev/null || true

# Namespace + veth
ip netns add "${NS}"
ip link add "${VETH_HOST}" type veth peer name "${VETH_NS}"
ip link set "${VETH_NS}" netns "${NS}"

# Host-side: ACCESS VLAN en el bridge
ip link set "${VETH_HOST}" up
ovs-vsctl --may-exist add-port "${BR}" "${VETH_HOST}" tag="${VLAN}"

# Gateway en HeadNode: puerto interno + IP .1/24
echo "==> Creando puerto interno gateway ${GW_IF} (VLAN ${VLAN}) en ${BR}"
ovs-vsctl --may-exist add-port "${BR}" "${GW_IF}" tag="${VLAN}" -- set interface "${GW_IF}" type=internal
ip link set "${GW_IF}" up
ip -4 addr flush dev "${GW_IF}" || true
ip addr add "${GW}/24" dev "${GW_IF}"

# Namespace: loopback + .2/24 en v<VLAN>n
ip netns exec "${NS}" ip link set lo up
ip netns exec "${NS}" ip link set "${VETH_NS}" up
ip netns exec "${NS}" ip -4 addr flush dev "${VETH_NS}" || true
ip netns exec "${NS}" ip addr add "${NS_IP}/24" dev "${VETH_NS}"

# (Re)lanzar dnsmasq SOLO dentro del namespace
echo "==> Lanzando dnsmasq en ${NS} (if=${VETH_NS}, router=${GW})"
ip netns exec "${NS}" pkill -f "dnsmasq.*--interface=${VETH_NS}" 2>/dev/null || true
ip netns exec "${NS}" nohup dnsmasq \
  --interface="${VETH_NS}" --bind-interfaces \
  --conf-file= --no-hosts --no-resolv \
  --dhcp-range="${DHCP_START},${DHCP_END},12h" \
  --dhcp-option=3,"${GW}" \
  --dhcp-option=6,8.8.8.8 \
  --log-dhcp >/dev/null 2>&1 &

echo "[OK] VLAN ${VLAN}: ${NS} up | bridge=${BR} | ifaces: ${VETH_HOST}/${VETH_NS}/${GW_IF}"
