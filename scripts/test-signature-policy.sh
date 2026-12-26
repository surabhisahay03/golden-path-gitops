#!/usr/bin/env bash
# Tests signed-by-release-workflow with signed images in a local registry. The
# test policy is a copy that trusts a throwaway key and the local registry. Needs
# kyverno, cosign, crane and yq. GitHub runners include yq.
set -euo pipefail
cd "$(dirname "$0")/.."

registry="localhost:5005"
builder="https://github.com/surabhisahay03/golden-path-workflows/.github/workflows/release.yml@refs/tags/v1"
work="$(mktemp -d)"
trap 'kill "$registry_pid" 2> /dev/null || true; rm -rf "${work:?}"' EXIT

crane registry serve --address "$registry" > "$work/registry.log" 2>&1 &
registry_pid=$!
curl --silent --fail --retry 10 --retry-connrefused --retry-delay 1 "http://$registry/v2/" > /dev/null

export COSIGN_PASSWORD="throwaway"
cosign generate-key-pair --output-key-prefix "$work/key" 2> /dev/null
registry_glob="$registry/*" key_file="$work/key.pub" yq '
  .spec.matchImageReferences[0].glob = strenv(registry_glob) |
  .spec.attestors[0].cosign.key.data = load_str(strenv(key_file))
' argocd/policies/signed-by-release-workflow.yaml > "$work/policy.yaml"

# Like the release workflow, this does not use the public signing log.
echo '{"mediaType":"application/vnd.dev.sigstore.signingconfig.v0.2+json","rekorTlogConfig":{},"tsaConfig":{}}' > "$work/no-log.json"
echo '{"bomFormat":"CycloneDX","specVersion":"1.6"}' > "$work/sbom.json"

sign() {
  cosign "$@" --key "$work/key.key" --signing-config "$work/no-log.json" --yes "$image" > "$work/cosign.log" 2>&1 ||
    { cat "$work/cosign.log"; exit 1; }
}

add_signature() { sign sign; }
add_sbom() { sign attest --type cyclonedx --predicate "$work/sbom.json"; }
add_provenance() {
  jq --null-input --arg builder "$1" --arg ref "$2" '{
    buildDefinition: {buildType: "test", externalParameters: {source: {ref: $ref}}, resolvedDependencies: []},
    runDetails: {builder: {id: $builder}}
  }' > "$work/provenance.json"
  sign attest --type slsaprovenance1 --predicate "$work/provenance.json"
}

# Each test needs its own digest, because signatures belong to a digest.
new_image() {
  name="$1"
  echo "$name" > "$work/name"
  tar --create --file "$work/layer.tar" --directory "$work" name
  image="$(crane append --oci-empty-base --new_layer "$work/layer.tar" --new_tag "$registry/releases/$name" 2> /dev/null)"
}

expect() {
  local expected="$1" output
  cat > "$work/pod.yaml" << EOF
apiVersion: v1
kind: Pod
metadata:
  name: test
spec:
  containers:
    - name: app
      image: $image
EOF
  # Kyverno also fails when it refuses a pod, so only the result text is checked.
  output="$(kyverno apply "$work/policy.yaml" --resource "$work/pod.yaml" --policy-report 2>&1 || true)"
  if ! grep --quiet --fixed-strings "$expected" <<< "$output"; then
    echo "WRONG RESULT: $name, expected: $expected"
    echo "$output"
    exit 1
  fi
  echo "$name: $expected"
}

new_image "complete-release"
add_signature
add_sbom
add_provenance "$builder" refs/heads/main
expect "result: pass"

new_image "no-signature-but-sbom-and-provenance"
add_sbom
add_provenance "$builder" refs/heads/main
expect "Every image needs a valid platform signature."

new_image "no-provenance"
add_signature
add_sbom
expect "Every image needs signed provenance."

new_image "provenance-from-another-workflow"
add_signature
add_provenance "https://github.com/example/app/.github/workflows/release.yml@refs/heads/main" refs/heads/main
expect "The provenance must name the platform release workflow at v1."

new_image "provenance-from-another-branch"
add_signature
add_provenance "$builder" refs/heads/test
expect "The provenance must name the main branch."
