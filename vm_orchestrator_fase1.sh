#!/usr/bin/env bash
# Orquestador Fase 1 (SOLO llama a scripts que YA existen en cada servidor)
set -euo pipefail

# Conexión (tu PC -> gateway)
HOST=10.20.12.43
USER=ubuntu
OFS_PORT=5805
W1_PORT=5802
W2_PORT=5803
W3_PORT=5804

# Parámetros de red
OFS_BRIDGE="OFS"
OFS_IFACES="ens4 ens5 ens6  ens7"   # troncales OFS hacia workers y hacia el HeadNode
W_UPLINK="ens4"               # uplink del worker hacia OFS

ssh_ofs(){ ssh -t -p "$OFS_PORT" "$USER@$HOST" "$@"; }
ssh_w1(){  ssh -t -p "$W1_PORT"  "$USER@$HOST" "$@"; }
ssh_w2(){  ssh -t -p "$W2_PORT"  "$USER@$HOST" "$@"; }
ssh_w3(){  ssh -t -p "$W3_PORT"  "$USER@$HOST" "$@"; }

# Comprobación: existencia de scripts remotos
echo "[check] verificando scripts remotos..."
ssh_ofs 'test -x ~/scripts/init_ofs.sh'
ssh_w1  'test -x ~/scripts/init_worker.sh && test -x ~/scripts/vm_create.sh'
ssh_w2  'test -x ~/scripts/init_worker.sh && test -x ~/scripts/vm_create.sh'
ssh_w3  'test -x ~/scripts/init_worker.sh && test -x ~/scripts/vm_create.sh'
echo "[ok] scripts presentes."

echo "[1/3] OFS -> init_ofs.sh (bridge: $OFS_BRIDGE, ifaces: $OFS_IFACES)"
ssh_ofs "bash -lc '~/scripts/init_ofs.sh $OFS_BRIDGE \"$OFS_IFACES\"'"

echo "[2/3] Workers -> init_worker.sh (uplink: $W_UPLINK)"
ssh_w1 "bash -lc '~/scripts/init_worker.sh br-int \"$W_UPLINK\"'"
ssh_w2 "bash -lc '~/scripts/init_worker.sh br-int \"$W_UPLINK\"'"
ssh_w3 "bash -lc '~/scripts/init_worker.sh br-int \"$W_UPLINK\"'"

echo "[3/3] Crear VMs (VM1→100 :11 / VM2→200 :12 / VM3→300 :13, …)"
ssh_w1 "bash -lc '~/scripts/vm_create.sh vm1 br-int 100 11 && ~/scripts/vm_create.sh vm2 br-int 200 12 && ~/scripts/vm_create.sh vm3 br-int 300 13'"
ssh_w2 "bash -lc '~/scripts/vm_create.sh vm1 br-int 100 21 && ~/scripts/vm_create.sh vm2 br-int 200 22 && ~/scripts/vm_create.sh vm3 br-int 300 23'"
ssh_w3 "bash -lc '~/scripts/vm_create.sh vm1 br-int 100 31 && ~/scripts/vm_create.sh vm2 br-int 200 32 && ~/scripts/vm_create.sh vm3 br-int 300 33'"

echo "✅ Fase 1 OK."
