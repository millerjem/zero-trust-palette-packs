# Istio Namespace Injection Pack

This is a minimal Helm-backed Spectro Cloud Palette pack that manages a namespace and optionally adds the Istio sidecar injection label.

## ZTA Pillar Mapping

This pack supports the Networks and Applications and Workloads pillars by making service mesh enrollment explicit. When enabled, the target namespace receives the `istio-injection: enabled` label so workloads can participate in sidecar-mediated mTLS, traffic policy, telemetry, and workload-to-workload controls.

This pack does not install Istio. It is meant to be paired with an Istio or service mesh pack already present in the cluster profile.

## Values

```yaml
namespace:
  name: "sample-app"
  create: true
  labels: {}
  annotations: {}

istio:
  injection:
    enabled: true
    labelKey: "istio-injection"
    labelValue: "enabled"
```

Set `istio.injection.enabled` to `false` to omit the injection label while still managing the namespace and any custom labels.

## Palette Presets

Palette discovers the pack presets from `presets.yaml` at the pack root. The file defines two presets in the `istio-injection` group:

- `injection-enabled`: sets `istio.injection.enabled: true`
- `injection-disabled`: sets `istio.injection.enabled: false`

## ZTA Hardening Rationale

Zero trust network guidance emphasizes encrypted and authenticated traffic without implicit trust in location. Service mesh enrollment can help teams apply mTLS, authorization policy, and telemetry consistently. This pack keeps that enrollment controlled by a visible Palette preset instead of a hidden manual namespace label.
