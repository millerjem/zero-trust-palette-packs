# ZTA Network Microsegmentation

This pack supports the Networks pillar by creating namespace-scoped Kubernetes `NetworkPolicy` resources for default-deny segmentation.

## What It Deploys

- An optional namespace for protected workloads.
- Default-deny ingress and egress policies.
- Optional DNS egress to `kube-system`.
- Optional same-namespace traffic allowance.
- Optional ingress namespace and egress CIDR allow lists.

## ZTA Hardening Rationale

Zero trust guidance discourages implicit trust based on network location. This pack makes that concrete by denying traffic by default and requiring explicit allow rules for DNS, same-namespace communication, trusted namespaces, or approved external CIDRs.

This hardens the network pillar by:

- Reducing lateral movement inside a cluster.
- Making workload communication paths explicit.
- Supporting namespace-level isolation for teams, missions, and data domains.
- Preserving only the minimum egress required for normal DNS resolution by default.

## Presets

- `default-deny`: blocks ingress and egress except DNS.
- `team-namespace`: allows same-namespace traffic plus DNS.

## Requirements

Your CNI must enforce Kubernetes `NetworkPolicy` resources.
