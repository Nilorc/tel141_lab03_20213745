# 🧠 Automatización de Laboratorios TEL141 – Ingeniería de Redes Cloud

### 📘 Descripción general

Este repositorio contiene los **scripts desarrollados para los Laboratorios 3 y 4** del curso **TEL141 – Ingeniería de Redes Cloud (PUCP)**.  
El propósito es automatizar la creación y configuración de una **topología virtual multi-VLAN** usando **Open vSwitch (OVS)** y **Linux Network Namespaces**, logrando conectividad **de capa 2 y capa 3** entre varias máquinas virtuales (VMs).

---

## 🧩 Descripción de fases

### 🧱 Fase 1 – Laboratorio 3: Conectividad de Capa 2
**Objetivo:**  
Implementar la topología base con namespaces, VMs y bridges interconectados mediante un switch OVS.

**Componentes principales:**
- Bridge OVS (`OFS`) con puertos troncales (`ens4`, `ens5`, `ens6`, `ens7`)
- VMs asociadas a las VLANs 100, 200 y 300
- Enlace físico **ens7 ↔ ens4** conectando **OFS** con **HeadNode**

**Script principal:** `vm_orchestrator_fase1.sh`  
**Lugar de ejecución:** desde la **PC local**

**Resultado esperado:**  
Topología activa, VMs en sus VLAN correspondientes y comunicación L2 (ping entre namespaces).

---

### 🌐 Fase 2 – Laboratorio 4: Conectividad de Capa 3
**Objetivo:**  
Configurar DHCP, gateways internos y salida a Internet mediante NAT desde el HeadNode.

**Componentes principales:**
- Bridge `br-hn` con puertos internos `v100gw`, `v200gw`, `v300gw`
- Namespaces `vlan100ns`, `vlan200ns`, `vlan300ns` como servidores DHCP (`dnsmasq`)
- Gateway centralizado en el HeadNode (192.168.x.1/24)
- NAT y reenvío de paquetes sobre interfaz **ens3 (WAN)**

**Script principal:** `vm_orchestrator_fase2.sh`  
**Lugar de ejecución:** desde la **PC local**

**Resultado esperado:**  
Las VMs obtienen IP dinámica por DHCP y tienen acceso a Internet (ping 8.8.8.8).

---

## ⚙️ Estructura de archivos

| Archivo | Descripción | Ejecución |
|----------|-------------|-----------|
| `init_ofs.sh` | Inicializa el **OpenFlow Switch (OFS)** y configura sus puertos troncales. | server (OFS) |
| `init_headnode.sh` | Configura el **HeadNode**, crea el bridge `br-hn` y habilita el forwarding. | server1 (HeadNode) |
| `net_create.sh` | Crea namespaces DHCP, veths y lanza `dnsmasq` por VLAN. | server1 (HeadNode) |
| `internet_connectivity.sh` | Configura NAT y reglas de forwarding para salida a Internet. | server1 (HeadNode) |
| `vm_orchestrator_fase1.sh` | Orquesta la Fase 1 (topología y VMs). | PC local |
| `vm_orchestrator_fase2.sh` | Orquesta la Fase 2 (DHCP + NAT). | PC local |
| `vm_orchestrator_final.sh` | Ejecuta automáticamente Fase 1 y Fase 2. | PC local |

---

## 🤓 Topologia
<img width="880" height="842" alt="image" src="https://github.com/user-attachments/assets/31925fde-705b-4b1b-bef0-710a1855a8f3" />

## 🚀 Orden de ejecución
```bash
# 1. Clonar el repositorio
git clone https://github.com/<usuario>/<repositorio>.git
cd <repositorio>

# 2. Asignar permisos
chmod +x *.sh

# 3. Ejecutar orquestador final
./vm_orchestrator_final.sh


