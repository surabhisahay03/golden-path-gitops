# golden-path-gitops

Desired state of the cluster. Argo CD deploys what is on `main`.

## What is deployed

| Path | Content | Owner |
|---|---|---|
| `charts/web-service` | Standard chart for an HTTP service | Platform |
| `envs/ENVIRONMENT/APP/values.yaml` | Settings and image digest of one application | Application team |
| `argocd/` | Projects, Applications, namespaces and image policies | Platform |

Only `dev` is active. The values for `test` and `prod` are checked but not deployed.

## Rules

- The chart sets the security context, network policies and probes. They have no setting,
  and the values schema refuses unknown settings.
- Kyverno runs only images from `releases/*` with a digest, a platform signature and
  provenance from the release workflow. It skips `kube-system`, `kyverno`, `argocd` and
  `external-secrets`.
- A smoke test runs after each deployment. If it fails, the sync is marked as failed, but
  the new version keeps running.
- A person merges every change.

## Add an application

1. Create `envs/dev/APP/values.yaml`. `APP` has lowercase letters, digits and single
   hyphens, like the repository name.
2. Add the namespace and Application to `argocd/dev/APP.yaml`.
3. Add the namespace to the destinations in `argocd/projects/apps-dev.yaml`.
4. For update pull requests, copy `argocd/dev/fastapi-demo-image-updater.yaml` and change
   the names.

## Promote

The same image moves to the next environment. It is not built again.

1. Check that it runs in the current environment and that its smoke test passed.
2. Copy the `tag` line, with its digest, to the values file of the next environment.
3. Open a pull request with only this change.

## Roll back

Open one pull request with two changes, and close any open image update for the application
after it is merged:

1. The last good digest in `envs/dev/APP/values.yaml`. Find it with
   `git log -p -- envs/dev/APP/values.yaml`.
2. `ignoreTags: ["*"]` under `commonUpdateSettings` in
   `argocd/dev/APP-image-updater.yaml`. Without it, the faulty version is proposed again.

Remove the second change when a fixed version is released.

## Checks

These run on each pull request. `scripts/install-tool.sh` installs their tools on Linux.
The [schemas](schemas/README.md) are stored here, so the checks do not download them.

```bash
scripts/validate.sh               # Lint, render and validate every environment
scripts/test-rejections.sh        # Unsafe settings must be refused
kyverno test tests/policies       # Wrong images must be refused
scripts/test-signature-policy.sh  # Signatures and provenance, with a local registry
```
