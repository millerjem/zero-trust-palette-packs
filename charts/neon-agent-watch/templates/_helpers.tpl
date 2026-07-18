{{/* vim: set filetype=mustache: */}}

{{/*
Expand the name of the chart.
*/}}
{{- define "neon-agent-watch.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Fully qualified app name. Truncated at 63 chars (DNS-1123 label limit)
because some Kubernetes name fields require it.
*/}}
{{- define "neon-agent-watch.fullname" -}}
{{- if .Values.fullnameOverride -}}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- $name := default .Chart.Name .Values.nameOverride -}}
{{- if contains $name .Release.Name -}}
{{- .Release.Name | trunc 63 | trimSuffix "-" -}}
{{- else -}}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Chart label string used by app.kubernetes.io/version.
*/}}
{{- define "neon-agent-watch.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" -}}
{{- end -}}

{{/*
Common labels — applied to every resource.
*/}}
{{- define "neon-agent-watch.labels" -}}
helm.sh/chart: {{ include "neon-agent-watch.chart" . }}
{{ include "neon-agent-watch.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/part-of: neon-agent
{{- end -}}

{{/*
Selector labels — narrower than common labels; used for Service +
Deployment selector matching.
*/}}
{{- define "neon-agent-watch.selectorLabels" -}}
app.kubernetes.io/name: {{ include "neon-agent-watch.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end -}}

{{/*
Component-specific labels. Used to distinguish the watcher pod from
the (later) UI pod.
*/}}
{{- define "neon-agent-watch.watcherLabels" -}}
{{ include "neon-agent-watch.labels" . }}
app.kubernetes.io/component: watch
{{- end -}}

{{- define "neon-agent-watch.watcherSelectorLabels" -}}
{{ include "neon-agent-watch.selectorLabels" . }}
app.kubernetes.io/component: watch
{{- end -}}

{{/*
UI-component labels. Used for the sibling-Deployment shape
(ui.mode=sidecar) where the lite UI runs as a separate pod against
the same image. In-process mode (ui.mode=in-process) doesn't render
these — the UI HTTP handler shares the watcher pod.
*/}}
{{- define "neon-agent-watch.uiLabels" -}}
{{ include "neon-agent-watch.labels" . }}
app.kubernetes.io/component: ui
{{- end -}}

{{- define "neon-agent-watch.uiSelectorLabels" -}}
{{ include "neon-agent-watch.selectorLabels" . }}
app.kubernetes.io/component: ui
{{- end -}}

{{/*
uiServiceSelectorLabels resolves which pods the <release>-ui Service
fronts:
- in-process mode: watcher pod (carries both the reconciler and the
  embedded HTTP handler on the same port)
- sidecar mode: dedicated UI pod from deployment-ui.yaml
*/}}
{{- define "neon-agent-watch.uiServiceSelectorLabels" -}}
{{- if eq (.Values.ui.mode | default "in-process") "sidecar" -}}
{{ include "neon-agent-watch.uiSelectorLabels" . }}
{{- else -}}
{{ include "neon-agent-watch.watcherSelectorLabels" . }}
{{- end -}}
{{- end -}}

{{/*
ServiceAccount name for the watcher.
*/}}
{{- define "neon-agent-watch.serviceAccountName" -}}
{{ include "neon-agent-watch.fullname" . }}
{{- end -}}

{{/*
Image reference helper for the watcher.
*/}}
{{- define "neon-agent-watch.image" -}}
{{- $tag := default .Chart.AppVersion .Values.image.tag -}}
{{- printf "%s:%s" .Values.image.repository $tag -}}
{{- end -}}

{{/*
Resolve the API key Secret name. When apiKey.existingSecret is set we
trust the customer; otherwise we generate a Secret named after the
release.
*/}}
{{- define "neon-agent-watch.apiKeySecretName" -}}
{{- if .Values.apiKey.existingSecret -}}
{{- .Values.apiKey.existingSecret -}}
{{- else -}}
{{- printf "%s-apikey" (include "neon-agent-watch.fullname" .) -}}
{{- end -}}
{{- end -}}

{{/*
Resolve the state-DSN Secret name (Postgres path). Empty when the
backend is sqlite.
*/}}
{{- define "neon-agent-watch.stateDsnSecretName" -}}
{{- if eq .Values.state.backend "postgres" -}}
{{- if .Values.state.postgres.existingSecret -}}
{{- .Values.state.postgres.existingSecret -}}
{{- else -}}
{{- printf "%s-state-dsn" (include "neon-agent-watch.fullname" .) -}}
{{- end -}}
{{- end -}}
{{- end -}}

{{/*
Resolve --state-dsn flag value. Reads from the secret-mounted env var
when on Postgres so the DSN doesn't leak into a kubectl describe.
*/}}
{{- define "neon-agent-watch.stateDsnFlag" -}}
{{- if eq .Values.state.backend "postgres" -}}
$(STATE_DSN)
{{- else -}}
sqlite://{{ .Values.state.sqlite.path }}
{{- end -}}
{{- end -}}

{{/*
Inspektor Gadget component labels — P2-12 DaemonSet that produces
trace_open / trace_exec events into the watcher's ingest plane.
*/}}
{{- define "neon-agent-watch.igLabels" -}}
{{ include "neon-agent-watch.labels" . }}
app.kubernetes.io/component: inspektor-gadget
{{- end -}}

{{- define "neon-agent-watch.igSelectorLabels" -}}
{{ include "neon-agent-watch.selectorLabels" . }}
app.kubernetes.io/component: inspektor-gadget
{{- end -}}

{{/*
Inspektor Gadget ServiceAccount name — kept independent of the
watcher SA so the privileged DaemonSet's RBAC is auditable on its
own.
*/}}
{{- define "neon-agent-watch.igServiceAccountName" -}}
{{- printf "%s-gadget" (include "neon-agent-watch.fullname" .) -}}
{{- end -}}
