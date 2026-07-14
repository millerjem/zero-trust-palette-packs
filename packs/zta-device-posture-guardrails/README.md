# ZTA Device Posture Guardrails

This pack supports the Devices pillar by applying workload admission controls that reduce the risk of compromised or weakly governed compute nodes.

## What It Deploys

- A Kyverno `ClusterPolicy` using Kubernetes Pod Security standards.
- Presets for baseline audit, restricted audit, and restricted enforcement.

## ZTA Hardening Rationale

In Kubernetes, the practical device surface includes nodes, node-level privileges exposed to pods, host namespaces, host paths, and Linux security settings. This pack hardens that surface by applying Pod Security controls before workloads can run.

The restricted preset helps prevent:

- Privileged containers.
- Host namespace access.
- Unsafe host path mounts.
- Broad Linux capabilities.
- Missing seccomp and non-root controls.

## Presets

- `baseline-audit`: lower-friction starting point for discovery.
- `restricted-audit`: recommended initial public-sector mode.
- `restricted-enforce`: blocks workloads that violate restricted posture.

## Requirements

This pack requires Kyverno to be installed in the cluster profile before this pack.
