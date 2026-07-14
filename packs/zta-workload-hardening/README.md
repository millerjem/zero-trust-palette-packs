# ZTA Workload Hardening

This pack supports the Applications and Workloads pillar by enforcing workload hygiene before applications enter the cluster.

## What It Deploys

- Kyverno rules requiring CPU and memory requests and limits.
- A rule that blocks container images tagged `latest`.
- An optional rule requiring `imagePullPolicy: Always`.

## ZTA Hardening Rationale

Zero trust treats applications as internet-reachable and continuously scrutinized. Kubernetes workloads should therefore be predictable, explicitly versioned, and constrained so that compromised or malfunctioning workloads have a smaller blast radius.

This pack hardens applications and workloads by:

- Requiring resource boundaries for schedulability and denial-of-service resistance.
- Discouraging mutable image references such as `latest`.
- Supporting stricter image freshness behavior where appropriate.

## Presets

- `audit`: reports missing resource boundaries and mutable image tags.
- `enforce`: blocks violations and requires `imagePullPolicy: Always`.

## Requirements

This pack requires Kyverno to be installed in the cluster profile before this pack.
