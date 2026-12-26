# golden-path-gitops

Desired state of the cluster. Argo CD deploys what is on `main`.

| Path | Content | Owner |
|---|---|---|
| `charts/web-service` | Standard chart for an HTTP service | Platform |
| `envs/ENVIRONMENT/APP/values.yaml` | Settings and image digest of one application | Application team |
| `argocd/` | AppProjects, Applications, namespaces and image policies | Platform |

## Rules

- The chart sets the security context, network policies and probes. They have no
  setting, and the values schema refuses unknown settings.
- An image must come from `releases/*` and is pinned by digest.
- A smoke test runs after each deployment. If it fails, the sync is marked as
  failed. The new version is not rolled back.
- Only the `dev` environment is active. The values for `test` and `prod` are checked,
  but `argocd/root.yaml` does not include these environments.

## Image policies

Kyverno applies `argocd/policies` to every namespace except `kube-system`,
`kyverno`, `argocd` and `external-secrets`. Each main, init and ephemeral container
needs an image from `releases/*` with a digest, a platform signature and signed
provenance from the platform release workflow on `main`.

## Checks

```bash
scripts/validate.sh          # Lint, render and validate every environment
scripts/test-rejections.sh   # Unsafe settings must be refused
kyverno test tests/policies  # The image policies must refuse wrong images
scripts/test-signature-policy.sh  # Signatures and provenance, with a local registry
```

All run on each pull request. `scripts/install-tool.sh` installs the tools
that they need on Linux. The [schemas](schemas/README.md) are part of this repository.

## Add an application

1. Create `envs/dev/APP/values.yaml`.
2. Add the namespace and Application to `argocd/dev/APP.yaml`.
3. Add the namespace to the destinations in `argocd/projects/apps-dev.yaml`.

## Promote a release

The same image moves from one environment to the next. It is not built again.

1. Check that the release runs in the current environment and its smoke test passed.
2. Copy the `tag` line, with its digest, to the values file of the next environment.
3. Open a pull request with only this change. A person merges it.

Image Updater changes `dev` only. The required check refuses its pull requests for
other environments.
