# ZTA Data Protection Guardrails

This pack supports the Data pillar by requiring Kubernetes data-bearing resources to carry classification and ownership metadata.

## What It Deploys

- Kyverno rules requiring data classification labels on Secrets and PersistentVolumeClaims.
- Kyverno rules requiring data owner labels on Secrets and PersistentVolumeClaims.
- An optional rule requiring Kubernetes Secrets to be immutable.

## ZTA Hardening Rationale

Zero trust data protections depend on knowing what data is sensitive, who owns it, and which automated rules should apply. Kubernetes cannot infer mission sensitivity from a Secret or volume claim. This pack forces those attributes into resource metadata so governance, audit, policy automation, and incident response can reason about data consistently.

This pack hardens the data pillar by:

- Requiring classification labels before data-bearing resources are admitted.
- Requiring ownership labels for accountability and response.
- Optionally reducing accidental Secret mutation by requiring `immutable: true`.

## Presets

- `audit`: reports missing classification and owner labels.
- `strict`: enforces labels and immutable Secrets.

## Requirements

This pack requires Kyverno to be installed in the cluster profile before this pack.
