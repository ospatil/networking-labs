# Containerlab Learning Path: L2 to AWS Direct Connect

## Documents

| | |
|---|---|
| 📋 **learning-plan.md** | ← You are here — lab objectives and key concepts |
| 🗺 **[guide.md](guide.md)** | Concepts, explanations and a diagram for every lab |
| 📖 **[README.md](README.md)** | VM setup and step-by-step lab commands |

---

## Phase 1: Foundation Setup & L2 Basics

### Lab 1.1: Environment Setup
> 🗺 [Guide](guide.md#lab-11-first-topology) · 📖 [Commands](README.md#lab-11--first-topology)
- Install Containerlab and Docker prerequisites
- Pull base images (FRRouting, Linux)
- Create first simple topology (2 nodes connected)
- Learn Containerlab CLI basics (deploy, destroy, inspect, exec)

### Lab 1.2: Layer 2 Connectivity
> 🗺 [Guide](guide.md#lab-12-l2-connectivity) · 📖 [Commands](README.md#lab-12--l2-connectivity)
**Goal:** Understand basic Ethernet switching
- Create topology with 3+ hosts and a Linux bridge
- Verify L2 connectivity with ping
- Examine MAC address tables
- Observe ARP behavior
- Use tcpdump to see L2 frames

**Key concepts:** MAC addresses, broadcast domains, ARP

---

## Phase 2: VLANs & Trunking

### Lab 2.1: Basic VLAN Configuration
> 🗺 [Guide](guide.md#lab-21-basic-vlans-access-ports) · 📖 [Commands](README.md#lab-21--basic-vlans)
**Goal:** Segment L2 networks with VLANs
- Create topology with switch and multiple hosts
- Configure access ports (untagged VLANs)
- Assign hosts to different VLANs
- Verify isolation between VLANs
- Test connectivity within same VLAN

**Key concepts:** VLAN IDs, access ports, broadcast domain separation

### Lab 2.2: VLAN Trunking (802.1Q)
> 🗺 [Guide](guide.md#lab-22-vlan-trunking-8021q) · 📖 [Commands](README.md#lab-22--vlan-trunking)
**Goal:** Carry multiple VLANs over single link
- Create two switches connected by trunk link
- Configure 802.1Q tagging
- Distribute VLANs across both switches
- Verify VLAN traffic crosses trunk
- Capture and analyze tagged frames

**Key concepts:** Trunk ports, 802.1Q headers, VLAN tagging

---

## Phase 3: Layer 3 Routing

### Lab 3.1: Inter-VLAN Routing (Router on a Stick)
> 🗺 [Guide](guide.md#lab-31-inter-vlan-routing-router-on-a-stick) · 📖 [Commands](README.md#lab-31--inter-vlan-routing-router-on-a-stick)
**Goal:** Route between VLANs using subinterfaces
- Add router with subinterfaces for each VLAN
- Configure 802.1Q subinterfaces
- Assign IP addresses to each VLAN
- Enable routing between VLANs
- Test cross-VLAN communication

**Key concepts:** Subinterfaces, default gateways, routing between subnets

### Lab 3.2: Layer 3 Switch (SVI)
> 🗺 [Guide](guide.md#lab-32-layer-3-switch-svis) · 📖 [Commands](README.md#lab-32--layer-3-switch-svis)
**Goal:** Route using Switched Virtual Interfaces
- Configure SVIs on Linux bridge/switch
- Assign IP addresses to VLANs
- Enable IP forwarding
- Compare the design to router-on-a-stick (one device, no hairpin over a trunk)

**Key concepts:** SVIs, L3 switching, routing efficiency

### Lab 3.3: Virtual Network Interfaces (ENI Concepts)
> 🗺 [Guide](guide.md#lab-33-eni-simulation) · 📖 [Commands](README.md#lab-33--eni-simulation)
**Goal:** Understand dynamic interface management
- Create containers with multiple network interfaces
- Move an interface between running containers (simulating ENI detach and attach)
- Confirm the MAC address moves with it
- Configure primary and secondary IPs on interfaces
- Simulate interface failover scenarios

**Key concepts:** Network namespaces, interface lifecycle, hot-plugging, floating IPs

**AWS mapping:** This simulates Elastic Network Interfaces (ENIs) in EC2. A floating IP here maps to a secondary private IP, not an Elastic IP.

### Lab 3.4: Routing Across Two Routers
> 🗺 [Guide](guide.md#lab-34-routing-across-two-routers) · 📖 [Commands](README.md#lab-34-routing-across-two-routers)
**Goal:** Route a packet across two routers with static routes, and break it in instructive ways
- Add static routes, and see a ping fail until both directions have one
- Capture on each link: the Ethernet header changes, the IP header stays, and the TTL drops
- Override a route with a longer prefix
- Replace a specific route with a default route
- Build a routing loop and watch the TTL end it

**Key concepts:** Static routes, return paths, longest prefix match, default routes, TTL

---

## Phase 4: BGP Fundamentals

### Lab 4.1: Basic BGP Peering
> 🗺 [Guide](guide.md#lab-41-basic-ebgp-peering) · 📖 [Commands](README.md#lab-41--basic-bgp-peering)
**Goal:** Establish first BGP session
- Create two routers in different AS numbers
- Configure eBGP peering
- Exchange simple prefixes
- Verify BGP neighbor state
- Examine BGP table and RIB
- Compare a static route with the BGP route for the same prefix

**Key concepts:** AS numbers, BGP neighbors, prefix advertisement, next-hop, administrative distance

### Lab 4.2: BGP Attributes & Path Selection
> 🗺 [Guide](guide.md#lab-42-bgp-attributes--path-selection) · 📖 [Commands](README.md#lab-42--bgp-attributes--path-selection)
**Goal:** Understand BGP decision process
- Configure multiple paths to same destination
- Manipulate AS-PATH, LOCAL_PREF, MED
- Observe path selection changes
- Use BGP communities
- Implement basic route filtering

**Key concepts:** BGP attributes, best path selection, route policies

### Lab 4.3: iBGP and Route Reflectors
> 🗺 [Guide](guide.md#lab-43-ibgp-with-route-reflector) · 📖 [Commands](README.md#lab-43--ibgp-with-route-reflector)
**Goal:** Scale BGP within an AS
- Create topology with multiple routers in same AS
- Compare the session count of an iBGP full mesh with a route reflector
- Use a route reflector to reduce peerings
- Break and fix the iBGP next-hop problem
- Understand iBGP vs eBGP rules

**Key concepts:** iBGP, route reflectors, BGP scaling

### Lab 4.4: OSPF Under iBGP
> 🗺 [Guide](guide.md#lab-44-ospf-under-ibgp) · 📖 [Commands](README.md#lab-44--ospf-under-ibgp)
**Goal:** See why real networks run an IGP beneath iBGP
- Run OSPF to carry loopbacks and link addresses
- Peer iBGP between loopbacks in a full mesh
- Keep a session up through a link failure
- Remove the IGP and watch next hops become inaccessible

**Key concepts:** IGP, loopback peering, recursive next hops

### Lab 4.5: Anycast
> 🗺 [Guide](guide.md#lab-45-anycast) · 📖 [Commands](README.md#lab-45--anycast)
**Goal:** See how BGP sends users of one IP address to different servers
- Announce the same prefix from two servers in one AS
- Show that each user reaches a different server
- Fail a service while its route stays up, and see the traffic that gets lost
- Withdraw the route, and watch traffic move to the other server
- Drain a healthy site with AS path prepending, and see why one prepend is unpredictable

**Key concepts:** Anycast, route withdrawal, health checks, AS path loop prevention, inbound traffic control

**Next:** Continue to Phase 5, or see the [full-size anycast lab](#next-step-anycast-at-internet-scale) first.

---

## Phase 5: AWS Direct Connect Simulation

### Lab 5.1: Direct Connect Architecture Overview
> 🗺 [Guide](guide.md#lab-51-direct-connect-architecture-overview) · 📖 [Commands](README.md#lab-51--direct-connect-architecture-overview)
**Goal:** Understand DX components
- Map DX concepts to network primitives
- Design lab topology mimicking AWS DX
- Identify: customer router, DX location, AWS edge, VGW/TGW

**Components to simulate:**
- Customer on-premises router
- "Direct Connect location" (cross-connect simulation)
- AWS edge router
- Virtual Private Gateway (VGW), or Direct Connect gateway and Transit Gateway (TGW)
- VPC routing

### Lab 5.2: Private Virtual Interface (VIF)
> 🗺 [Guide](guide.md#lab-52-private-vif) · 📖 [Commands](README.md#lab-52--private-vif)
**Goal:** Simulate private VIF to VPC
- Create 802.1Q trunk between customer and AWS edge
- Configure VLAN for private VIF (e.g., VLAN 100)
- Establish eBGP session over the VLAN
- Customer advertises on-prem prefixes
- AWS advertises VPC CIDR
- Verify route propagation both directions
- Test connectivity to simulated EC2 instances

**Key concepts:** Private VIF, VPC integration, private IP routing

### Lab 5.3: Public Virtual Interface
> 🗺 [Guide](guide.md#lab-53-public-vif) · 📖 [Commands](README.md#lab-53--public-vif)
**Goal:** Simulate public VIF for AWS services
- Add second VLAN on same trunk (e.g., VLAN 200)
- Configure public VIF with public peering IPs, and AS 7224 on the AWS side
- Establish eBGP session
- AWS advertises public service prefixes
- Customer advertises public IP space
- Implement prefix filtering and security
- Use AWS's public VIF communities (7224:8100/8200, 7224:9100/9200/9300) and NO_EXPORT

**Key concepts:** Public VIF, public AWS endpoints, BGP filtering

### Lab 5.4: Transit Virtual Interface with TGW
> 🗺 [Guide](guide.md#lab-54-transit-vif-tgw) · 📖 [Commands](README.md#lab-54--transit-vif-tgw)
**Goal:** Multi-VPC routing via Transit Gateway
- Simulate multiple VPCs
- Create transit VIF to TGW (on real DX, through a Direct Connect gateway)
- Configure BGP to advertise multiple VPC CIDRs
- Simulate TGW route tables with prefix lists
- Test routing between on-prem and multiple VPCs

**Key concepts:** Transit Gateway, centralized routing, multi-VPC connectivity

### Lab 5.5: Advanced DX Scenarios
> 🗺 [Guide](guide.md#lab-55-advanced-dx-redundant-connections) · 📖 [Commands](README.md#lab-55--redundant-dx-connections)
**Goal:** Production-like configurations
- Use AWS's local preference communities (7224:7100/7200/7300) for route control
- Configure AS-PATH prepending for traffic engineering
- Set up redundant DX connections (active/active or active/passive)
- Implement BFD for fast failure detection
- Add route filtering and prefix limits
- Simulate failover scenarios

**Key concepts:** High availability, traffic engineering, operational best practices

### Lab 5.6: ENI Simulation in VPC Context
> 🗺 [Guide](guide.md#lab-56-eni-simulation-in-vpc) · 📖 [Commands](README.md#lab-56--eni-simulation-in-vpc)
**Goal:** Simulate AWS ENI behavior in VPC
- Create VPC topology with multiple subnets
- Configure instances with multiple ENIs
- Practice moving an ENI between running instances
- Implement multi-homed instances (ENIs in different subnets)
- Simulate floating IP reassociation
- Create failover scenario using ENI movement
- Simulate security groups with iptables
- Simulate source/destination checking

**Key concepts:** ENI lifecycle, multi-homing, elastic IPs, subnet isolation, HA patterns

**Real-world scenarios:**
- Database failover with floating IP
- Multi-subnet application instances
- Source/destination check on forwarding instances

### Lab 5.7: Direct Connect Gateway
> 🗺 [Guide](guide.md#lab-57-direct-connect-gateway) · 📖 [Commands](README.md#lab-57--direct-connect-gateway)
**Goal:** Reach VPCs in several Regions over one private VIF
- Model the gateway as route reflectors outside the data path
- Filter a VGW association with allowed prefixes
- Confirm associated VPCs can't reach each other
- Trigger AWS's documented supernet exception

**Key concepts:** Control plane and data plane separation, allowed prefixes, multi-Region connectivity

### Lab 5.8: Site-to-Site VPN as a Backup
> 🗺 [Guide](guide.md#lab-58-site-to-site-vpn-as-a-backup) · 📖 [Commands](README.md#lab-58--site-to-site-vpn-as-a-backup)
**Goal:** Fail over from Direct Connect to a VPN
- Run BGP over a tunnel across a simulated internet (GRE stands in for IPsec)
- See that AS-PATH can't move traffic onto the VPN, but a longer prefix can
- Detect a Direct Connect failure with BFD, and fail back

**Key concepts:** VPC route priority, longest prefix match, tunnel overhead

### Lab 5.9: BGP MD5 and Jumbo Frames
> 🗺 [Guide](guide.md#lab-59-bgp-md5-and-jumbo-frames) · 📖 [Commands](README.md#lab-59--bgp-md5-and-jumbo-frames)
**Goal:** Practice two VIF settings that fail in confusing ways
- Diagnose a BGP MD5 key mismatch
- Raise the MTU hop by hop to enable jumbo frames
- Create and recognise a path MTU black hole

**Key concepts:** BGP authentication, private VIF MTU (1500 or 9001), transit VIF MTU (1500 or 8500), path MTU discovery

### Lab 5.10: Dual-Stack VIF
> 🗺 [Guide](guide.md#lab-510-dual-stack-vif) · 📖 [Commands](README.md#lab-510--dual-stack-vif)
**Goal:** Run IPv4 and IPv6 over one VIF
- Configure one BGP session per address family
- Route IPv6 end to end
- Show that one family can fail while the other stays up

**Key concepts:** IPv6 peering (/125 allocated by AWS), address families

---

## Phase 6: Advanced Topics (Optional)

### Lab 6.1: ECMP and Load Balancing
> 🗺 [Guide](guide.md#lab-61-ecmp--load-balancing-over-dx) · 📖 [Commands](README.md#lab-61--ecmp--load-balancing-over-dx)
- Multiple equal-cost paths over DX
- BGP multipath configuration
- Traffic distribution testing

### Lab 6.2: QoS and Traffic Shaping
> 🗺 [Guide](guide.md#lab-62-qos--traffic-shaping) · 📖 [Commands](README.md#lab-62--qos--traffic-shaping)
- DSCP marking at the customer router (AWS Direct Connect has no managed QoS)
- Rate limiting and shaping
- Priority queuing

### Lab 6.3: Monitoring and Troubleshooting
> 🗺 [Guide](guide.md#lab-63-monitoring--troubleshooting) · 📖 [Commands](README.md#lab-63--monitoring--troubleshooting)
- BGP session monitoring
- Common failure scenarios and resolution

### Lab 6.4: Advanced ENI Patterns
> 🗺 [Guide](guide.md#lab-64-advanced-eni-patterns) · 📖 [Commands](README.md#lab-64--advanced-eni-patterns)
**Goal:** Complex multi-interface scenarios
- Implement active/passive appliance failover with a floating IP
- Create multi-tier applications with ENI isolation
- Put several private IPs on one ENI (Lambda's Hyperplane ENIs work differently)
- Practice ENI trunking (a VLAN per pod on a single ENI, as in EKS security groups for pods)

**Key concepts:** Advanced HA, per-interface security, trunking

### Lab 6.5: Resiliency: LAGs and Multiple Locations
> 🗺 [Guide](guide.md#lab-65-resiliency-lags-and-multiple-locations) · 📖 [Commands](README.md#lab-65--resiliency-lags-and-multiple-locations)
**Goal:** Tell what a LAG protects you from, and what it doesn't
- Build a LACP LAG to one location and a second connection to another
- Survive a failed LAG port
- Use minimum links to take a degraded LAG out of service
- Lose the whole device, and fail over to the second location

**Key concepts:** LACP, minimum links, failure domains, AWS's recommendation to use multiple locations

---

## Phase 7: More Routing Patterns

### Lab 7.1: An Instance in Two Subnets that Routes and NATs
> 🗺 [Guide](guide.md#lab-71-an-instance-in-two-subnets-that-routes-and-nats) · 📖 [Commands](README.md#lab-71-an-instance-in-two-subnets-that-routes-and-nats)
**Goal:** Route a private subnet's internet traffic through an instance with a network interface in each subnet
- Point a subnet's route table at an instance's network interface
- Turn off the source/destination check on the interface that receives forwarded traffic
- Translate private addresses with NAT, and see why replies need it
- Fix replies that leave through the wrong interface with a policy route

**Key concepts:** Route table targets, source/destination check, IP forwarding, NAT, policy-based routing

**AWS mapping:** NAT instances and network appliances. A NAT gateway does the same job as a managed service.

### Lab 7.2: IP Multicast
> 🗺 [Guide](guide.md#lab-72-ip-multicast) · 📖 [Commands](README.md#lab-72-ip-multicast)
**Goal:** Deliver one stream to many receivers while the sender sends each packet once
- Join a group with IGMP
- Build a delivery tree with PIM sparse mode and a rendezvous point
- Stop a switch flooding multicast with IGMP snooping
- Prune the tree when the last receiver leaves

**Key concepts:** Multicast groups, IGMP, PIM-SM, rendezvous point, (S,G) state, IGMP snooping

**AWS mapping:** A VPC doesn't route multicast on its own. A transit gateway multicast domain does, with limits.

### Lab 7.3: MetalLB's L2 and BGP Modes
> 🗺 [Guide](guide.md#lab-73-metallbs-l2-and-bgp-modes) · 📖 [Commands](README.md#lab-73-metallbs-l2-and-bgp-modes)
**Goal:** See how MetalLB makes a Kubernetes LoadBalancer IP reachable on a network with no cloud load balancer
- L2 mode: one node answers ARP for the IP, and another takes over with a gratuitous ARP
- BGP mode: every node announces the IP as a /32, and the router spreads connections with ECMP
- Withdraw one node's announcement and watch the router stop sending it connections

**Key concepts:** ARP ownership, gratuitous ARP, /32 announcements, ECMP, failover compared with load balancing

**Note:** The lab simulates MetalLB's speaker with Linux and FRR. It doesn't run Kubernetes.

---

## Phase 8: Kubernetes Networking Across Sites (Planned)

**Status:** planned. The [guide](guide.md#phase-8-kubernetes-networking-across-sites) contains explanations and proposed topology diagrams. Deployment files, commands and automated tests are not implemented. Unlike Lab 7.3, these labs run real Kubernetes: K3s clusters with Cilium as the CNI.

**Do this after:** Phase 4. BGP isn't required, but this phase assumes you can read routes and follow a packet with `tcpdump`.

**Environment:** Labs 8.1-8.3 run in the existing lab VM, with K3s nodes as containers (Containerlab `k8s-kind` nodes or k3d), so all clusters share one kernel. Labs 8.4 and 8.5 use separate VMs, one per site. Lab 8.4 isolates the sites for the NAT exercise; Lab 8.5 uses separate kernels and routing tables to compare native routing with tunnel mode.

**Background:** the TIL page [Kubernetes Multi-Cluster Networking](https://til.omkarpatil.dev/k8s-multi-cluster-networking/) explains the design. These labs are the runnable version.

### Lab 8.1: One K3s Cluster on Cilium

> [Guide and proposed topology](guide.md#lab-81-one-k3s-cluster-on-cilium) · Commands pending

**Goal:** Replace K3s's bundled networking with Cilium and see what eBPF takes over
- Start K3s without Flannel, its network policy controller, kube-proxy and ServiceLB
- Install Cilium with kube-proxy replacement, and confirm Services still work with no iptables Service rules
- Turn on WireGuard and capture pod traffic between nodes on UDP 51871
- Compare the MTU inside and outside the tunnel

**Key concepts:** CNI, eBPF Service translation, kube-proxy replacement, WireGuard between nodes, MTU

**AWS mapping:** EKS Auto Mode doesn't allow an alternate CNI. Cilium runs only on standard EKS with EC2 nodes, in ENI, overlay or chaining mode.

### Lab 8.2: Two Clusters Joined with Cluster Mesh

> [Guide and proposed topology](guide.md#lab-82-two-clusters-joined-with-cluster-mesh) · Commands pending

**Goal:** Make a Service in one cluster use backends in another
- Give each cluster a unique name, ID and pod CIDR, then connect them
- Mark a Service global and watch connections spread across both clusters
- Set `affinity: local`, then make the local pods unhealthy and watch failover
- Write a policy that admits one remote cluster's pods by the `io.cilium.k8s.policy.cluster` label

**Key concepts:** clustermesh-apiserver, KVStoreMesh, global Services, affinity, cluster-aware policy, one trust domain

**AWS mapping:** Pod-to-pod traffic between EKS clusters. VPC Lattice is the managed option and doesn't need routable pod ranges.

### Lab 8.3: Distant Sites

> [Guide and proposed topology](guide.md#lab-83-distant-sites) · Commands pending

**Goal:** See how Cluster Mesh behaves over a slow and unreliable link between sites
- Add 50-150 ms of delay and packet loss between the clusters with Linux traffic control
- Cut the link and watch local traffic continue while remote state goes stale
- Compare failover with the default `clustermesh.cacheTTL` of `0s` and with a TTL set
- Restore the link and watch the clusters resync

**Key concepts:** Latency between sites, partitions, stale backends, cache TTL, local affinity

**AWS mapping:** Inter-Region traffic between clusters, and why multi-Region recovery needs more than routing.

### Lab 8.4: Sites Behind NAT

> [Guide and proposed topology](guide.md#lab-84-sites-behind-nat) · Commands pending

**Goal:** Join sites whose nodes have no public addresses
- Put each site's VM behind NAT, and see Cluster Mesh fail without node-to-node reachability
- Join the nodes with NetBird and use reachable peer addresses as node InternalIPs
- Optionally repeat the node-connectivity exercise with Headscale and Tailscale clients
- Compare NetBird encryption alone with Cilium's WireGuard added
- Measure throughput and MTU for both choices

**Key concepts:** NAT traversal, underlay and overlay, WireGuard inside WireGuard, MTU

**AWS mapping:** Site-to-site VPN and transit gateway connectivity between on-premises sites and VPCs.

### Lab 8.5: Native Routing and Tunnel Mode over WireGuard

> [Guide and proposed topology](guide.md#lab-85-native-routing-and-tunnel-mode-over-wireguard) · Commands pending


**Status:** planned; no deployment files, commands or automated tests yet.

**Goal:** Explain why working WireGuard node connectivity does not automatically provide pod connectivity, then carry the same application request with and without an extra Cilium tunnel.

**Do this after:** Labs 8.1-8.4. Use three Ubuntu VMs, each running a single-node K3s cluster with Cilium. Run the local version first. An optional later deployment places the VMs in AWS, Google Cloud and Azure; these are self-managed clusters, not EKS, GKE or AKS.

**Proposed topology and addresses:** each VM peers directly with the other two through a host-managed WireGuard interface. Use a separate network for VM endpoints and no direct cross-site routes to pod ranges outside WireGuard. Make the WireGuard endpoint addresses reachable before starting Kubernetes.

| Site | Node InternalIP on WireGuard | Cluster pod pool | Service range |
|---|---|---|---|
| AWS / Pune | `172.20.0.1` | `10.10.0.0/16` | `10.43.0.0/16` |
| Google Cloud / Frankfurt | `172.20.0.2` | `10.20.0.0/16` | `10.44.0.0/16` |
| Azure / Virginia | `172.20.0.3` | `10.30.0.0/16` | `10.45.0.0/16` |

The cloud/site names are labels in the local version. Route the actual per-node pod allocations discovered after Cilium starts; do not assume every pod pool's entire range belongs to a node in a larger cluster.

**Keep constant:** cluster names/IDs and application manifests across the two runs. Use fresh clusters for each routing mode rather than assuming a live mode switch works. Disable Cilium-managed encryption in both runs so the VM WireGuard mesh is the only encryption layer. Configure the CNI to use the WireGuard node addresses and validate the actual packet path.

1. **Prove node connectivity first.** Configure node-only peer AllowedIPs and routes. Check all six directed node pairs and record WireGuard handshakes. Deploy checkout in Pune, orders in Frankfurt and inventory in Virginia.
2. **Run tunnel mode.** Configure all clusters for Cilium VXLAN and join Cluster Mesh. Verify both remote pod calls and calls through global Services. Capture on the WireGuard interface to inspect VXLAN after host-level decryption, and on the VM endpoint interface to confirm the cross-site traffic uses WireGuard.
3. **Run native mode.** Recreate all clusters with Cilium native routing and a native routing CIDR covering the three pod pools. Add Linux routes and peer AllowedIPs for each remote node's actual pod allocation in both directions. Check forwarding and preserve pod source addresses between the clusters. Repeat the same pod and global-Service calls.
4. **Compare captures.** Native mode should show the pod IP packet on the WireGuard interface; tunnel mode should show the node-addressed VXLAN packet containing that pod packet. The VM endpoint interface should carry encrypted WireGuard traffic in both cases. Measure usable MTU in each mode and record the results rather than assuming a fixed value.
5. **Break only the native pod path.** Remove a remote pod route while keeping the remote node route and Cluster Mesh control-plane access. Record the failed pod call alongside successful node connectivity. Restore the route, then separately remove the remote pod prefix from AllowedIPs and observe the failure and recovery.
6. **Separate discovery from transport.** Once native pod routing works, compare a direct pod-IP request with a global-Service request. Record the endpoints and identities supplied by Cluster Mesh; the WireGuard routes themselves do not discover Services.

**Completion evidence:** successful pod and global-Service requests across the sites in both modes; interface captures showing the two packet shapes; measured MTU; and a missing-route failure that leaves node connectivity intact. Ensure no cross-site packet bypasses WireGuard. Keep test failures distinguishable from policy drops and missing Service endpoints.

**Optional Geneve comparison:** after the two baseline runs, create a fresh Cluster Mesh using Geneve on every cluster. Repeat the same pod and global-Service requests over host WireGuard. Capture the Geneve packet on the WireGuard interface and compare its headers and usable MTU with VXLAN and native routing. Block Geneve UDP 6081 inside the decrypted node path while allowing the outer WireGuard traffic and control-plane connections. Demonstrate a failed pod request alongside working WireGuard node connectivity, then restore the rule. Keep the third run optional. [Cilium encapsulation](https://docs.cilium.io/en/stable/network/concepts/routing/).

**Later inspection exercise:** design a separate client-to-server path through a Geneve-connected Linux inspection node, with an explicit allow/drop rule and a symmetric return path. This would illustrate appliance insertion. It would not reproduce AWS Gateway Load Balancer's metadata, load balancing or flow handling. No topology, commands or tests for that exercise are planned in this phase. [AWS target-group encapsulation](https://docs.aws.amazon.com/elasticloadbalancing/latest/gateway/target-groups.html).

**Implementation work remaining:** VM provisioning and cleanup, pinned compatible versions, K3s/Cilium configuration, WireGuard key handling, endpoint reachability, application manifests, command sections and automated success/failure checks. The guide and proposed topology SVG are present. Keep keys out of Git. No cloud provisioning is part of adding this plan.

**Key concepts:** native routing, pod routes, node InternalIPs, AllowedIPs, encapsulation, encryption, MTU, Cluster Mesh discovery

**Cloud mapping:** identical self-managed Kubernetes networking on VMs across three providers, with the same local exercise before adding cloud routing and firewall configuration.

**Background:** [TIL: self-managed VMs over WireGuard](https://til.omkarpatil.dev/k8s-multi-cluster-networking/#self-managed-vms-over-wireguard-do-you-need-another-tunnel), [Cilium routing](https://docs.cilium.io/en/stable/network/concepts/routing/), [Cluster Mesh requirements](https://docs.cilium.io/en/stable/network/clustermesh/setup/), [WireGuard routing](https://www.wireguard.com/#cryptokey-routing).

---

## Phase 9: Build a Container Network from First Principles (Planned)

**Goal:** implement the parts that connect containers across hosts: subnet allocation, encrypted transport, routes, membership, service discovery and ingress. The finished learning project is a small network controller plus DNS/proxy integration, not a container scheduler.

**Status:** learning path and guide explanations only. No deployment files, controller code, commands or automated tests exist yet.

**Prerequisites and order:** work through Phase 1, Phase 3's basic routing/return paths, and [Lab 7.1's routing and NAT concepts](guide.md#lab-71-an-instance-in-two-subnets-that-routes-and-nats). Phase 9 is a separate foundations track; it can precede Phase 8 and does not require Kubernetes or BGP. Return to Lab 8.5 afterward to compare this container network with Kubernetes/Cilium.

**Environment:** start with two isolated Linux hosts in the Ubuntu lab environment, then add a third. Use local network namespaces or containers for the early manual packet exercises; use three VMs when running independent Docker daemons and the controller. All stages reuse [one proposed topology](guide.md#phase-9-build-a-container-network-from-first-principles). Finalize resource limits before provisioning.

**Scope:** build the management logic yourself, while using Linux, WireGuard, Docker, CoreDNS and Caddy for their existing functions. Begin with one trusted inventory and registry; distributed membership, automated NAT traversal and real cloud deployment are extensions. Do not begin with a gossip protocol, custom cryptography or multi-region databases.

### Before Lab 9.1: WireGuard, then NetBird

Start with host networking before the container project. Keep the same local VMs and repeat the same connectivity checks:

1. **Plain WireGuard:** connect two hosts, then add a third peer. Configure keys, endpoint addresses, routes and AllowedIPs manually. Route one additional subnet through a peer and inspect keepalives behind NAT.
2. **NetBird, main managed-mesh exercise:** use a separate run to enroll the same hosts through NetBird. Test membership, endpoint changes, access policies, subnet routing and direct versus relayed connectivity. Interrupt control services and compare existing traffic with new enrollment. Explain which manual WireGuard jobs the management, signaling and relay components perform.
3. **Headscale, optional comparison:** repeat selected checks with Headscale and Tailscale clients. Compare the component roles and operational behavior; completing this comparison is not a prerequisite for the project.
4. **Build the project:** return to plain WireGuard for Labs 9.1-9.8. Use what the NetBird exercise taught you when designing your own controller and membership records.

Run each network setup separately to avoid competing routes. Save the manual configuration and observations before replacing it. All three preparatory exercises remain planned; commands and tests are pending. [Guide](guide.md#before-lab-91-wireguard-then-netbird), [NetBird architecture](https://docs.netbird.io/about-netbird/how-netbird-works), [Headscale](https://github.com/juanfont/headscale).

### Lab 9.1: Route Between Two Container Networks

> [Guide](guide.md#lab-91-route-between-two-container-networks) · Commands pending

**Goal:** Carry a request between containers on different hosts using plain Linux routes.

**Build:** Build one Docker bridge per host with unique subnets. Inspect container interfaces, veth pairs, bridge gateways, Linux routes, forwarding and firewall rules. Keep the caller's container source address across the host boundary.

**Break:** Remove the return route; distinguish an outgoing request from a completed exchange.

**Done when:** A successful direct container-IP request plus captures on the container, bridge and host interfaces.

### Lab 9.2: Encrypt the Same Path with WireGuard

> [Guide](guide.md#lab-92-encrypt-the-same-path-with-wireguard) · Commands pending

**Goal:** Carry the same container-IP request through one WireGuard peer connection.

**Build:** Generate keys locally on both nodes, exchange public keys over the administrative channel, and configure endpoint addresses, AllowedIPs, routes and forwarding. Keep the existing application addresses.

**Break:** Break the endpoint, public key and remote prefix independently; inspect handshakes before blaming application code.

**Done when:** A working request, a decrypted inner packet on the WireGuard interface and encrypted UDP on the host endpoint interface.

### Lab 9.3: Grow to Three Peers and Allocate Subnets

> [Guide](guide.md#lab-93-grow-to-three-peers-and-allocate-subnets) · Commands pending

**Goal:** Add a third node without overlapping container addresses.

**Build:** Give every node a stable identity and a unique subnet. Build all three pairwise WireGuard connections. Store allocations in an inventory and reject duplicate node IDs, keys and conflicting subnets.

**Break:** Try enrolling a node whose subnet overlaps an existing allocation; reject it before changing live routing.

**Done when:** All six directed node-pair container calls work; adding node C leaves A-to-B traffic working.

### Lab 9.4: Write a Small Network Controller

> [Guide](guide.md#lab-94-write-a-small-network-controller) · Commands pending

**Goal:** Turn the known-working manual configuration into repeatable desired-state reconciliation.

**Build:** Write a small Go controller that reads the inventory, observes peer/routes state, prints a change plan and applies only owned changes. Reuse WireGuard and Linux networking tools or libraries; do not implement encryption.

**Break:** Delete an owned route and restart the controller; verify repair and preservation of unrelated host routes.

**Done when:** A second apply makes no changes; drift is repaired; an invalid inventory leaves the working configuration intact.

### Lab 9.5: Discover Peers Through Trusted Membership

> [Guide](guide.md#lab-95-discover-peers-through-trusted-membership) · Commands pending

**Goal:** Add a node without manually editing every existing peer configuration.

**Build:** Start with one administrative registry and approved enrollment over SSH or another authenticated channel. Publish node ID, public key, endpoint, subnet and record version. Have controllers fetch updates and reconcile them.

**Break:** Change an approved node endpoint, reject an unknown key, and stop the registry while existing application calls continue.

**Done when:** Approved node changes reach all controllers; unapproved records are rejected; last-known-good configuration survives a registry outage.

### Lab 9.6: Discover Services with DNS

> [Guide](guide.md#lab-96-discover-services-with-dns) · Commands pending

**Goal:** Call orders by a stable name while its container address changes.

**Build:** Build a service catalog from explicit registrations first, then Docker events plus a full rescan on startup/reconnect. Generate CoreDNS records for a local lab zone, configure container resolvers, and set a deliberate DNS TTL.

**Break:** Recreate orders with another address and observe the interval between registration, record update and client cache expiry.

**Done when:** A cold client resolves the new address and calls it; stale DNS, routing failure and an unhealthy backend are diagnosed separately.

### Lab 9.7: Publish an Ingress Route

> [Guide](guide.md#lab-97-publish-an-ingress-route) · Commands pending

**Goal:** Reach a private service through an HTTP reverse proxy, then add local HTTPS.

**Build:** Run Caddy on an ingress node and generate a hostname-to-backend configuration from the service catalog. Begin with HTTP on the isolated lab network, then configure a local certificate authority and explicit client trust.

**Break:** Move orders to another host and stop one backend; observe proxy update and configured health behavior.

**Done when:** A client outside the container network reaches the service through ingress; the cross-host backend hop stays inside WireGuard.

### Lab 9.8: Test NAT, Partitions and Key Changes

> [Guide](guide.md#lab-98-test-nat-partitions-and-key-changes) · Commands pending

**Goal:** Explain which component fails when endpoints, routes, membership or service state become unavailable.

**Build:** Put one site behind a separate NAT router, initiate toward a reachable peer, and inspect keepalives and endpoint changes. Add link delay, partitions, a coordinated key change and explicit peer revocation. Record unsupported NAT cases.

**Break:** Block UDP, remove a pod-independent container route, stop DNS, stale the registry, and revoke one peer, one change at a time.

**Done when:** A failure report identifies handshake, forwarding, discovery, DNS and ingress symptoms separately and demonstrates recovery.

**Final demonstration:** from an outside client, resolve the ingress name, call checkout, have checkout resolve and call a remote orders instance, then move orders and recover from an intentional failure. Explain the DNS answers, selected peer, route, packet addresses and proxy backend at every hop. Save captures and state snapshots; do not infer learner understanding from deployment success alone.

**Later extension:** place the same self-managed hosts in AWS, Google Cloud and Azure. First prove the local network and failure behavior; provider firewalls, NAT and latency then become additional variables. Uncloud can serve as a comparison after the implementation, not as the lab's required platform.

---

## Next Step: Anycast at Internet Scale

- **Article:** [Learn BGP and Anycast with a Lab You Can Break](https://www.antonu.org/posts/lab-network-bgp/) by Anton Ustyuzhanin
- **Lab repo:** [antonu17/lab-network-bgp](https://github.com/antonu17/lab-network-bgp)
- **Do this after:** [Lab 4.5](#lab-45-anycast). It doesn't depend on Phases 5 and 6, so you can do it before them or at the end of the path.

Lab 4.5 is a small version of the idea in this article. The article's lab shows the same behaviour across a much larger network:

| | Lab 4.5 | Article's lab |
|---|---|---|
| **Nodes** | 6 | 20 |
| **Network** | 2 servers, 2 providers | 2 data centers with 3 servers each, 3 transit providers |
| **Routing software** | FRR | FRR and BIRD |
| **BGP** | eBGP | eBGP, iBGP inside a provider, private ASNs inside the data centers |
| **Traffic sharing** | One server per user | ECMP across servers |
| **Exercises** | Guided | Open-ended tasks, plus faults to find on a `tshoot` branch |

**Goal:** Predict and control where internet traffic lands, using only your own announcements
- Read the article
- Build the images and deploy the lab, following the repo's instructions
- Trace why a provider's router picks each path to an anycast prefix
- Work through the configuration tasks in the repo's `Tasks.md`
- Find the faults on the `tshoot` branch using `vtysh`, `birdc`, `ip`, `ping` and `traceroute`

**Key concepts:** Transit providers, DC-local and global anycast, ECMP, BIRD, troubleshooting without a known-good config

**Before you start:**
- **Keep it separate:** clone it outside this repo. It has no license file, so this plan links to it instead of copying its configs.
- **Not tested here:** `tests/verify-labs.sh` doesn't cover it, and it hasn't been tried in this repo's VM. Check that its images build on Apple Silicon, and that 8 GB of memory is enough for 20 nodes.
- **Avoid spoilers:** don't diff `main` against `tshoot`, because that reveals the faults.
- **Borrowed addresses:** it uses the real public ranges `1.1.1.0/24` and `2.2.2.0/24` inside the lab. Never announce them on a real network.

---

## Learning Resources

**Documentation:**
- Containerlab official docs: https://containerlab.dev
- FRRouting documentation: https://docs.frrouting.org
- AWS Direct Connect docs: https://docs.aws.amazon.com/directconnect/

**Tools you'll use:**
- `tcpdump` / `wireshark` - packet analysis
- `ip` command - interface and route management
- `ip netns` - network namespace management (for ENI simulation)
- `vtysh` - FRRouting CLI
- `bridge` command - Linux bridge management
- `nsenter` - enter container namespaces for interface manipulation

**Practice approach:**
- Complete each lab before moving to next
- Break things intentionally to understand failure modes
- Document your configs for reference
- Try variations on each lab
- Build muscle memory with CLI commands

**Time estimate:** 
- 2-3 hours per lab
- ~65-75 hours total for complete path (including ENI labs)
- Can be done over 6-9 weeks at comfortable pace

**ENI-specific learning benefits:**
- Understand how AWS networking differs from traditional VMs
- Practice failure recovery patterns
- Learn network namespace manipulation (useful for Kubernetes, containers)
- Build skills for network automation and orchestration