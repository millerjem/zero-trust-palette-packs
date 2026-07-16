# Kyverno

This pack installs Kyverno so the Zero Trust Architecture guardrail packs can enforce Kubernetes admission controls.

## What It Deploys

- The upstream Kyverno Helm chart.
- Kyverno CRDs.
- Admission, background, cleanup, and reports controllers.
- A `kyverno` namespace when `namespace.create` is enabled.

## Presets

- `standard`: installs one replica of each Kyverno controller.
- `high-availability`: increases controller replicas for production-style clusters.

## Requirements

Kyverno chart `3.8.2` requires Kubernetes `1.25` or newer.
