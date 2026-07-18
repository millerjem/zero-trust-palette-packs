# neon-agent-watch

**Helm chart for [neon-agent](https://github.com/polyswarm/neon-agent) —
PolySwarm's software supply-chain telemetry for running Kubernetes
clusters.**

neon-agent watches the images and packages actually running on your
clusters, scans them against the PolySwarm NeonScan container +
package threat-intelligence backend, and surfaces verdicts as native
Kubernetes CRDs and a built-in web UI. Single Go binary, distroless
runtime, no sidecars, no Node.js at runtime, no out-of-cluster shadow
API.

> **Design-partner build.** v0.2 surface; CRD shapes + chart values
> are committed to per-version stability. Spectro Cloud, ArgoCD, Flux
> and bare-helm flows are all in scope — reach out
> (sb@polyswarm.io) if you hit anything that doesn't fit your
> platform's idioms.

---

## What it looks like

### Cluster overview

One pane showing the cluster's current scan-risk profile, freshness,
and the top-N most worrying images. Drives the "is everything OK?"
question for SREs.

![Cluster overview](screenshots/cluster-overview.png)

### Image inventory

Every image the watcher has seen, faceted by recommendation
(`safe` / `caution` / `warning` / `danger`), with per-row links into
a drill-down view. Skipped images (private registries, missing creds)
get their own tab so an evaluator sees exactly what would need
`imagePullSecrets` work.

![Image inventory](screenshots/image-inventory.png)

---

## What ships in this chart

| Resource | Purpose |
|---|---|
| `Deployment` neon-agent-watch | The watcher pod (Phase-1 image-scan loop) + lite UI on `:8090`. |
| `DaemonSet` neon-agent-watch-gadget *(opt-in)* | Inspektor Gadget eBPF tracer for Phase-2 runtime SBOM. Gated by `runtimeObservation.inspektorGadget.enabled`. |
| `CustomResourceDefinition` x5 | `ImageScanResult`, `ClusterScanPolicy`, `SkippedImage` always; `PackageScanResult` + `RuntimeImageInventory` when `runtimeObservation.enabled=true`. |
| `ServiceAccount` + `ClusterRole` + `ClusterRoleBinding` | Pod read (for image discovery), our CRDs read/write, optional secrets read (when `enablePrivateRegistries=true`), optional `coordination.k8s.io/Lease` for leader election. |
| `Service` (`ClusterIP`) | UI on port `8090`, metrics on `9090`. |
| `PersistentVolumeClaim` *(SQLite mode)* | RWO 2 GiB by default for the watcher's local state. Postgres mode skips the PVC. |
| `ServiceMonitor` + `PrometheusRule` *(opt-in)* | `prometheus.serviceMonitor.enabled=true` lights up scrapes; the alert ruleset covers scan-failure rate, stale results, malware detected, runtime tampered/unknown spikes, and queue saturation. |

---

## Container image

The chart's default image is **`ghcr.io/polyswarm/neon-agent`**.

| Reference | Notes |
|---|---|
| `ghcr.io/polyswarm/neon-agent:vX.Y.Z` | Stable per-version tag. Pin in production. |
| `ghcr.io/polyswarm/neon-agent:X.Y` | Tracks the minor — fine for staging. |
| `ghcr.io/polyswarm/neon-agent:latest` | Tracks the most recent published tag. Avoid in production. |

Tags are produced by neon-agent's `.github/workflows/release.yml` on
every `vX.Y.Z` tag push — multi-arch (linux/amd64 + linux/arm64),
distroless `static-debian12:nonroot` base (UID 65532), Buildx + GHA
cache. The image is digest-pinned in the chart's `appVersion`.

**Availability for design partners.** The package is currently
visibility-gated to the polyswarm GitHub org while the v0.2 surface
stabilizes. Two access paths:

1. **Org membership** — ask sb@polyswarm.io to add your GitHub user
   to a team with `read:packages` on the org. Then anonymous
   `docker pull` works.
2. **Fine-grained PAT** — `read:packages` scope on a customer-owned
   token, used as the password for `docker login ghcr.io`. Pre-create
   it as a `kubernetes.io/dockerconfigjson` secret and reference it
   via `imagePullSecrets`:

```yaml
imagePullSecrets:
  - name: ghcr-neon-agent
```

The release workflow flips the package to **public** at the v1.0 tag
— no code or chart changes required, just a visibility toggle on the
package page. After that point, no auth required for `docker pull`.

---

## Install

```bash
helm repo add neon-agent https://polyswarm.github.io/neon-agent-chart   # (when published)
helm install neon-agent neon-agent/neon-agent-watch \
  --namespace neon-agent --create-namespace \
  --set image.tag=v0.3.1 \
  --set apiKey.value=$POLYSWARM_API_KEY \
  --set clusterId=acme-prod-east
```

Or render templates straight from a local checkout to inspect before
applying:

```bash
helm template my-release ./chart/neon-agent-watch \
  --set image.tag=v0.3.1 \
  --set apiKey.value=$POLYSWARM_API_KEY \
  --set clusterId=acme-prod-east \
  | less
```

---

## Key values

| Value | Default | Purpose |
|---|---|---|
| `image.repository` | `ghcr.io/polyswarm/neon-agent` | OCI image source. |
| `image.tag` | `appVersion` from `Chart.yaml` | Pin to `vX.Y.Z` in production. |
| `image.pullPolicy` | `IfNotPresent` | |
| `imagePullSecrets` | `[]` | Reference a `dockerconfigjson` secret here when GHCR auth is required. |
| `apiKey.value` / `apiKey.existingSecret` | — | PolySwarm API key — required for outbound scans. Use `existingSecret` in GitOps. |
| `clusterId` | `""` | Stamped onto every emitted CRD. Differentiates clusters in multi-cluster dashboards (Spectro Cloud Palette, ArgoCD, Flux). |
| `scanMode` | `public` | `public` only scans anonymously-pullable images (default + recommended for new installs). `all` scans everything (private failures are loud). `allowlisted` is `public` minus the per-image probe. |
| `registryAllowlist` | `[]` | Extra registry hostnames considered scannable without `imagePullSecrets`. |
| `enablePrivateRegistries` | `false` | When true, the watcher resolves `imagePullSecrets` from pod ServiceAccounts and pushes private images to the NeonScan registry. |
| `state.backend` | `sqlite` | `sqlite` (single replica, RWO PVC) or `postgres` (HA, leader-elected). |
| `state.retention` | `14d` | Prune terminal-state ImageScanResults older than this. Accepts `d`/`w` suffixes. |
| `persistence.enabled` | `true` | RWO PVC for SQLite state. `false` falls back to `emptyDir` (warn-and-run). |
| `replicas` | `1` | >1 only with `state.backend=postgres` + `leaderElect.enabled=true`. |
| `leaderElect.enabled` | `null` (auto) | Auto-on when `state.backend=postgres` AND `replicas>1`. Explicit `true`/`false` overrides. |
| `runtimeObservation.enabled` | `false` | Phase-2 opt-in. Brings the IG DaemonSet + `PackageScanResult` + `RuntimeImageInventory` CRDs + privacy-preserving runtime-SBOM pipeline. |
| `runtimeObservation.inspektorGadget.enabled` | `false` | The privileged eBPF DaemonSet itself. Requires `hostPID` + debugfs/bpffs/cgroup host mounts (chart wires these). |
| `runtimeObservation.scanBackend.mode` | `saas` | `saas` \| `in-cluster` \| `none`. `none` runs the collect/audit loop without submitting; PSR CRDs still emit. |
| `ui.mode` | `in-process` | `in-process` serves the lite UI from the watcher pod. `sidecar` runs a separate read-only UI deployment. |
| `ui.basicAuth.enabled` | `false` | HTTP Basic on the UI. Set username + password (or `existingSecret`). |
| `prometheus.serviceMonitor.enabled` | `false` | Standard prometheus-operator ServiceMonitor on `:9090`. |
| `prometheus.rules.enabled` | `false` | PrometheusRule bundle covering scan-failure rate, stale results, malware detected, runtime tampered, queue full. |
| `defaultPolicy.install` | `true` | Seed a `ClusterScanPolicy/default` so `kubectl get clusterscanpolicy default` returns something out of the box. |

Phase-1 CRDs install unconditionally; Phase-2 CRDs install only
when `runtimeObservation.enabled=true`.

---

## Privacy contract

The agent's contract with the outside world is narrow — it matters
for procurement and the legal review most platforms hit before
deploying anything new:

- **Out:** image references and (Phase 2 only) package identity hashes
  go to NeonScan over HTTPS. No pod names, namespaces, cluster
  identifiers, file paths, container metadata, or audit-log rows
  ever leave the cluster — enforced at the request-DTO level so no
  future code can leak them.
- **In:** scan verdicts come back over the same connection and are
  reflected into CRDs your platform stack already knows how to read.
- **Audit trail** (Phase 2): which pod loaded which package, when —
  lives in the watcher's local DB (SQLite or Postgres). Never
  transmitted.

---

## Platform notes

- **Spectro Cloud Palette.** Chart shape matches the Palette App
  profile in spec
  [`03-spectro-bundle.md`](https://github.com/polyswarm/neonscan/blob/main/specs/neon-agent/03-spectro-bundle.md).
  `clusterId` should be set to the Palette cluster name so emitted
  CRDs are diffable across the fleet.
- **ArgoCD / Flux.** Chart is GitOps-friendly: no required pre-deploy
  jobs, all CRDs install via the chart's `crds/` directory, secrets
  fully overridable via `existingSecret`.
- **PSA `restricted`.** Default pod spec drops all caps, runs as
  non-root UID 65532, no privileged mounts. The Phase-2 IG DaemonSet
  is privileged by necessity and is opt-in.
- **Air-gap.** `runtimeObservation.scanBackend.mode=in-cluster` plus
  an in-cluster NeonScan install yields a no-egress deployment.
  Use `runtimeObservation.scanBackend.mode=none` for collect/audit-
  only operation without any scan backend.

---

## See also

- [neon-agent](https://github.com/polyswarm/neon-agent) — agent source.
- [neonscan](https://github.com/polyswarm/neonscan) — backend the agent
  POSTs to. Specs for the agent live at
  [`neonscan/specs/neon-agent/`](https://github.com/polyswarm/neonscan/tree/main/specs/neon-agent).
- [polyswarm.io](https://polyswarm.io) — PolySwarm.

Issues + design-partner conversations: **sb@polyswarm.io**.
