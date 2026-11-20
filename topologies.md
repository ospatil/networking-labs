# Network Topology Diagrams — Phases 1–6

## Documents

| | |
|---|---|
| 📋 **[learning-plan.md](learning-plan.md)** | Lab objectives, key concepts, and AWS mappings for each lab |
| 🗺 **topologies.md** | ← You are here — Topology diagrams for every lab |
| 📖 **[README.md](README.md)** | VM setup and step-by-step lab commands |

---

## Phase 1 — L2 Basics

### Lab 1.1 — First Topology
> 📋 [Learning objectives](learning-plan.md#lab-11-environment-setup) · 📖 [Commands](README.md#lab-11--first-topology)

Two hosts connected via a Linux bridge acting as a simple switch. Create the bridge on the VM host before deploying.

```mermaid
graph LR
    host1["host1"]
    bridge1(["bridge1 🔀"])
    host2["host2"]

    host1 --- bridge1 --- host2
```

### Lab 1.2 — L2 Connectivity
> 📋 [Learning objectives](learning-plan.md#lab-12-layer-2-connectivity) · 📖 [Commands](README.md#lab-12--l2-connectivity)

Three hosts on a shared Linux bridge. Explore MAC learning, ARP, and broadcast domains. Create the bridge on the VM host before deploying.

```mermaid
graph TD
    sw1(["sw1\nLinux Bridge"])

    host1["host1\n10.0.0.1/24"] --- sw1
    host2["host2\n10.0.0.2/24"] --- sw1
    host3["host3\n10.0.0.3/24"] --- sw1
```

---

## Phase 2 — VLANs & Trunking

### Lab 2.1 — Basic VLANs (Access Ports)
> 📋 [Learning objectives](learning-plan.md#lab-21-basic-vlan-configuration) · 📖 [Commands](README.md#lab-21--basic-vlans)

Two VLANs on a single VLAN-aware bridge. Intra-VLAN traffic is permitted; inter-VLAN is blocked.

```mermaid
graph TD
    sw1(["sw1\nVLAN-aware bridge"])

    subgraph VLAN10["VLAN 10 — 10.10.0.0/24"]
        sales1["sales1\n10.10.0.1"]
        sales2["sales2\n10.10.0.2"]
    end

    subgraph VLAN20["VLAN 20 — 10.20.0.0/24"]
        eng1["eng1\n10.20.0.1"]
        eng2["eng2\n10.20.0.2"]
    end

    sales1 --- sw1
    sales2 --- sw1
    eng1   --- sw1
    eng2   --- sw1
```

### Lab 2.2 — VLAN Trunking (802.1Q)
> 📋 [Learning objectives](learning-plan.md#lab-22-vlan-trunking-8021q) · 📖 [Commands](README.md#lab-22--vlan-trunking)

VLANs 10 and 20 span two switches via a tagged 802.1Q trunk link.

```mermaid
graph LR
    subgraph SW1["Switch 1"]
        hsv10["host-sw1-v10\n10.10.0.11  VLAN 10"]
        hsv20["host-sw1-v20\n10.20.0.11  VLAN 20"]
        sw1(["sw1"])
        hsv10 --- sw1
        hsv20 --- sw1
    end

    subgraph SW2["Switch 2"]
        sw2(["sw2"])
        hev10["host-sw2-v10\n10.10.0.22  VLAN 10"]
        hev20["host-sw2-v20\n10.20.0.22  VLAN 20"]
        sw2 --- hev10
        sw2 --- hev20
    end

    sw1 ---|"802.1Q trunk\nVLAN 10 + 20"| sw2
```

---

## Phase 3 — Layer 3 Routing & ENI Concepts

### Lab 3.1 — Inter-VLAN Routing (Router-on-a-Stick)
> 📋 [Learning objectives](learning-plan.md#lab-31-inter-vlan-routing-router-on-a-stick) · 📖 [Commands](README.md#lab-31--inter-vlan-routing-router-on-a-stick)

A single FRR router uses 802.1Q subinterfaces to route between VLANs via a trunk uplink from the switch.

```mermaid
graph LR
    subgraph VLAN10["VLAN 10 — 10.10.0.0/24"]
        hv10["host-v10\n10.10.0.1\ngw 10.10.0.254"]
    end

    subgraph VLAN20["VLAN 20 — 10.20.0.0/24"]
        hv20["host-v20\n10.20.0.1\ngw 10.20.0.254"]
    end

    sw1(["sw1\nL2 switch"])
    r1["router1\neth1.10 → 10.10.0.254\neth1.20 → 10.20.0.254"]

    hv10 --- sw1
    hv20 --- sw1
    sw1 ---|"802.1Q trunk\nVLAN 10 + 20"| r1
```

### Lab 3.2 — Layer 3 Switch (SVIs)
> 📋 [Learning objectives](learning-plan.md#lab-32-layer-3-switch-svi) · 📖 [Commands](README.md#lab-32--layer-3-switch-svis)

Routing happens inside the switch itself via Switched Virtual Interfaces — no external router needed.

```mermaid
graph TD
    l3sw["l3switch\nSVI br0.10 → 10.10.0.254\nSVI br0.20 → 10.20.0.254"]

    subgraph VLAN10["VLAN 10"]
        hv10a["host-v10-a\n10.10.0.1"]
        hv10b["host-v10-b\n10.10.0.2"]
    end

    subgraph VLAN20["VLAN 20"]
        hv20a["host-v20-a\n10.20.0.1"]
        hv20b["host-v20-b\n10.20.0.2"]
    end

    hv10a --- l3sw
    hv10b --- l3sw
    hv20a --- l3sw
    hv20b --- l3sw
```

### Lab 3.3 — ENI Simulation
> 📋 [Learning objectives](learning-plan.md#lab-33-virtual-network-interfaces-eni-concepts) · 📖 [Commands](README.md#lab-33--eni-simulation)

Demonstrates multi-homing, floating IPs, and moving an interface between network namespaces. Subnet-1 is a bridge inside `vpc-router`.

![Lab 3.3: instance-a has an ENI in each subnet, a floating IP moves with a gratuitous ARP, and a whole veth ENI moves between instances keeping its MAC](diagrams/lab3.3-eni.svg)

---

## Phase 4 — BGP Fundamentals

### Lab 4.1 — Basic eBGP Peering
> 📋 [Learning objectives](learning-plan.md#lab-41-basic-bgp-peering) · 📖 [Commands](README.md#lab-41--basic-bgp-peering)

Two routers in separate autonomous systems exchange prefixes over an eBGP session.

```mermaid
graph LR
    ra["router-a\nAS 65001\nlo: 192.168.1.1/24\nlink: 10.0.0.1/30"]
    rb["router-b\nAS 65002\nlo: 172.16.0.1/24\nlink: 10.0.0.2/30"]

    ra <-->|"eBGP"| rb
```

### Lab 4.2 — BGP Attributes & Path Selection
> 📋 [Learning objectives](learning-plan.md#lab-42-bgp-attributes--path-selection) · 📖 [Commands](README.md#lab-42--bgp-attributes--path-selection)

Triangle of three ASes. `router-c` has two paths to `router-a` — used to explore LOCAL_PREF, MED, and AS-PATH prepending.

![Lab 4.2: router-c's two paths to 192.168.1.0/24, the best-path order, and what each experiment changes](diagrams/lab4.2-bgp-attributes.svg)

### Lab 4.3 — iBGP with Route Reflector
> 📋 [Learning objectives](learning-plan.md#lab-43-ibgp-and-route-reflectors) · 📖 [Commands](README.md#lab-43--ibgp-with-route-reflector)

Four routers in AS 65000. `rr1` acts as a route reflector, eliminating the need for a full iBGP mesh.

![Lab 4.3: four iBGP sessions to rr1 instead of a six-session full mesh, and the next-hop problem with its next-hop-self force fix](diagrams/lab4.3-ibgp-rr.svg)

### Lab 4.4 — OSPF Under iBGP
> 📋 [Learning objectives](learning-plan.md#lab-44-ospf-under-ibgp) · 📖 [Commands](README.md#lab-44--ospf-under-ibgp)

A triangle in AS 65000. OSPF carries loopbacks, and iBGP peers between them, so a session survives a single link failure.

![Lab 4.4: iBGP between loopbacks over OSPF survives the r1–r3 link failing, and removing OSPF drops the sessions](diagrams/lab4.4-ospf-ibgp.svg)

### Lab 4.5 — Anycast
> 📋 [Learning objectives](learning-plan.md#lab-45-anycast) · 📖 [Commands](README.md#lab-45--anycast)

Both servers use 203.0.113.1 and announce 203.0.113.0/24, so each user reaches the server closest in AS hops.

![Lab 4.5: two servers announce 203.0.113.0/24, a failed service black-holes traffic, withdrawing the route moves users](diagrams/lab4.5-anycast.svg)

---

## Phase 5 — AWS Direct Connect Simulation

### Lab 5.1 — Direct Connect Architecture Overview
> 📋 [Learning objectives](learning-plan.md#lab-51-direct-connect-architecture-overview) · 📖 [Commands](README.md#lab-51--direct-connect-architecture-overview)

Minimal L3-only chain introducing component names and roles before BGP is added in later labs.

![Lab 5.1: five routed hops named for their AWS roles, with static routes needed in both directions](diagrams/lab5.1-dx-overview.svg)

### Lab 5.2 — Private VIF
> 📋 [Learning objectives](learning-plan.md#lab-52-private-virtual-interface-vif) · 📖 [Commands](README.md#lab-52--private-vif)

BGP over VLAN 100 between on-prem and VPC. Mirrors real AWS DX Private VIF architecture.

![Lab 5.2: eBGP over VLAN 100 through an L2 DX location, and the routes each side advertises](diagrams/lab5.2-private-vif.svg)

### Lab 5.3 — Public VIF
> 📋 [Learning objectives](learning-plan.md#lab-53-public-virtual-interface) · 📖 [Commands](README.md#lab-53--public-vif)

Adds a second VIF (VLAN 200) on the same trunk to reach AWS public service endpoints directly over DX. It peers using public IPs, and the AWS side is AS 7224.

![Lab 5.3: private and public VIFs on one trunk, public VIF filtering rules, and AWS's public VIF communities](diagrams/lab5.3-public-vif.svg)

### Lab 5.4 — Transit VIF (TGW)
> 📋 [Learning objectives](learning-plan.md#lab-54-transit-virtual-interface-with-tgw) · 📖 [Commands](README.md#lab-54--transit-vif-tgw)

A single DX connection reaches multiple VPCs via a Transit Gateway. On real DX, a transit VIF attaches to a Direct Connect gateway, whose BGP role `aws-edge` also plays here.

![Lab 5.4: one transit VIF reaches three VPCs through the transit gateway, which can isolate VPC-A from VPC-B](diagrams/lab5.4-transit-vif.svg)

### Lab 5.5 — Advanced DX: Redundant Connections
> 📋 [Learning objectives](learning-plan.md#lab-55-advanced-dx-scenarios) · 📖 [Commands](README.md#lab-55--redundant-dx-connections)

Active/passive failover across two DX links with BFD. The backup path uses AS-PATH prepending to be less preferred.

![Lab 5.5: primary and prepended backup DX with BFD, how fast each failure is noticed, communities and prefix limits](diagrams/lab5.5-dx-advanced.svg)

### Lab 5.6 — ENI Simulation in VPC
> 📋 [Learning objectives](learning-plan.md#lab-56-eni-simulation-in-vpc-context) · 📖 [Commands](README.md#lab-56--eni-simulation-in-vpc)

Three-tier application across public, app, and DB subnets. Demonstrates floating IP failover between DB nodes.

![Lab 5.6: three subnets on the VPC router and the four scenarios: floating IP, whole-ENI move, security group, source/dest check](diagrams/lab5.6-eni-vpc.svg)

### Lab 5.7 — Direct Connect Gateway
> 📋 [Learning objectives](learning-plan.md#lab-57-direct-connect-gateway) · 📖 [Commands](README.md#lab-57--direct-connect-gateway)

One private VIF reaches VPCs in two Regions. `dxgw` sits on the backbone segment and reflects routes, but traffic never passes through it.

![Lab 5.7: the data path skips dxgw, dxgw reflects routes with allowed-prefix filters, and a 10.0.0.0/8 supernet from on-prem makes the VPCs hairpin through dx-router](diagrams/lab5.7-dx-gateway.svg)

### Lab 5.8 — Site-to-Site VPN as a Backup
> 📋 [Learning objectives](learning-plan.md#lab-58-site-to-site-vpn-as-a-backup) · 📖 [Commands](README.md#lab-58--site-to-site-vpn-as-a-backup)

Direct Connect is preferred, and a tunnel across a simulated internet takes over when it fails.

![Lab 5.8: Direct Connect preferred over a GRE tunnel VPN, and how the VPC chooses between them](diagrams/lab5.8-vpn-backup.svg)

### Lab 5.9 — BGP MD5 and Jumbo Frames
> 📋 [Learning objectives](learning-plan.md#lab-59-bgp-md5-and-jumbo-frames) · 📖 [Commands](README.md#lab-59--bgp-md5-and-jumbo-frames)

Every hop starts at MTU 1500, and the customer BGP session uses MD5.

![Lab 5.9: an MD5 key mismatch, raising MTU hop by hop, and a path MTU black hole](diagrams/lab5.9-vif-security-mtu.svg)

### Lab 5.10 — Dual-Stack VIF
> 📋 [Learning objectives](learning-plan.md#lab-510-dual-stack-vif) · 📖 [Commands](README.md#lab-510--dual-stack-vif)

One VIF carries separate BGP sessions for IPv4 and IPv6.

![Lab 5.10: one VIF with separate IPv4 and IPv6 BGP sessions that fail separately](diagrams/lab5.10-ipv6-vif.svg)

---

## Phase 6 — Advanced Topics

### Lab 6.1 — ECMP & Load Balancing over DX
> 📋 [Learning objectives](learning-plan.md#lab-61-ecmp-and-load-balancing) · 📖 [Commands](README.md#lab-61--ecmp--load-balancing-over-dx)

Both DX paths active simultaneously with equal cost. Traffic is hash-distributed across them.

![Lab 6.1: both DX paths active with multipath, and how the hash policy splits traffic](diagrams/lab6.1-ecmp.svg)

### Lab 6.2 — QoS & Traffic Shaping
> 📋 [Learning objectives](learning-plan.md#lab-62-qos-and-traffic-shaping) · 📖 [Commands](README.md#lab-62--qos--traffic-shaping)

DSCP marking and HTB queuing at the CPE router simulating a rate-limited DX port.

![Lab 6.2: DSCP marking and HTB shaping on the on-prem router, from traffic to DSCP to queue](diagrams/lab6.2-qos.svg)

### Lab 6.3 — Monitoring & Troubleshooting
> 📋 [Learning objectives](learning-plan.md#lab-63-monitoring-and-troubleshooting) · 📖 [Commands](README.md#lab-63--monitoring--troubleshooting)

Intentionally broken Private VIF topology. Diagnose and fix deliberate faults in the BGP configs.

![Lab 6.3: the broken private VIF topology and the six diagnostic questions in order](diagrams/lab6.3-troubleshooting.svg)

### Lab 6.4 — Advanced ENI Patterns
> 📋 [Learning objectives](learning-plan.md#lab-64-advanced-eni-patterns) · 📖 [Commands](README.md#lab-64--advanced-eni-patterns)

Four concurrent scenarios: appliance cluster failover, per-ENI security isolation, several IPs on one ENI, and a trunk ENI with a VLAN per pod.

![Lab 6.4: one VPC router with four subnets and a trunk, and the four ENI scenarios](diagrams/lab6.4-advanced-eni.svg)

### Lab 6.5 — Resiliency: LAGs and Multiple Locations
> 📋 [Learning objectives](learning-plan.md#lab-65-resiliency-lags-and-multiple-locations) · 📖 [Commands](README.md#lab-65--resiliency-lags-and-multiple-locations)

A two-port LAG to location 1, and a single connection to location 2.

![Lab 6.5: a LAG to location 1 and one link to location 2, and what each failure costs](diagrams/lab6.5-resiliency.svg)
