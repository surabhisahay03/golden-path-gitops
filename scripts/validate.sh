#!/usr/bin/env bash
# Renders every environment and checks all manifests against the Kubernetes,
# Argo CD and Kyverno schemas.
set -euo pipefail
cd "$(dirname "$0")/.."

raw="https://raw.githubusercontent.com"
kubernetes_schemas="$raw/yannh/kubernetes-json-schema/d1c4696e4196b30341bd6831f1eaead0585ce936/{{.NormalizedKubernetesVersion}}-standalone{{.StrictSuffix}}/{{.ResourceKind}}{{.KindSuffix}}.json"
custom_schemas="$raw/datreeio/CRDs-catalog/949aa8790a8382b195262b7b0655f7c91989fb62/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json"

check_schema() {
  kubeconform -strict -summary -kubernetes-version 1.36.6 \
    -schema-location "$kubernetes_schemas" -schema-location "$custom_schemas" "$@"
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
