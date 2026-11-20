# Networking Labs Guide

## Documents

| | |
|---|---|
| 📋 **[learning-plan.md](learning-plan.md)** | Lab objectives, key concepts, and AWS mappings for each lab |
| 🗺 **guide.md** | ← You are here: concepts, explanations and a diagram for every lab |
| 📖 **[README.md](README.md)** | VM setup and step-by-step lab commands |

---

## Phase 1: L2 Basics

When `host1` sends a ping to `host2`, the packet carries two kinds of address:

- **IP (Internet Protocol) address:** which host the packet is for.
- **MAC (media access control) address:** which network interface on the local segment should pick up the frame.

Networking splits the work of delivering a packet into layers. These labs use the bottom three:

- **Layer 1 (L1), physical:** moves bits over a cable. A hub works at this layer: it repeats every bit out of every port.
- **Layer 2 (L2), data link:** moves frames between interfaces on one segment, by MAC address. A switch works at this layer.
- **Layer 3 (L3), network:** moves packets between segments, by IP address. A router works at this layer. Routing starts in Phase 3.

Phase 1 shows how a host finds the MAC address for an IP address, and how a switch delivers frames by MAC address.

### Lab 1.1: First Topology
> 📋 [Learning objectives](learning-plan.md#lab-11-environment-setup) · 📖 [Commands](README.md#lab-11--first-topology)

**The idea:** two hosts on one switch can talk as soon as each knows the other's MAC address. The first ping triggers an ARP exchange to learn it.

![Lab 1.1: two hosts on a Linux bridge, and the ARP exchange that comes before the first ping](diagrams/lab1.1-first-topology.svg)

**Concepts**

- **Containerlab topology:** a YAML file that lists nodes and links.
  - Each node runs as a container.
  - Each link is a veth (virtual Ethernet) pair: two interfaces joined so that a frame sent into one comes out of the other.
  - `containerlab deploy` builds the lab from the file, and `containerlab destroy` removes it.
- **Linux bridge:** the Linux kernel's software switch. Interfaces attached to a bridge exchange frames as if they were plugged into the same physical switch. Containerlab doesn't create bridges, so you create `bridge1` on the Ubuntu virtual machine (VM) before deploying.
- **Subnet and prefix length:** an address written as 192.168.1.1/24 has two parts.
  - The /24 is the prefix length. The first 24 bits, 192.168.1, name the network. The remaining 8 bits, .1, name the host.
  - Hosts whose addresses share the network part are in the same subnet. They reach each other directly at Layer 2.
  - Traffic for any other subnet has to go through a router, which Phase 3 covers.
  - This way of writing a network, an address plus a prefix length, is called CIDR (Classless Inter-Domain Routing) notation.
- **MAC address:** a 48-bit address that identifies one network interface, written like `aa:c1:ab:12:34:56`. Every Ethernet frame carries a source MAC address and a destination MAC address.
- **ARP (Address Resolution Protocol):** how a host finds the MAC address for an IP address on its own segment.
  - The host sends a request to every interface on the segment: "who has 192.168.1.2?"
  - The interface that owns 192.168.1.2 replies with its MAC address.
  - The asking host keeps the answer in its ARP cache, which `arp -n` shows.

**How it works:** `host1` pings 192.168.1.2.

1. 192.168.1.2 is in `host1`'s own subnet, 192.168.1.0/24, so `host1` delivers the packet directly, without a router.
2. To build the frame, `host1` needs `host2`'s MAC address. `host1` has no ARP cache entry for 192.168.1.2 yet.
3. `host1` sends an ARP request to the broadcast address, `ff:ff:ff:ff:ff:ff`. `bridge1` delivers the request to `host2`.
4. `host2` replies straight to `host1`'s MAC address.
5. `host1` caches the answer, and sends the ICMP (Internet Control Message Protocol) echo request in a frame addressed to `host2`'s MAC address.

**Only the first ping needs ARP.**

- A second ping uses the cached entry, so a capture shows ICMP and no ARP.
- Linux checks a cache entry again after a while, so a long-running ping still shows an occasional ARP exchange.

**In AWS:** an EC2 instance sends ARP requests like any Linux host. The VPC network answers each request itself, so the request never reaches the other instances in the subnet.

### Lab 1.2: L2 Connectivity
> 📋 [Learning objectives](learning-plan.md#lab-12-layer-2-connectivity) · 📖 [Commands](README.md#lab-12--l2-connectivity)

**The idea:** a switch learns which port each MAC address is behind, and sends a frame only out of that port. Frames for an unknown address, and broadcasts, go out of every port.

![Lab 1.2: three hosts on one bridge, an ARP request flooded to all and the reply sent to host1 only](diagrams/lab1.2-l2-connectivity.svg)

**Concepts**

- **MAC learning:** when a frame arrives on a port, the switch records the frame's source MAC address against that port. The table of these entries is the FDB (forwarding database). `bridge fdb show br sw1` prints it.
- **Unicast and broadcast frames:**
  - A unicast frame has one destination MAC address.
  - A broadcast frame is addressed to `ff:ff:ff:ff:ff:ff`, which means every interface on the segment.
- **Flooding:** sending a frame out of every port except the one it arrived on. A switch floods every broadcast. It also floods a unicast frame whose destination MAC address isn't in its FDB yet.
- **Collision domain:** the set of interfaces whose frames can collide.
  - On a shared, half-duplex segment, only one interface can transmit at a time. If two transmit at once, both frames are damaged and have to be sent again.
  - A hub repeats every bit out of every port, so all of its hosts share one collision domain.
  - A switch receives each frame whole and sends it on, so each switch port is its own collision domain.
  - On a full-duplex link, each direction has its own path, so frames can't collide at all. Every link in these labs is a full-duplex veth pair.
- **Broadcast domain:** the set of interfaces that one broadcast frame reaches.
  - A switch floods broadcasts out of every port, so all of its hosts are one broadcast domain. In this lab, all three hosts are one broadcast domain.
  - A router doesn't forward broadcasts, so each router interface starts a new broadcast domain.
  - A VLAN also splits a switch into separate broadcast domains. Phase 2 covers VLANs.

![Collision and broadcast domains: a hub makes one of each, a switch makes a collision domain per port but one broadcast domain, and a router splits broadcast domains](diagrams/phase1-domains.svg)

**How it works:** `host1` pings `host3` at 10.0.0.3.

1. `host1` sends an ARP request as a broadcast.
2. The request enters `sw1` on `eth1`, so `sw1` learns that `host1`'s MAC address is behind `eth1`.
3. The request is a broadcast, so `sw1` floods it out of `eth2` and `eth3`.
4. `host2` receives the request, sees that it doesn't own 10.0.0.3, and drops it.
5. `host3` replies with a unicast frame to `host1`'s MAC address.
6. `sw1` already has `host1` in its FDB, so the reply leaves on `eth1` only. `host2` never sees the reply.

**Every host processes every broadcast.**

- `host2` had to receive and inspect an ARP request meant for `host3`.
- With three hosts, the cost is nothing. With hundreds of hosts on one segment, every broadcast reaches every one of them.
- Splitting a network into smaller broadcast domains, with VLANs and routers, limits how far each broadcast travels.

**In AWS:**

- A VPC doesn't support broadcast.
- The VPC network answers ARP requests itself, so no instance sees another instance's ARP traffic.
- So a subnet doesn't behave as a broadcast domain or a collision domain.

<details>
<summary>Go deeper</summary>

- **FDB entries expire.** If a MAC address sends nothing for a while, the bridge removes its entry. The next frame for that address is flooded again, until the bridge relearns where the address lives.
- **Learning uses the source address, forwarding uses the destination address.** `sw1` learned `host1`'s port from the ARP request's source MAC address. `sw1` used that entry later to forward the reply, whose destination MAC address was `host1`'s.

</details>

---

## Phase 2: VLANs & Trunking

### Lab 2.1: Basic VLANs (Access Ports)
> 📋 [Learning objectives](learning-plan.md#lab-21-basic-vlan-configuration) · 📖 [Commands](README.md#lab-21--basic-vlans)

Two VLANs on a single VLAN-aware bridge. Intra-VLAN traffic is permitted; inter-VLAN is blocked.

![Lab 2.1: one VLAN-aware switch with sales in VLAN 10 and eng in VLAN 20, two separate broadcast domains](diagrams/lab2.1-vlans.svg)

### Lab 2.2: VLAN Trunking (802.1Q)
> 📋 [Learning objectives](learning-plan.md#lab-22-vlan-trunking-8021q) · 📖 [Commands](README.md#lab-22--vlan-trunking)

VLANs 10 and 20 span two switches via a tagged 802.1Q trunk link.

![Lab 2.2: two switches joined by an 802.1Q trunk, and a VLAN 10 frame tagged on the trunk and untagged at each end](diagrams/lab2.2-trunking.svg)

---

## Phase 3: Layer 3 Routing & ENI Concepts

### Lab 3.1: Inter-VLAN Routing (Router-on-a-Stick)
> 📋 [Learning objectives](learning-plan.md#lab-31-inter-vlan-routing-router-on-a-stick) · 📖 [Commands](README.md#lab-31--inter-vlan-routing-router-on-a-stick)

A single FRR router uses 802.1Q subinterfaces to route between VLANs via a trunk uplink from the switch.

![Lab 3.1: router on a stick, with a packet between VLANs going up the trunk and back down it](diagrams/lab3.1-intervlan.svg)

### Lab 3.2: Layer 3 Switch (SVIs)
> 📋 [Learning objectives](learning-plan.md#lab-32-layer-3-switch-svi) · 📖 [Commands](README.md#lab-32--layer-3-switch-svis)

Routing happens inside the switch itself via Switched Virtual Interfaces — no external router needed.

![Lab 3.2: SVIs route between VLANs inside the switch, compared with lab 3.1](diagrams/lab3.2-svi.svg)

### Lab 3.3: ENI Simulation
> 📋 [Learning objectives](learning-plan.md#lab-33-virtual-network-interfaces-eni-concepts) · 📖 [Commands](README.md#lab-33--eni-simulation)

Demonstrates multi-homing, floating IPs, and moving an interface between network namespaces. Subnet-1 is a bridge inside `vpc-router`.

![Lab 3.3: instance-a has an ENI in each subnet, a floating IP moves with a gratuitous ARP, and a whole veth ENI moves between instances keeping its MAC](diagrams/lab3.3-eni.svg)

---

## Phase 4: BGP Fundamentals

### Lab 4.1: Basic eBGP Peering
> 📋 [Learning objectives](learning-plan.md#lab-41-basic-bgp-peering) · 📖 [Commands](README.md#lab-41--basic-bgp-peering)

Two routers in separate autonomous systems exchange prefixes over an eBGP session.

![Lab 4.1: one eBGP session between AS 65001 and AS 65002, its states, and two ways to break it](diagrams/lab4.1-bgp-basic.svg)

### Lab 4.2: BGP Attributes & Path Selection
> 📋 [Learning objectives](learning-plan.md#lab-42-bgp-attributes--path-selection) · 📖 [Commands](README.md#lab-42--bgp-attributes--path-selection)

Triangle of three ASes. `router-c` has two paths to `router-a` — used to explore LOCAL_PREF, MED, and AS-PATH prepending.

![Lab 4.2: router-c's two paths to 192.168.1.0/24, the best-path order, and what each experiment changes](diagrams/lab4.2-bgp-attributes.svg)

### Lab 4.3: iBGP with Route Reflector
> 📋 [Learning objectives](learning-plan.md#lab-43-ibgp-and-route-reflectors) · 📖 [Commands](README.md#lab-43--ibgp-with-route-reflector)

Four routers in AS 65000. `rr1` acts as a route reflector, eliminating the need for a full iBGP mesh.

![Lab 4.3: four iBGP sessions to rr1 instead of a six-session full mesh, and the next-hop problem with its next-hop-self force fix](diagrams/lab4.3-ibgp-rr.svg)

### Lab 4.4: OSPF Under iBGP
> 📋 [Learning objectives](learning-plan.md#lab-44-ospf-under-ibgp) · 📖 [Commands](README.md#lab-44--ospf-under-ibgp)

A triangle in AS 65000. OSPF carries loopbacks, and iBGP peers between them, so a session survives a single link failure.

![Lab 4.4: iBGP between loopbacks over OSPF survives the r1-r3 link failing, and removing OSPF drops the sessions](diagrams/lab4.4-ospf-ibgp.svg)

### Lab 4.5: Anycast
> 📋 [Learning objectives](learning-plan.md#lab-45-anycast) · 📖 [Commands](README.md#lab-45--anycast)

Both servers use 203.0.113.1 and announce 203.0.113.0/24, so each user reaches the server closest in AS hops.

![Lab 4.5: two servers announce 203.0.113.0/24, a failed service black-holes traffic, withdrawing the route moves users](diagrams/lab4.5-anycast.svg)

---

## Phase 5: AWS Direct Connect Simulation

### Lab 5.1: Direct Connect Architecture Overview
> 📋 [Learning objectives](learning-plan.md#lab-51-direct-connect-architecture-overview) · 📖 [Commands](README.md#lab-51--direct-connect-architecture-overview)

Minimal L3-only chain introducing component names and roles before BGP is added in later labs.

![Lab 5.1: five routed hops named for their AWS roles, with static routes needed in both directions](diagrams/lab5.1-dx-overview.svg)

### Lab 5.2: Private VIF
> 📋 [Learning objectives](learning-plan.md#lab-52-private-virtual-interface-vif) · 📖 [Commands](README.md#lab-52--private-vif)

BGP over VLAN 100 between on-prem and VPC. Mirrors real AWS DX Private VIF architecture.

![Lab 5.2: eBGP over VLAN 100 through an L2 DX location, and the routes each side advertises](diagrams/lab5.2-private-vif.svg)

### Lab 5.3: Public VIF
> 📋 [Learning objectives](learning-plan.md#lab-53-public-virtual-interface) · 📖 [Commands](README.md#lab-53--public-vif)

Adds a second VIF (VLAN 200) on the same trunk to reach AWS public service endpoints directly over DX. It peers using public IPs, and the AWS side is AS 7224.

![Lab 5.3: private and public VIFs on one trunk, public VIF filtering rules, and AWS's public VIF communities](diagrams/lab5.3-public-vif.svg)

### Lab 5.4: Transit VIF (TGW)
> 📋 [Learning objectives](learning-plan.md#lab-54-transit-virtual-interface-with-tgw) · 📖 [Commands](README.md#lab-54--transit-vif-tgw)

A single DX connection reaches multiple VPCs via a Transit Gateway. On real DX, a transit VIF attaches to a Direct Connect gateway, whose BGP role `aws-edge` also plays here.

![Lab 5.4: one transit VIF reaches three VPCs through the transit gateway, which can isolate VPC-A from VPC-B](diagrams/lab5.4-transit-vif.svg)

### Lab 5.5: Advanced DX: Redundant Connections
> 📋 [Learning objectives](learning-plan.md#lab-55-advanced-dx-scenarios) · 📖 [Commands](README.md#lab-55--redundant-dx-connections)

Active/passive failover across two DX links with BFD. The backup path uses AS-PATH prepending to be less preferred.

![Lab 5.5: primary and prepended backup DX with BFD, how fast each failure is noticed, communities and prefix limits](diagrams/lab5.5-dx-advanced.svg)

### Lab 5.6: ENI Simulation in VPC
> 📋 [Learning objectives](learning-plan.md#lab-56-eni-simulation-in-vpc-context) · 📖 [Commands](README.md#lab-56--eni-simulation-in-vpc)

Three-tier application across public, app, and DB subnets. Demonstrates floating IP failover between DB nodes.

![Lab 5.6: three subnets on the VPC router and the four scenarios: floating IP, whole-ENI move, security group, source/dest check](diagrams/lab5.6-eni-vpc.svg)

### Lab 5.7: Direct Connect Gateway
> 📋 [Learning objectives](learning-plan.md#lab-57-direct-connect-gateway) · 📖 [Commands](README.md#lab-57--direct-connect-gateway)

One private VIF reaches VPCs in two Regions. `dxgw` sits on the backbone segment and reflects routes, but traffic never passes through it.

![Lab 5.7: the data path skips dxgw, dxgw reflects routes with allowed-prefix filters, and a 10.0.0.0/8 supernet from on-prem makes the VPCs hairpin through dx-router](diagrams/lab5.7-dx-gateway.svg)

### Lab 5.8: Site-to-Site VPN as a Backup
> 📋 [Learning objectives](learning-plan.md#lab-58-site-to-site-vpn-as-a-backup) · 📖 [Commands](README.md#lab-58--site-to-site-vpn-as-a-backup)

**The idea:** Direct Connect carries your traffic, and a VPN across the internet waits in case Direct Connect fails. Making the Direct Connect path look worse in BGP won't push AWS onto the VPN. Only a more specific route does.

![Lab 5.8: Direct Connect preferred over a GRE tunnel VPN, and how the VPC chooses between them](diagrams/lab5.8-vpn-backup.svg)

**Concepts**

- **Site-to-Site VPN (virtual private network):** an encrypted connection between your router, called the customer gateway, and a virtual private gateway or transit gateway in AWS. It runs over the public internet. Each VPN connection has two IPsec tunnels to two different AWS endpoints, and routes with either static routes or BGP. A VPN is quick to set up, but its bandwidth and latency depend on the internet.
- **Tunnel:** each packet travels inside a second packet with a new outer header. The internet only routes on that outer header, which carries the two tunnel endpoints' addresses. So the two routers behave as direct neighbours, even though the internet has no route to their inner addresses. GRE (Generic Routing Encapsulation) only adds the outer header. IPsec also encrypts the inner packet, so AWS's VPN uses IPsec.
- **VPC route priority:** a VPC's gateway can learn the same destination from Direct Connect and from a VPN. AWS ranks those routes with fixed rules, not with BGP's normal best-path order.
- **Explained in earlier labs:** [local preference](#lab-42-bgp-attributes--path-selection) and [BFD](#lab-55-advanced-dx-redundant-connections).

**How it works:**

1. `on-prem-router` announces 10.100.0.0/24 twice. One copy goes over the VIF to `aws-edge`. The other goes through `gre1`, a tunnel across `internet` that ends on `vgw`.
2. `vgw` now holds two routes to the same prefix, and has to pick one.
3. `on-prem-router` makes the same choice for traffic heading to AWS. Its local preference of 200 on Direct Connect routes keeps that traffic on Direct Connect.
4. BFD watches the Direct Connect session. When Direct Connect fails silently, BFD notices in about a second, and both sides move to the tunnel.

**Prepending doesn't move AWS onto the VPN.** You can prepend 65001 four times on Direct Connect, and `vgw` still sends everything over Direct Connect. AWS ranks routes in this order:

1. The longest prefix wins.
2. For the same prefix, a Direct Connect route beats any VPN route. The AS path is never compared between the two.

So if you announce 10.100.0.128/25 over the VPN only, AWS sends traffic for that half of the range through the tunnel. In the lab, a local preference of 50 on `vgw`'s VPN routes stands in for AWS's rule.

**In AWS:**

- To send some traffic over a VPN while Direct Connect is up, advertise more specific prefixes on the VPN.
- AS path prepending only decides between routes of the same type, such as two VPN connections.
- A real VPN connection has two IPsec tunnels, where this lab has one GRE tunnel.

<details>
<summary>Go deeper</summary>

- **The full order on a virtual private gateway:** the longest prefix wins first. For the same prefix, Direct Connect BGP routes win, then static VPN routes, then BGP VPN routes. Among BGP VPN routes, the shortest AS path wins. A transit gateway uses a different order, so check its rules separately.
- **Tunnel overhead:** GRE adds 24 bytes, so `gre1`'s MTU (maximum transmission unit) is 1476 bytes, and a full 1500-byte packet no longer fits. IPsec adds more. AWS's VPN supports an MTU of at most 1446 bytes, and doesn't support path MTU discovery. So set the MTU, or clamp TCP's MSS (maximum segment size), on your router.

</details>

### Lab 5.9: BGP MD5 and Jumbo Frames
> 📋 [Learning objectives](learning-plan.md#lab-59-bgp-md5-and-jumbo-frames) · 📖 [Commands](README.md#lab-59--bgp-md5-and-jumbo-frames)

Every hop starts at MTU 1500, and the customer BGP session uses MD5.

![Lab 5.9: an MD5 key mismatch, raising MTU hop by hop, and a path MTU black hole](diagrams/lab5.9-vif-security-mtu.svg)

### Lab 5.10: Dual-Stack VIF
> 📋 [Learning objectives](learning-plan.md#lab-510-dual-stack-vif) · 📖 [Commands](README.md#lab-510--dual-stack-vif)

One VIF carries separate BGP sessions for IPv4 and IPv6.

![Lab 5.10: one VIF with separate IPv4 and IPv6 BGP sessions that fail separately](diagrams/lab5.10-ipv6-vif.svg)

---

## Phase 6: Advanced Topics

### Lab 6.1: ECMP & Load Balancing over DX
> 📋 [Learning objectives](learning-plan.md#lab-61-ecmp-and-load-balancing) · 📖 [Commands](README.md#lab-61--ecmp--load-balancing-over-dx)

Both DX paths active simultaneously with equal cost. Traffic is hash-distributed across them.

![Lab 6.1: both DX paths active with multipath, and how the hash policy splits traffic](diagrams/lab6.1-ecmp.svg)

### Lab 6.2: QoS & Traffic Shaping
> 📋 [Learning objectives](learning-plan.md#lab-62-qos-and-traffic-shaping) · 📖 [Commands](README.md#lab-62--qos--traffic-shaping)

DSCP marking and HTB queuing at the CPE router simulating a rate-limited DX port.

![Lab 6.2: DSCP marking and HTB shaping on the on-prem router, from traffic to DSCP to queue](diagrams/lab6.2-qos.svg)

### Lab 6.3: Monitoring & Troubleshooting
> 📋 [Learning objectives](learning-plan.md#lab-63-monitoring-and-troubleshooting) · 📖 [Commands](README.md#lab-63--monitoring--troubleshooting)

Intentionally broken Private VIF topology. Diagnose and fix deliberate faults in the BGP configs.

![Lab 6.3: the broken private VIF topology and the six diagnostic questions in order](diagrams/lab6.3-troubleshooting.svg)

### Lab 6.4: Advanced ENI Patterns
> 📋 [Learning objectives](learning-plan.md#lab-64-advanced-eni-patterns) · 📖 [Commands](README.md#lab-64--advanced-eni-patterns)

Four concurrent scenarios: appliance cluster failover, per-ENI security isolation, several IPs on one ENI, and a trunk ENI with a VLAN per pod.

![Lab 6.4: one VPC router with four subnets and a trunk, and the four ENI scenarios](diagrams/lab6.4-advanced-eni.svg)

### Lab 6.5: Resiliency: LAGs and Multiple Locations
> 📋 [Learning objectives](learning-plan.md#lab-65-resiliency-lags-and-multiple-locations) · 📖 [Commands](README.md#lab-65--resiliency-lags-and-multiple-locations)

A two-port LAG to location 1, and a single connection to location 2.

![Lab 6.5: a LAG to location 1 and one link to location 2, and what each failure costs](diagrams/lab6.5-resiliency.svg)
