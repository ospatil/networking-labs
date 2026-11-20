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