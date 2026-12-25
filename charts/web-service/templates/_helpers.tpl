{{/* Shared by the web pods and the smoke test, so that both have the same limits. */}}
{{- define "web-service.podSecurity" -}}
automountServiceAccountToken: false
securityContext:
  runAsNonRoot: true
  seccompProfile:
    type: RuntimeDefault
{{- end }}

{{- define "web-service.containerSecurity" -}}
securityContext:
  allowPrivilegeEscalation: false
  readOnlyRootFilesystem: true
  capabilities:
    drop: [ALL]
{{- end }}

{{- define "web-service.resources" -}}
resources:
  requests:
    cpu: {{ .Values.resources.cpuRequest }}
    memory: {{ .Values.resources.memoryRequest }}
  limits:
    memory: {{ .Values.resources.memoryLimit }}
{{- end }}

{{- define "web-service.webLabels" -}}
app.kubernetes.io/name: {{ .Release.Name }}
app.kubernetes.io/component: web
{{- end }}

{{- define "web-service.smokeTestLabels" -}}
app.kubernetes.io/name: {{ .Release.Name }}
app.kubernetes.io/component: smoke-test
{{- end }}
