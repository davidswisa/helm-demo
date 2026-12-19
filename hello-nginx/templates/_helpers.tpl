{{/*
Selector labels — used by Service.spec.selector, Deployment.spec.selector.matchLabels, and Pod labels.
Keep these immutable so upgrades never break Deployment selectors!
*/}}
{{- define "hello-nginx.selectorLabels" -}}
app.kubernetes.io/name: {{ .Chart.Name }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{/*
Common labels — includes selectorLabels plus extra metadata labels for resource headers.
*/}}
{{- define "hello-nginx.labels" -}}
{{ include "hello-nginx.selectorLabels" . }}
app.kubernetes.io/version: {{ .Chart.AppVersion | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
{{- end }}
