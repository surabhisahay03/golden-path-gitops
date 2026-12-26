#!/usr/bin/env bash
# Usage: install-tool.sh TOOL
# Installs a pinned release binary after checking its SHA-256.
set -euo pipefail

case "$1" in
  helm)
    # The Helm version that Argo CD 3.6.7 uses.
    url="https://get.helm.sh/helm-v4.3.3-linux-amd64.tar.gz"
    sha="6cdf79e68da335e67f615c89c9ff090ff4733dbfef5ee8fd5f93ffbdd7460656"
    path_in_archive="linux-amd64/helm" ;;
  kubeconform)
    url="https://github.com/yannh/kubeconform/releases/download/v0.8.0/kubeconform-linux-amd64.tar.gz"
    sha="9bc2bffbf71f261128533edaf912153948b7ff238f9a531ae6d34466ec287883"
    path_in_archive="kubeconform" ;;
  actionlint)
    url="https://github.com/rhysd/actionlint/releases/download/v1.7.12/actionlint_1.7.12_linux_amd64.tar.gz"
    sha="8aca8db96f1b94770f1b0d72b6dddcb1ebb8123cb3712530b08cc387b349a3d8"
    path_in_archive="actionlint" ;;
  zizmor)
    url="https://github.com/zizmorcore/zizmor/releases/download/v1.33.1/zizmor-x86_64-unknown-linux-gnu.tar.gz"
    sha="3e6a301c7a820a2501915f5a9de8c0486da82bdec7965f068477538a98743d43"
    path_in_archive="zizmor" ;;
  kyverno)
    # The Kyverno version on the cluster.
    url="https://github.com/kyverno/kyverno/releases/download/v1.20.0/kyverno-cli_v1.20.0_linux_x86_64.tar.gz"
    sha="06b8f3ca7b5626473be8fb4d343ad54ab84e317142766f72420e7d44b80942e2"
    path_in_archive="kyverno" ;;
  cosign)
    url="https://github.com/sigstore/cosign/releases/download/v3.1.7/cosign-linux-amd64"
    sha="51c91de4d1a42872db0067b48518175e8cb08f6c1d53c21bdc8cb1c552f53afe"
    path_in_archive="" ;;
  crane)
    url="https://github.com/google/go-containerregistry/releases/download/v0.22.1/go-containerregistry_Linux_x86_64.tar.gz"
    sha="0ab7a1d6932a213aed964ce97666c3077fe691c8606413674a8b3e0b9ec4cda0"
    path_in_archive="crane" ;;
  *)
    echo "Unknown tool: $1"
    exit 2 ;;
esac

bin="${INSTALL_DIR:-$HOME/.local/bin}"
work="$(mktemp -d)"
trap 'rm -rf "${work:?}"' EXIT

curl --silent --show-error --fail --location --retry 3 --output "$work/download" "$url"
echo "$sha  $work/download" | sha256sum --check --quiet

mkdir -p "$bin"
if [[ -n "$path_in_archive" ]]; then
  tar --extract --gzip --file "$work/download" --directory "$work"
  install --mode 0755 "$work/$path_in_archive" "$bin/$1"
else
  install --mode 0755 "$work/download" "$bin/$1"
fi
if [[ -n "${GITHUB_PATH:-}" ]]; then
  echo "$bin" >> "$GITHUB_PATH"
fi
