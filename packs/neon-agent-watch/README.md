# NeonScan Watcher — Spectro Cloud Palette Pack

`neon-agent watch` is the in-cluster runtime for [NeonScan](https://polyswarm.io)
container security: it discovers running container images, submits them to
the NeonScan API for malware and supply-chain scanning, and surfaces results
as Kubernetes CRDs (`ImageScanResult`, `ClusterScanPolicy`, `SkippedImage`)
plus Prometheus metrics and a lite in-cluster UI.

## What this pack installs

- **CRDs** at `neonscan.polyswarm.io/v1alpha1`.
- **Watcher Deployment** (`neon-agent-watch`, 1 replica, distroless static
  image). Same pod serves a read-only Next.js lite UI on port 8090 in the
  default in-process UI mode (`ui.mode: in-process`). Port-forward by
  default; opt-in HTTP Basic auth available. Set `ui.mode: sidecar` to
  isolate the UI in its own Deployment.
- **ServiceAccount + ClusterRole + ClusterRoleBinding** scoped to pod/namespace
  read + CRD CRUD. Optional `secrets` read when `enablePrivateRegistries=true`.
- **PVC** (default) for the watcher's SQLite state at `/var/lib/neon-agent`.
- **Default `ClusterScanPolicy`** seeded on first install; subsequently owned
  by the operator via `kubectl edit clusterscanpolicy default`.
- **ServiceMonitor + PrometheusRule** opt-in via `prometheus.*.enabled`.

## Required values

| Key | Why |
|---|---|
| `apiKey.value` (or `apiKey.existingSecret`) | PolySwarm API key — auth for every scan submission. |
| `clusterId` | String label copied onto every `ImageScanResult`. Lets the SaaS frontend group scans by cluster. |

Everything else has sensible defaults. The full values surface is
documented inline in
[`../../charts/neon-agent-watch/values.yaml`](../../charts/neon-agent-watch/values.yaml).
The upstream operator-facing walkthrough lives in
[`polyswarm/neon-agent-chart`](https://github.com/polyswarm/neon-agent-chart).

## Pack presets

This pack includes presets for scan mode, private registry scanning, state storage, UI mode, UI auth,
Prometheus Operator integration, and runtime observation. Presets intentionally
do not set `apiKey.value`, `apiKey.existingSecret`, or `clusterId`; provide
those per cluster.

The `prometheus-operator` preset assumes the cluster already has the
`monitoring.coreos.com/v1` `ServiceMonitor` and `PrometheusRule` CRDs. Leave
that preset disabled unless Prometheus Operator, or an equivalent CRD provider,
is installed.

The pack schema exposes editable variables for required identity fields,
scan mode, scan depth, private-registry handling, replicas, and UI basic-auth settings. API key and UI password fields are
marked as masked password values in Palette. In the Palette parameter editor,
these values appear under `charts.neon-agent-watch`.

## Pack format note

This pack uses Palette's Helm-chart wrapper shape (`pack.json` + `charts/`).
Build it from this repo with:

```sh
sh scripts/build-spectro-pack.sh neon-agent-watch
```

The build packages `charts/neon-agent-watch/` and bundles the archive into
`dist/spectro-packs/neon-agent-watch-0.3.6.tar.gzip`.

## Logo

Placeholder — replace `packs/neon-agent-watch/logo.png` with a real PolySwarm mark before
publishing to a Palette pack registry. Recommended: 256×256 PNG, transparent
background.
