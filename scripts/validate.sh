#!/usr/bin/env bash
# Renders every environment and checks all manifests against the Kubernetes,
# Argo CD and Kyverno schemas.
set -euo pipefail
cd "$(dirname "$0")/.."

# The schemas are in this repository, so this check needs no download.
check_schema() {
  kubeconform -strict -summary \
    -schema-location "schemas/kubernetes/{{.ResourceKind}}{{.KindSuffix}}.json" \
    -schema-location "schemas/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json" "$@"
}

for values in envs/*/*/values.yaml; do
  app_dir="$(dirname "$values")"
  app="$(basename "$app_dir")"
  environment="$(basename "$(dirname "$app_dir")")"

  echo "== $app in $environment"
  helm lint --strict --quiet charts/web-service --values "$values"
  helm template "$app" charts/web-service --namespace "$app-$environment" --values "$values" | check_schema
done

echo "== Argo CD resources"
check_schema argocd
