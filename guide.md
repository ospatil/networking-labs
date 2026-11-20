# Networking Labs Guide

## Documents

| | |
|---|---|
| 📋 **[learning-plan.md](learning-plan.md)** | Lab objectives, key concepts, and AWS mappings for each lab |
| 🗺 **guide.md** | ← You are here: topology diagrams for every lab, with explanations being added |
| 📖 **[README.md](README.md)** | VM setup and step-by-step lab commands |

The explanations are complete for Phase 1, the Phase 3 and Phase 4 introductions, Lab 3.4, Lab 5.8 and Phase 7. The remaining lab sections are outlines with topology diagrams.

## Contents

- [Phase 1: L2 Basics](#phase-1-l2-basics)
- [Phase 2: VLANs & Trunking](#phase-2-vlans--trunking)
- [Phase 3: Layer 3 Routing & ENI Concepts](#phase-3-layer-3-routing--eni-concepts)
- [Phase 4: BGP Fundamentals](#phase-4-bgp-fundamentals)
- [Phase 5: AWS Direct Connect Simulation](#phase-5-aws-direct-connect-simulation)
- [Phase 6: Advanced Topics](#phase-6-advanced-topics)
- [Phase 7: More Routing Patterns](#phase-7-more-routing-patterns)

---

## Phase 1: L2 Basics

When `host1` sends a ping to `host2`, the packet carries two kinds of address:

- **IP (Internet Protocol) address:** which host the packet is for.
- **MAC (media access control) address:** which network interface on the local segment should pick up the frame.

Networking splits the work of delivering a packet into layers. These labs use the bottom three:

- **Layer 1 (L1), physical:** moves bits over a cable. A hub works at this layer: it repeats every bit out of every port.
- **Layer 2 (L2), data link:** moves frames between interfaces on one segment, by MAC address. A switch works at this layer.
  - A frame is a packet wrapped in an Ethernet header, which carries a source MAC address and a destination MAC address.
  - A segment is the set of interfaces that reach each other at Layer 2, with no router in between.
- **Layer 3 (L3), network:** moves packets between segments, by IP address. A router works at this layer. Routing starts in Phase 3.

Phase 1 shows how a host finds the MAC address for an IP address, and how a switch delivers frames by MAC address.

### Lab 1.1: First Topology
> 📋 [Learning objectives](learning-plan.md#lab-11-environment-setup) · 📖 [Commands](README.md#lab-11--first-topology)

**The idea:** two hosts on one switch can talk as soon as each knows the other's MAC address. The first ping triggers an ARP exchange to learn it.

![Lab 1.1: two hosts on a Linux bridge, and the ARP exchange that comes before the first ping](diagrams/lab1.1-first-topology.svg)

**Concepts**

- **Containerlab topology:** a file in YAML (YAML Ain't Markup Language), a text format for configuration, that lists nodes and links.
  - Each node runs as a container.
  - Each link is a veth (virtual Ethernet) pair: two interfaces joined so that a frame sent into one comes out of the other.
  - Containerlab builds the lab from the file when you deploy it, and removes it when you destroy it. The [README commands](README.md#how-to-run-any-lab) show both operations.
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
  - The asking host keeps the answer in its ARP cache. To display the cache:

    ```bash
    arp -n
    ```

**How it works:** `host1` pings 192.168.1.2.

1. 192.168.1.2 is in `host1`'s own subnet, 192.168.1.0/24, so `host1` delivers the packet directly, without a router.
2. To build the frame, `host1` needs `host2`'s MAC address. `host1` has no ARP cache entry for 192.168.1.2 yet.
3. `host1` sends an ARP request to the broadcast address, `ff:ff:ff:ff:ff:ff`. `bridge1` delivers the request to `host2`.
4. `host2` replies straight to `host1`'s MAC address.
5. `host1` caches the answer, and sends the ICMP (Internet Control Message Protocol) echo request in a frame addressed to `host2`'s MAC address.

**A ping reuses the MAC address while its ARP cache entry remains usable.**

- A second ping sent while the entry is fresh uses the cached address, so a capture shows ICMP and no ARP.
- Linux checks a cache entry again after a while, so a long-running ping still shows an occasional ARP exchange.

**In AWS (Amazon Web Services):** an EC2 (Elastic Compute Cloud) instance is a virtual machine. It runs inside a VPC (virtual private cloud), an isolated network in AWS. An instance sends ARP requests like any Linux host. The VPC network answers each request itself, so the request never reaches the other instances in the subnet.

### Lab 1.2: L2 Connectivity
> 📋 [Learning objectives](learning-plan.md#lab-12-layer-2-connectivity) · 📖 [Commands](README.md#lab-12--l2-connectivity)

**The idea:** a switch learns which port each MAC address is behind, and sends a frame only out of that port. Frames for an unknown address, and broadcasts, go out of every port.

![Lab 1.2: three hosts on one bridge, an ARP request flooded to all and the reply sent to host1 only](diagrams/lab1.2-l2-connectivity.svg)

**Concepts**

- **MAC learning:** when a frame arrives on a port, the switch records the frame's source MAC address against that port. The table of these entries is the FDB (forwarding database). To print the table from the Ubuntu VM:

  ```bash
  bridge fdb show br sw1
  ```

- **Unicast and broadcast frames:**
  - A unicast frame has one destination MAC address.
  - A broadcast frame is addressed to `ff:ff:ff:ff:ff:ff`, which means every interface on the segment.
- **Flooding:** sending a frame out of every port except the one it arrived on. A switch floods every broadcast. It also floods a unicast frame whose destination MAC address isn't in its FDB yet.
- **Half duplex and full duplex:** whether a link can carry traffic in both directions at the same time.
  - On a half-duplex link, only one side can send at a time. Hubs, and the shared cables of early Ethernet, work this way.
  - On a full-duplex link, each direction has its own path, so both sides send at once. Modern switch ports, and every link in these labs, are full duplex.
- **Collision domain:** the set of interfaces whose frames can collide.
  - On a shared, half-duplex segment, only one interface can transmit at a time. If two transmit at once, both frames are damaged and have to be sent again.
  - A hub repeats every bit out of every port, so all of its hosts share one collision domain.
  - A switch receives each frame whole and sends it on, so each switch port is its own collision domain.
  - On a full-duplex link, each direction has its own path, so frames can't collide at all. Every link in these labs is a full-duplex veth pair.
- **Broadcast domain:** the set of interfaces that one broadcast frame reaches.
  - A switch floods broadcasts out of every port, so all of its hosts are one broadcast domain. In this lab, all three hosts are one broadcast domain.
  - A router doesn't forward broadcasts, so each router interface starts a new broadcast domain.
  - A VLAN (virtual local area network) also splits a switch into separate broadcast domains. Phase 2 covers VLANs.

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

Phases 1 and 2 keep traffic inside one subnet. A router connects subnets. It receives a frame addressed to its own MAC address, reads the IP destination inside, and decides where the packet goes next.

**Concepts**

- **Route:** a prefix, and where to send packets for it: out of an interface, or to a next hop.
- **Routing table:** the list of routes a router or host holds. These labs use FRR (FRRouting), software that runs routing protocols on Linux. To print the table on Linux:

  ```bash
  ip route
  ```

  In FRR's command interface:

  ```text
  show ip route
  ```

- **Connected route:** a route the router creates for each subnet on its own interfaces. `r1` knows 10.1.0.0/24 because `eth1` has the address 10.1.0.1/24.
- **Next hop:** the next router on the path, in a subnet the sending router is connected to. The router sends the frame to the next hop's MAC address, not to the final destination's.
- **Longest prefix match:** when several routes match a destination, the route with the longest prefix wins, because it is the most specific. For 10.2.0.20, 10.2.0.0/24 beats 0.0.0.0/0.
- **Default route and default gateway:** 0.0.0.0/0 matches every address, so it applies when nothing longer matches. On a host, the next hop of the default route is called the default gateway.
- **Host route:** a /32 route, which matches exactly one address.
- **TTL (time to live):** a counter in the IP header. Each router lowers it by one, and drops the packet when it reaches zero. A packet caught in a routing loop dies instead of circling forever. `traceroute` sends packets with TTL 1, then 2, then 3, and each router that drops one reports back, which reveals the path.
- **IP forwarding:** Linux only routes between interfaces when `net.ipv4.ip_forward` is 1. Every router in these labs turns it on.

[Lab 3.4](#lab-34-routing-across-two-routers) builds the two-router path traced in this introduction.

**How a packet crosses two routers:** `host-a` at 10.1.0.10 sends to `host-b` at 10.2.0.20.

1. `host-a` checks its routing table. 10.2.0.20 isn't in its own subnet, so the default route applies, with `r1` at 10.1.0.1 as the default gateway.
2. `host-a` sends an ARP request for 10.1.0.1, and puts the packet in a frame addressed to `r1`'s MAC address.
3. `r1` removes the Ethernet header and looks up 10.2.0.20. The longest match is 10.2.0.0/24, via 10.0.12.2.
4. `r1` lowers the TTL, sends an ARP request for 10.0.12.2, and sends the packet in a new frame addressed to `r2`.
5. `r2` finds 10.2.0.0/24 connected on `eth2`. It sends an ARP request for 10.2.0.20, and delivers the packet to `host-b`.

![A packet crossing two routers: the Ethernet header changes on every link, the source and destination IP addresses stay the same, and r1 picks the longest matching prefix from its routing table](diagrams/phase3-forwarding.svg)

**Source and destination IP addresses stay the same; Ethernet headers change at each router.**

- A MAC address only means something on one segment, so every router writes a new Ethernet header.
- The IP source and destination don't change, so `host-b` sees the packet as coming from 10.1.0.10. NAT (network address translation) changes IP addresses, as shown in [Lab 7.1](#lab-71-an-instance-in-two-subnets-that-routes-and-nats).
- Each router only chooses the next hop. No router knows the whole path. So every router on the way needs a route to the destination, and every router on the way back needs a route to the source.

**In AWS:** every VPC route table has a local route for the VPC's whole address range, so subnets in one VPC reach each other with no extra routes. The VPC router's address in each subnet is the subnet's base address plus one, such as 10.0.1.1 in 10.0.1.0/24.


### Lab 3.1: Inter-VLAN Routing (Router-on-a-Stick)
> 📋 [Learning objectives](learning-plan.md#lab-31-inter-vlan-routing-router-on-a-stick) · 📖 [Commands](README.md#lab-31--inter-vlan-routing-router-on-a-stick)

A single FRR router uses 802.1Q subinterfaces to route between VLANs via a trunk uplink from the switch.

![Lab 3.1: router on a stick, with a packet between VLANs going up the trunk and back down it](diagrams/lab3.1-intervlan.svg)

### Lab 3.2: Layer 3 Switch (SVIs)
> 📋 [Learning objectives](learning-plan.md#lab-32-layer-3-switch-svi) · 📖 [Commands](README.md#lab-32--layer-3-switch-svis)

Routing happens inside the switch through switched virtual interfaces (SVIs), which connect each VLAN to the switch's routing function.

![Lab 3.2: SVIs route between VLANs inside the switch, compared with lab 3.1](diagrams/lab3.2-svi.svg)

### Lab 3.3: ENI Simulation
> 📋 [Learning objectives](learning-plan.md#lab-33-virtual-network-interfaces-eni-concepts) · 📖 [Commands](README.md#lab-33--eni-simulation)

**ENI (elastic network interface):** a virtual network card attached to an instance. Each ENI lives in one subnet and has its own private IP address and MAC address. An instance with two ENIs sits in two subnets at once.

This lab models an instance attached to two networks, a private IP moved between instances, and an interface moved between network namespaces. Subnet-1 is a bridge inside `vpc-router`. The full explanation is still to come.

![Lab 3.3: instance-a has an ENI in each subnet, a floating IP moves with a gratuitous ARP, and a whole veth ENI moves between instances keeping its MAC](diagrams/lab3.3-eni.svg)

### Lab 3.4: Routing Across Two Routers
> 📋 [Learning objectives](learning-plan.md#lab-34-routing-across-two-routers) · 📖 [Commands](README.md#lab-34-routing-across-two-routers)

**The idea:** a packet only reaches a subnet two routers away if every router on the way has a route to the destination. The reply only comes back if every router on the way back has a route to the source. This lab builds the packet walk from the [Phase 3 intro](#phase-3-layer-3-routing--eni-concepts), then breaks it on purpose.

![Lab 3.4: a route in one direction gets the request through but loses the reply, a longer /28 blackhole route beats the /24, and a routing loop ends when the TTL runs out](diagrams/lab3.4-two-routers.svg)

**Concepts**

- **Static route:** a route you add by hand. The [Lab 3.4 commands](README.md#lab-34-routing-across-two-routers) add routes on each router. [Phase 4](#phase-4-bgp-fundamentals) covers routes that routers learn from each other.
- **Blackhole route:** a route that discards every packet it matches. Adding one is a quick way to see which route a router picks.
- **Explained in the Phase 3 intro:** routing tables, next hops, longest prefix match, default routes and TTL.

**How it works:**

1. At first, `r1` and `r2` only have connected routes. `r1` has no route to 10.2.0.0/24, so it drops `host-a`'s ping.
2. A route on `r1` towards 10.2.0.0/24 gets the request to `host-b`. `host-b` replies to 10.1.0.10, but `r2` has no route to 10.1.0.0/24, so `r2` drops the reply.
3. A route on `r2` back to 10.1.0.0/24 completes the path, and the ping works.
4. Captures on each link show the same source and destination IP addresses, with TTL 64, then 63, then 62, inside a new Ethernet header each time.

**A request that arrives proves nothing about the reply.**

- In step 2, a capture on `host-b` shows the request arriving, and the ping still fails.
- Each direction is routed separately, by different routers' tables. When a ping fails, check the return path as well as the forward path.

**A routing loop ends when the TTL runs out.**

- With each router's default route pointing at the other, a packet for an unknown address bounces between `r1` and `r2`.
- Each router lowers the TTL by one. Starting from 64, the packet reaches `r2` with TTL 1, and `r2` drops it and sends `host-a` an ICMP time exceeded message.
- `traceroute` shows the loop as `r1` and `r2` alternating.

**In AWS:** a VPC route table holds the static routes you add, plus routes propagated from gateways. VPC peering needs a route in both VPCs' route tables. With a route on one side only, traffic fails exactly as in step 2.

---

## Phase 4: BGP Fundamentals

A routing table needs a route for every destination. On a small network, you can type the routes in. On a large network, or between organizations, routers have to tell each other what they can reach.

**Concepts**

- **Static routes and network changes:** [Lab 3.4](#lab-34-routing-across-two-routers) introduces static routes. Routers do not exchange updates for those routes, so an unusable route may need a manual change.
- **Dynamic routing protocol:** a protocol that routers use to exchange routes with their neighbours. Each router updates its routing table when the network changes.
- **AS (autonomous system):** a network under one organization's control, with one routing policy, identified by an AS number (ASN). ASNs from 64512 to 65534 are private, for use inside one organization. These labs use private ASNs, and so does AWS: its side of a Direct Connect or VPN (virtual private network) session uses 64512 by default.
- **IGP (interior gateway protocol):** a protocol for routes inside one AS. OSPF (Open Shortest Path First) is one. Every OSPF router learns the whole topology of its area, and computes the shortest path to each destination. [Lab 4.4](#lab-44-ospf-under-ibgp) uses OSPF.
- **BGP (Border Gateway Protocol):** the protocol for routes between ASes, and the one the internet runs on.
  - Two routers form a session: a TCP (Transmission Control Protocol) connection on port 179, between neighbours you configure by hand. BGP doesn't discover its neighbours.
  - The routers exchange UPDATE messages. An UPDATE advertises prefixes the sender can reach, or withdraws prefixes it no longer can.
  - Each advertised route carries attributes, such as the AS path and the next hop.
  - Each router picks one best route per prefix from everything it has heard, and installs that route in its routing table.
- **eBGP and iBGP:** eBGP runs between routers in different ASes. iBGP runs between routers in the same AS.
- **Administrative distance:** when two sources offer the same prefix, the router installs the route from the source with the lower distance. FRR's defaults are connected 0, static 1, eBGP 20, OSPF 110 and iBGP 200. [Lab 4.1](#lab-41-basic-ebgp-peering) puts a static route against a BGP route for the same prefix.
- **AS path:** the list of ASes a route has crossed, newest first. A router rejects any path that contains its own AS, which prevents loops. A shorter AS path is usually preferred.
- **Loopback interface:** a virtual interface that stays up whatever happens to the physical links. Routers use a loopback address as a stable identity, for example as BGP's router ID, or as the address iBGP sessions connect to.

**How BGP spreads a route:** `router-a` owns 192.168.1.0/24.

1. `router-a` advertises 192.168.1.0/24 to `router-b` in an UPDATE. The AS path is 65001, and the next hop is 10.0.12.1, `router-a`'s address on their shared link.
2. `router-b` installs the route: to reach 192.168.1.0/24, forward to 10.0.12.1.
3. `router-b` advertises the route on to `router-c`. It adds its own AS to the front, giving AS path 65002 65001, and sets the next hop to its own address, 10.0.23.1.
4. If 192.168.1.0/24 goes away, `router-a` sends a withdrawal, and each router removes the route in turn.

![Route sources feeding one routing table, and a BGP route crossing three ASes with the AS path growing and the next hop changing at each one](diagrams/phase4-routing.svg)

**BGP carries reachability and policy, not distances.**

- BGP has no measure of link speed or delay. Routers compare routes by attributes, such as local preference and AS path length.
- Each AS sets those attributes to express its own policy. Most of Phase 4 and Phase 5 is about choosing them, and [Lab 4.2](#lab-42-bgp-attributes--path-selection) changes the best path by editing them.
- A router only hears the routes its neighbours choose to advertise. Filtering what you advertise and what you accept protects a network from leaked routes, as [Lab 5.3](#lab-53-public-vif) shows.

**In AWS:** Direct Connect and Site-to-Site VPN both use BGP between your router and AWS. Your routes reach your VPCs as BGP advertisements, and your VPCs' address ranges come back the same way.


### Lab 4.1: Basic eBGP Peering
> 📋 [Learning objectives](learning-plan.md#lab-41-basic-bgp-peering) · 📖 [Commands](README.md#lab-41--basic-bgp-peering)

Two routers in separate autonomous systems exchange prefixes over an eBGP session.

![Lab 4.1: one eBGP session between AS 65001 and AS 65002, its states, and two ways to break it](diagrams/lab4.1-bgp-basic.svg)

### Lab 4.2: BGP Attributes & Path Selection
> 📋 [Learning objectives](learning-plan.md#lab-42-bgp-attributes--path-selection) · 📖 [Commands](README.md#lab-42--bgp-attributes--path-selection)

Three ASes form a triangle. `router-c` has two paths to `router-a`, so you can change the selected path using local preference (LOCAL_PREF), the multi-exit discriminator (MED), and AS path prepending.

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

A private VIF (virtual interface) carries BGP over VLAN 100 between your network and the VPC. The lab models a private connection through AWS Direct Connect (DX).

![Lab 5.2: eBGP over VLAN 100 through an L2 DX location, and the routes each side advertises](diagrams/lab5.2-private-vif.svg)

### Lab 5.3: Public VIF
> 📋 [Learning objectives](learning-plan.md#lab-53-public-virtual-interface) · 📖 [Commands](README.md#lab-53--public-vif)

Adds a second VIF (VLAN 200) on the same trunk to reach AWS public service endpoints directly over DX. It peers using public IPs, and the AWS side is AS 7224.

![Lab 5.3: private and public VIFs on one trunk, public VIF filtering rules, and AWS's public VIF communities](diagrams/lab5.3-public-vif.svg)

### Lab 5.4: Transit VIF (TGW)
> 📋 [Learning objectives](learning-plan.md#lab-54-transit-virtual-interface-with-tgw) · 📖 [Commands](README.md#lab-54--transit-vif-tgw)

A single DX connection reaches multiple VPCs through a transit gateway (TGW). On real DX, a transit VIF attaches to a Direct Connect gateway, whose BGP role `aws-edge` also plays here.

![Lab 5.4: one transit VIF reaches three VPCs through the transit gateway, which can isolate VPC-A from VPC-B](diagrams/lab5.4-transit-vif.svg)

### Lab 5.5: Advanced DX: Redundant Connections
> 📋 [Learning objectives](learning-plan.md#lab-55-advanced-dx-scenarios) · 📖 [Commands](README.md#lab-55--redundant-dx-connections)

Active/passive failover across two DX links with BFD (Bidirectional Forwarding Detection), which checks whether the path to a peer still works. The backup path uses AS-PATH prepending to be less preferred.

![Lab 5.5: primary and prepended backup DX with BFD, how fast each failure is noticed, communities and prefix limits](diagrams/lab5.5-dx-advanced.svg)

### Lab 5.6: ENI Simulation in VPC
> 📋 [Learning objectives](learning-plan.md#lab-56-eni-simulation-in-vpc-context) · 📖 [Commands](README.md#lab-56--eni-simulation-in-vpc)

Three-tier application across public, application and database (DB) subnets. A private IP moves between the database nodes during failover.

![Lab 5.6: three subnets on the VPC router and the four scenarios: floating IP, whole-ENI move, security group, source/dest check](diagrams/lab5.6-eni-vpc.svg)

### Lab 5.7: Direct Connect Gateway
> 📋 [Learning objectives](learning-plan.md#lab-57-direct-connect-gateway) · 📖 [Commands](README.md#lab-57--direct-connect-gateway)

One private VIF reaches VPCs in two Regions. `dxgw` sits on the backbone segment and reflects routes, but traffic never passes through it.

![Lab 5.7: the data path skips dxgw, dxgw reflects routes with allowed-prefix filters, and a 10.0.0.0/8 supernet from on-prem makes the VPCs hairpin through dx-router](diagrams/lab5.7-dx-gateway.svg)

### Lab 5.8: Site-to-Site VPN as a Backup
> 📋 [Learning objectives](learning-plan.md#lab-58-site-to-site-vpn-as-a-backup) · 📖 [Commands](README.md#lab-58--site-to-site-vpn-as-a-backup)

**The idea:** Direct Connect carries your traffic, and a VPN across the internet waits in case Direct Connect fails. Making the Direct Connect path look worse in BGP won't push AWS onto the VPN. While both paths are available, a more specific VPN route moves traffic for that address range onto the VPN.

![Lab 5.8: Direct Connect preferred over a GRE tunnel VPN, and how the VPC chooses between them](diagrams/lab5.8-vpn-backup.svg)

**Concepts**

- **Site-to-Site VPN:** an encrypted connection between your router, called the customer gateway, and a virtual private gateway or transit gateway in AWS. It runs over the public internet. Each VPN connection has two IPsec (Internet Protocol Security) tunnels to two different AWS endpoints, and routes with either static routes or BGP. A VPN is quick to set up, but its bandwidth and latency depend on the internet.
- **Tunnel:** each packet travels inside a second packet with a new outer header. The internet only routes on that outer header, which carries the two tunnel endpoints' addresses. So the two routers behave as direct neighbours, even though the internet has no route to their inner addresses. GRE (Generic Routing Encapsulation) only adds the outer header. IPsec also encrypts the inner packet, so AWS's VPN uses IPsec.
- **VPC route priority:** a VPC's gateway can learn the same destination from Direct Connect and from a VPN. AWS ranks those routes with fixed rules, not with BGP's normal best-path order.
- **Introduced in earlier outlines:** [local preference](#lab-42-bgp-attributes--path-selection) and [BFD](#lab-55-advanced-dx-redundant-connections). Their full explanations are still to come.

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

Every hop starts at MTU 1500, and the customer BGP session uses MD5 (Message Digest 5) authentication.

![Lab 5.9: an MD5 key mismatch, raising MTU hop by hop, and a path MTU black hole](diagrams/lab5.9-vif-security-mtu.svg)

### Lab 5.10: Dual-Stack VIF
> 📋 [Learning objectives](learning-plan.md#lab-510-dual-stack-vif) · 📖 [Commands](README.md#lab-510--dual-stack-vif)

One VIF carries separate BGP sessions for IPv4 and IPv6.

![Lab 5.10: one VIF with separate IPv4 and IPv6 BGP sessions that fail separately](diagrams/lab5.10-ipv6-vif.svg)

---

## Phase 6: Advanced Topics

### Lab 6.1: ECMP & Load Balancing over DX
> 📋 [Learning objectives](learning-plan.md#lab-61-ecmp-and-load-balancing) · 📖 [Commands](README.md#lab-61--ecmp--load-balancing-over-dx)

ECMP (equal-cost multi-path) routing keeps both DX paths active. A hash of each connection selects a path, spreading connections across the links.

![Lab 6.1: both DX paths active with multipath, and how the hash policy splits traffic](diagrams/lab6.1-ecmp.svg)

### Lab 6.2: QoS & Traffic Shaping
> 📋 [Learning objectives](learning-plan.md#lab-62-qos-and-traffic-shaping) · 📖 [Commands](README.md#lab-62--qos--traffic-shaping)

The customer premises equipment (CPE) router marks packets with a differentiated services code point (DSCP) to identify traffic classes. Hierarchical token bucket (HTB) queuing divides bandwidth between those classes before traffic reaches a simulated rate-limited DX port.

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

A link aggregation group (LAG) combines two ports to location 1. A separate connection reaches location 2.

![Lab 6.5: a LAG to location 1 and one link to location 2, and what each failure costs](diagrams/lab6.5-resiliency.svg)

---

## Phase 7: More Routing Patterns

Three patterns outside the Direct Connect path. Each one is built from pieces that earlier labs introduced:

- **Lab 7.1:** an instance that forwards traffic between two subnets and translates addresses on the way. A NAT instance or a network appliance does this job.
- **Lab 7.2:** IP multicast, where one sender reaches many receivers and sends each packet once.
- **Lab 7.3:** the two ways MetalLB makes a Kubernetes service IP reachable on a network with no cloud load balancer.

### Lab 7.1: An Instance in Two Subnets that Routes and NATs
> 📋 [Learning objectives](learning-plan.md#lab-71-an-instance-in-two-subnets-that-routes-and-nats) · 📖 [Commands](README.md#lab-71-an-instance-in-two-subnets-that-routes-and-nats)

**The idea:** an instance becomes a router when three things line up. The subnet's route table sends traffic to the instance, the VPC lets the instance receive traffic addressed to other hosts, and the instance forwards that traffic. NAT then gives the traffic an address the internet can reply to.

![Lab 7.1: nat-instance with an ENI in the public and private subnets, the path from private-host to the internet, and the reply path that needs a policy route](diagrams/lab7.1-nat-instance.svg)

**Concepts**

- **ENIs in this lab:** `nat-instance` has a public-subnet ENI and a private-subnet ENI. [Lab 3.3](#lab-33-eni-simulation) introduces ENIs.
- **Route table target:** each subnet has a route table, and a route's target can be a gateway or a specific ENI. Here the private subnet's route table sends 0.0.0.0/0 to `nat-instance`'s private ENI.
- **Source/destination check:** by default, AWS drops two kinds of packet at an ENI:
  - a packet the ENI sends with a source address other than its own
  - a packet delivered to the ENI with a destination address other than its own

  A router has to do both, so the check has to be off. The setting belongs to each ENI, not to the instance as a whole.
- **IP forwarding on the instance:** `nat-instance` must enable the [Linux forwarding setting from Phase 3](#phase-3-layer-3-routing--eni-concepts) to pass traffic between its two ENIs.
- **Source NAT in this lab:** `nat-instance` rewrites the source address of each outgoing packet to its public ENI's address, 10.0.1.10, and remembers the connection. Replies come back to 10.0.1.10, and NAT rewrites the destination back to the private host. This kind of NAT is also called source NAT, or masquerading.
- **Policy-based routing:** routing on more than the destination address. This rule selects routing table 102 for packets with source address 10.0.2.10:

  ```bash
  ip rule add from 10.0.2.10 table 102
  ```

- **Explained earlier:** [subnets and ARP](#lab-11-first-topology). [Lab 5.6](#lab-56-eni-simulation-in-vpc) outlines moving IPs and ENIs between instances; its full explanation is still to come.

**How it works:** `private-host` fetches `http://198.51.100.10/`.

1. `private-host` sends the request to its default gateway, `vpc-router`.
2. The private subnet's route table, table 200 on `vpc-router`, sends 0.0.0.0/0 to `nat-instance`'s private ENI, `eth2`.
3. The request's destination is 198.51.100.10, not `eth2`'s address. While the check on `eth2` is on, `vpc-router` drops the request at this step. With the check off, `nat-instance` receives it.
4. `nat-instance` forwards the request out of `eth1`, through its default route, and NAT rewrites the source to 10.0.1.10.
5. The internet replies to 10.0.1.10. `nat-instance` rewrites the destination back to 10.0.2.20, and sends the reply out of `eth2`.

**With source NAT in this lab, the private ENI needs its source/destination check off; the public ENI can keep the check on.**

- `eth2` receives packets addressed to the internet, and sends replies that come from the internet. Its check has to be off.
- After NAT, every packet `eth1` sends carries `eth1`'s own address, so `eth1`'s check can stay on.
- Remove NAT, and `eth1` starts sending packets with `private-host`'s address. `eth1`'s check drops them. With that check off too, the request reaches the internet, but the internet has no route back to 10.0.2.20.

**Without a policy route, replies to the private ENI leave through the public ENI.**

- `admin` connects to 10.0.2.10, the private ENI's address, and the request arrives on `eth2`.
- `nat-instance` has one default route, through `eth1`. So the reply leaves `eth1`, with source address 10.0.2.10.
- `eth1`'s source/destination check drops the reply, because 10.0.2.10 isn't `eth1`'s address.
- A policy route for traffic from 10.0.2.10, through `eth2`, sends the reply back out of the ENI the request came in on.

**In AWS:**

- AWS's NAT instance setup turns off the source/destination check, and points the private subnet's 0.0.0.0/0 route at the instance.
- A NAT gateway does the same job as a managed service, with no instance to patch or scale.
- Amazon Linux 2023 adds policy routes for each extra ENI automatically. On other distributions, you add them yourself.

<details>
<summary>Go deeper</summary>

- **How the lab models the VPC:** every ENI has its own link to `vpc-router`. Host routes and proxy ARP join the two private links into one subnet, so traffic between two instances in the same subnet still passes through `vpc-router`. The source/destination check is an iptables chain per ENI on `vpc-router`.
- **Reverse-path filtering:** Linux can drop a packet when the route back to its source leaves through a different interface. `nat-instance` uses loose mode, which only checks that some route back exists. AWS's guidance for a second ENI uses the same setting.

</details>

### Lab 7.2: IP Multicast
> 📋 [Learning objectives](learning-plan.md#lab-72-ip-multicast) · 📖 [Commands](README.md#lab-72-ip-multicast)

**The idea:** a multicast sender sends each packet once, to a group address. Receivers ask to join the group, and routers copy each packet only where the paths to receivers split.

![Lab 7.2: sender, r1 as the RP, r2 as the IGMP querier, and a snooping switch that sends the stream only to rcv1](diagrams/lab7.2-multicast.svg)

**Concepts**

- **Multicast group:** an address in 224.0.0.0/4 that names a stream rather than a host. The range 239.0.0.0/8 is set aside for use inside one organization. This lab uses 239.1.1.1.
- **IGMP (Internet Group Management Protocol):** how a host tells the router on its subnet which groups it wants.
  - The host sends a membership report when it joins a group.
  - One router on the subnet acts as the querier. It asks regularly which groups still have members, and members report again.
  - Linux hosts use IGMP version 3 by default.
- **PIM (Protocol Independent Multicast):** how routers build the delivery tree between subnets. PIM has no routing table of its own. It uses the unicast routes to find the way to a source or to a rendezvous point, defined next.
- **RP (rendezvous point):** in PIM sparse mode, the router where receivers and senders meet.
  - A router with members on its subnet joins a tree towards the RP.
  - The RP connects the sender's traffic to that tree.
  - Every router must agree on the RP's address. Here the RP is `r1`'s loopback, 10.255.0.1.
- **(S,G) and (\*,G) state:** a router's forwarding entry for one source S sending to group G, or for any source sending to G. Each entry has one incoming interface and a list of outgoing interfaces.
- **RPF (reverse path forwarding) check:** a router accepts a group's packets only on the interface it would use to reach the source. The check stops loops, and it's why `r2` needs unicast routes back to 10.1.0.0/24 and to the RP.
- **IGMP snooping:** a switch reads the IGMP reports passing through it, and records which ports have members of which group. The record is the MDB (multicast database). The switch then sends group traffic only to member ports, and to the port towards the router.
  - The switch finds the router's port from the IGMP queries arriving on it.
  - Until the switch has heard a query, it floods multicast to every port. A segment with snooping switches needs a querier: a multicast router, or a switch configured to send queries.
  - After the first query, the switch keeps flooding for the query's maximum response time, which gives members time to report. In this lab, `sw` floods for about 10 seconds after hearing `r2`'s first query.
- **Explained in earlier labs:** [broadcast and flooding](#lab-12-l2-connectivity).

**How it works:** `rcv1` joins 239.1.1.1, then `sender` starts sending.

1. `rcv1`'s kernel sends an IGMP membership report for 239.1.1.1.
2. `sw` records `rcv1`'s port for the group in its MDB. `r2` records that its `eth2` subnet has a member.
3. `r2` sends a PIM join for (\*, 239.1.1.1) towards the RP. `r1` adds its `eth2`, the link to `r2`, to the group's outgoing interfaces.
4. `sender` sends to 239.1.1.1. `r1` is both the RP and the sender's first router, so it forwards the packets down the tree to `r2`.
5. `r2` forwards the packets out of `eth2`, and `sw` sends them only to `rcv1`'s port.
6. Both routers now show (10.1.0.10, 239.1.1.1) state in the multicast routing table:

   ```text
   show ip mroute
   ```

**Without snooping, multicast floods like broadcast.**

- A switch that doesn't snoop can't tell which ports want a group, so it floods group traffic out of every port.
- `bystander` and `rcv2` then receive a stream they never asked for, and have to drop it.
- The cost is the same as broadcast in [Lab 1.2](#lab-12-l2-connectivity).

**The tree shrinks when receivers leave.**

- When the last member on `r2`'s subnet leaves, `r2` sends a PIM prune towards `r1`.
- `r1` removes the link to `r2` from the group's outgoing interfaces, and the stream stops crossing that link.
- `sender` doesn't notice. It keeps sending to the group, and `r1` drops the packets.

**In AWS:**

- A VPC doesn't route multicast on its own. A transit gateway can, inside a multicast domain, and only a transit gateway created with multicast support.
- Members join with IGMPv2, or you register sources and members statically. EC2 instances default to IGMPv3, so receivers have to be switched to IGMPv2.
- The transit gateway acts as the querier. It sends an IGMPv2 query every two minutes, and removes a member that misses three queries in a row.
- Multicast doesn't cross Direct Connect, Site-to-Site VPN, peering, or transit gateway Connect attachments. The transit gateway also drops fragmented multicast packets.

<details>
<summary>Go deeper</summary>

- **Shared tree and source tree:** the (\*,G) tree runs through the RP. Once traffic flows, a router can join a tree straight to the source, the (S,G) tree, which can take a shorter path. In this lab the RP sits on the only path, so both trees use the same links.
- **SSM (source-specific multicast):** with IGMPv3, a receiver can join a group from one named source. Routers then build the (S,G) tree directly, with no RP. The 232.0.0.0/8 range is reserved for SSM.

</details>

### Lab 7.3: MetalLB's L2 and BGP Modes
> 📋 [Learning objectives](learning-plan.md#lab-73-metallbs-l2-and-bgp-modes) · 📖 [Commands](README.md#lab-73-metallbs-l2-and-bgp-modes)

**The idea:** a Kubernetes LoadBalancer service needs an IP address that clients outside the cluster can reach. On a network with no cloud load balancer, MetalLB makes the address reachable in one of two ways. Either one node answers ARP for it, or every node announces it to the router over BGP.

![Lab 7.3: in L2 mode node1 answers ARP for the service IP and node2 takes over; in BGP mode all three nodes announce a /32 and the router spreads connections](diagrams/lab7.3-metallb.svg)

**Concepts**

- **LoadBalancer service:** a Kubernetes Service type that asks for an external IP address. In a cloud, the provider's load balancer supplies the address. On bare metal, nothing does until something like MetalLB is installed.
- **Speaker:** the MetalLB component that runs on every node and makes the service IP reachable. In this lab, Linux commands and FRR play the speaker, and there is no Kubernetes.
- **L2 mode:** MetalLB picks one node to own each service IP. That node answers ARP for the IP, so every packet for the service arrives at that node. kube-proxy, the Kubernetes component that handles service traffic on each node, then passes connections on to the service's pods.
- **BGP mode:** every node peers with the router over BGP, and announces the service IP as a /32 route. The router sees several equal paths, and spreads connections across the nodes with [ECMP routing](#lab-61-ecmp--load-balancing-over-dx).
- **Explained earlier:** [ARP](#lab-11-first-topology) and [BGP](#phase-4-bgp-fundamentals). The sections on [moving IPs](#lab-33-eni-simulation), [eBGP peering](#lab-41-basic-ebgp-peering), [anycast](#lab-45-anycast), and [ECMP](#lab-61-ecmp--load-balancing-over-dx) are still outlines.

**How it works in L2 mode,** with service IP 10.10.0.200:

1. `router` has a connected route for 10.10.0.0/24, so it sends an ARP request for 10.10.0.200. `node1` answers, and `router` caches `node1`'s MAC address.
2. Every connection to 10.10.0.200 goes to `node1`.
3. `node1` fails. `node2` takes the IP and sends a gratuitous ARP, an announcement that associates the IP with `node2`'s MAC address. `router` updates its cache, and new connections reach `node2`.

**How it works in BGP mode,** with service IP 192.0.2.10:

1. Each node has 192.0.2.10 on its loopback, and announces 192.0.2.10/32 to `router`.
2. `router` installs one route with three next hops.
3. For each new connection, `router` hashes the addresses and ports to pick a next hop. Connections spread across the nodes.
4. `node3` withdraws its announcement. `router` drops that next hop, and `node3` gets no more connections.

**L2 mode is failover, not load balancing.**

- All traffic for a service IP enters through one node, so that node's bandwidth limits the service.
- MetalLB's docs say failover takes a few seconds when clients handle gratuitous ARP correctly, and longer with clients that don't.
- kube-proxy still spreads connections across pods after they reach the node. So pods share the load even though nodes don't.

**Changing BGP next hops can break open connections.**

- The router's hash maps each connection to one of the current next hops.
- When a node joins or leaves, the set of next hops changes, and the router can map an open connection to a different node. That node has no state for the connection, so the connection breaks.
- MetalLB's docs suggest routers with resilient ECMP hashing, or a service behind an ingress controller, to limit this.

**In practice:**

- L2 mode needs clients or their router to reach the announcing node through the same Layer 2 segment. BGP mode needs a router that speaks BGP and does ECMP.
- With `externalTrafficPolicy: Cluster`, the default, every node attracts traffic. With `Local`, only nodes running the service's pods do. The `Local` policy avoids an extra hop, but can spread traffic unevenly across pods.
- In a VPC, the VPC network answers ARP itself, as [Lab 1.1](#lab-11-first-topology) explains. Use an AWS load balancer there instead of MetalLB.

<details>
<summary>Go deeper</summary>

- **What MetalLB adds over this simulation:** it chooses an owner for each service IP, notices when that node fails, and moves the IP. kube-proxy's rules accept traffic for the service IP on the node, so MetalLB doesn't add the IP to a network interface. In the lab, the IP sits on an interface, and you move it by hand.

</details>
