# ZTA Identity Guardrails

This pack supports the Identity pillar of Zero Trust Architecture by enforcing explicit workload identity instead of implicit namespace trust.

## What It Deploys

- Kyverno `ClusterPolicy` rules that require pods to use a named service account.
- An optional rule requiring pods to opt out of automatic service account token mounting.
- An optional ownership label requirement for identity governance evidence.

## ZTA Hardening Rationale

Public-sector zero trust guidance emphasizes enterprise-managed identities, strong authentication, and authorization decisions that use reliable context. For Kubernetes workloads, the closest baseline is to stop using the implicit `default` service account and require workload teams to declare a service account identity intentionally.

This pack hardens the identity surface by:

- Preventing accidental use of the namespace `default` service account.
- Requiring explicit service account token decisions through `automountServiceAccountToken: false`.
- Allowing agencies to require an identity owner label for governance, audit, and escalation paths.

## Presets

- `audit`: reports violations without blocking workloads.
- `enforce`: blocks violating workloads and requires the owner label.

## Requirements

This pack requires Kyverno to be installed in the cluster profile before this pack.
