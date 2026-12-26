#!/usr/bin/env bash
# Downloads the schemas that validate.sh uses. Run it after changing a version
# below or adding a kind, and review the result as a normal change.
set -euo pipefail
cd "$(dirname "$0")/../schemas"

raw="https://raw.githubusercontent.com"
# Kubernetes 1.36.6
kubernetes="$raw/yannh/kubernetes-json-schema/d1c4696e4196b30341bd6831f1eaead0585ce936/v1.36.6-standalone-strict"
# Argo CD, Image Updater and Kyverno
custom="$raw/datreeio/CRDs-catalog/949aa8790a8382b195262b7b0655f7c91989fb62"

download() {
  curl --silent --show-error --fail --retry 3 --create-dirs --output "$2" "$1"
}

for kind in deployment-apps-v1 job-batch-v1 namespace-v1 networkpolicy-networking-v1 service-v1; do
  download "$kubernetes/$kind.json" "kubernetes/$kind.json"
done

for kind in \
  argoproj.io/application_v1alpha1 \
  argoproj.io/appproject_v1alpha1 \
  argocd-image-updater.argoproj.io/imageupdater_v1alpha1 \
  policies.kyverno.io/imagevalidatingpolicy_v1 \
  policies.kyverno.io/validatingpolicy_v1; do
  download "$custom/$kind.json" "$kind.json"
done
