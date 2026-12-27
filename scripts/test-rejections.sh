#!/usr/bin/env bash
# Proves that the chart refuses unsafe or unknown settings from an application.
set -euo pipefail
cd "$(dirname "$0")/.."

values="envs/dev/fastapi-demo/values.yaml"
digest="sha256:0000000000000000000000000000000000000000000000000000000000000000"

render() {
  helm template test charts/web-service --values "$values" "$@" 2>&1
}

expect_rejected() {
  local name="$1"
  shift
  local output
  if output="$(render "$@")"; then
    echo "NOT REJECTED: $name"
    exit 1
  fi
  # Another error, such as a typing mistake in this test, must not count.
  if ! grep -q "specifications of the schema" <<< "$output"; then
    echo "WRONG REASON: $name"
    echo "$output"
    exit 1
  fi
  echo "rejected: $name"
}

render > /dev/null
echo "accepted: the unchanged values"

expect_rejected "run as root" --set securityContext.runAsNonRoot=false
expect_rejected "turn off the network policy" --set networkPolicy.enabled=false
expect_rejected "unknown setting below resources" --set resources.privileged=true
expect_rejected "remove the smoke test" --set smokeTest=null
expect_rejected "unsigned image path" --set image.repository=acrgitopsoxpeod.azurecr.io/candidates/fastapi-demo
expect_rejected "another registry" --set image.repository=docker.io/releases/fastapi-demo
expect_rejected "tag without a digest" --set image.tag=main
expect_rejected "different tag name" --set "image.tag=latest@$digest"
expect_rejected "application name with a dot" --set image.repository=acrgitopsoxpeod.azurecr.io/releases/fastapi.demo
expect_rejected "application name that ends with a hyphen" --set image.repository=acrgitopsoxpeod.azurecr.io/releases/fastapi-
expect_rejected "health path that adds a YAML field" --set-json 'healthPath="/healthz\n              host: other.example"'
expect_rejected "health path with a comment" --set-json 'healthPath="/healthz #"'
expect_rejected "health path with a query" --set 'healthPath=/healthz?a=b'
