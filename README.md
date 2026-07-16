# Public Sector Zero Trust Palette Packs

This repository contains a starter catalog of Spectro Cloud Palette packs aligned to Zero Trust Architecture (ZTA). The catalog is designed for U.S. public-sector environments, but the controls are intentionally generic enough for any Kubernetes platform team.

The catalog follows the five CISA and OMB zero trust pillars:

- Identity
- Devices
- Networks
- Applications and Workloads
- Data

It also calls out the cross-cutting themes that should wrap every deployment: visibility and analytics, automation and orchestration, and governance.

## Pack Catalog

| Pack | ZTA Pillar | Primary Control | Runtime Requirement |
| --- | --- | --- | --- |
| `zta-identity-guardrails` | Identity | Requires explicit service accounts and service account token opt-out. | Kyverno |
| `zta-device-posture-guardrails` | Devices | Applies Kubernetes Pod Security posture controls. | Kyverno |
| `zta-network-microsegmentation` | Networks | Creates default-deny and allow-list `NetworkPolicy` resources. | NetworkPolicy-capable CNI |
| `zta-workload-hardening` | Applications and Workloads | Requires resource boundaries and explicit image tags. | Kyverno |
| `zta-data-protection-guardrails` | Data | Requires data classification and owner labels on Secrets and PVCs. | Kyverno |
| `istio-namespace-injection` | Networks, Applications and Workloads | Toggles namespace enrollment into Istio sidecar injection. | Istio, when injection is enabled |

Each pack contains:

- `pack.json`
- `values.yaml`
- `presets.yaml`
- `logo.png`
- `README.md`
- A Helm chart under `charts/<pack-name>`

## Recommended Adoption Flow

1. Start with all Kyverno-backed packs in `Audit` mode.
2. Use the network pack in a non-production namespace to discover required traffic flows.
3. Add exceptions and namespace allow lists where mission systems need them.
4. Move guardrails from `Audit` to `Enforce` per namespace, team, or environment.
5. Keep data classification and owner labels mandatory before enforcing more disruptive controls such as immutable Secrets.

## Build

Build all packs:

```sh
sh scripts/build-spectro-pack.sh
```

Build one pack:

```sh
sh scripts/build-spectro-pack.sh zta-network-microsegmentation
```

Archives are written to:

```text
dist/spectro-packs/
```

## Publish OCI Artifacts to GHCR

The repository includes a GitHub Actions workflow at `.github/workflows/publish-helm-oci.yml`.

The workflow:

- Runs on manual dispatch and version tags matching `v*`.
- Lints every chart under `charts/`.
- Packages each chart into `dist/helm-charts/`.
- Builds each Palette pack archive into `dist/spectro-packs/`.
- Logs in to `ghcr.io` with `GITHUB_TOKEN`.
- Pushes the chart packages as OCI Helm charts to:

```text
oci://ghcr.io/millerjem/zero-trust-palette-packs/charts
```

- Pushes the Palette pack archives as OCI artifacts to:

```text
ghcr.io/millerjem/zero-trust-palette-packs/packs
```

- Pushes the Palette pack archives to the VerteX-compatible ECR OCI pack path:

```text
103448924380.dkr.ecr.us-gov-east-1.amazonaws.com/zero-trust-palette-packs/spectro-packs/archive
```

The ECR publish step requires GitHub Actions secrets named `ECR_AWS_ACCESS_KEY_ID` and `ECR_AWS_SECRET_ACCESS_KEY`. If those secrets are not configured, the workflow still publishes GHCR artifacts and skips the ECR update.

- Optionally updates the static GitHub Pages chart repository at:

```text
https://millerjem.github.io/zta
```

The GitHub Pages update requires a repository secret named `PAGES_REPO_TOKEN` with write access to `millerjem/millerjem.github.io`. Without that secret, the workflow still publishes GHCR artifacts and skips the Pages update.

Example pull command after publishing:

```sh
helm pull oci://ghcr.io/millerjem/zero-trust-palette-packs/charts/zta-network-microsegmentation --version 0.1.1
```

Example pack archive pull command after publishing:

```sh
oras pull ghcr.io/millerjem/zero-trust-palette-packs/packs/zta-network-microsegmentation:0.1.1
```

Example ECR pack archive pull command:

```sh
oras pull 103448924380.dkr.ecr.us-gov-east-1.amazonaws.com/zero-trust-palette-packs/spectro-packs/archive/zta-network-microsegmentation:0.1.1
```

For Palette VerteX, add the ECR registry as an OCI pack registry:

```text
Endpoint: 103448924380.dkr.ecr.us-gov-east-1.amazonaws.com
Base Content Path: zero-trust-palette-packs
```

Example static Helm repository usage:

```sh
helm repo add zta https://millerjem.github.io/zta
helm pull zta/zta-network-microsegmentation --version 0.1.1
```

GHCR packages are linked back to this public repository with OCI source annotations. If GitHub creates a package as private, change the package visibility once in GitHub under the package's settings: **Danger Zone** > **Change visibility** > **Public**. GitHub warns that a public package cannot be made private again.

## Public-Sector Alignment

These packs are not a complete ZTA program or an authorization package. They are reusable Kubernetes control building blocks that map to public-sector ZTA expectations:

- OMB M-22-09 organizes federal zero trust goals around Identity, Devices, Networks, Applications and Workloads, and Data.
- CISA's Zero Trust Maturity Model uses the same five pillars and adds visibility and analytics, automation and orchestration, and governance as cross-cutting capabilities.
- NIST SP 800-207 frames ZTA around continuous evaluation, policy decision points, and policy enforcement points.

## Publishing

After building, push each archive to an OCI registry path compatible with Palette custom packs. The `name` and `version` in each `pack.json` must match the archive tag used when publishing.
