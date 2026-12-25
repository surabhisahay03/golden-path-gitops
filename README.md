# golden-path-gitops

Desired state of the cluster. Argo CD deploys what is on `main`.

| Path | Content | Owner |
|---|---|---|
| `charts/web-service` | Standard chart for an HTTP service | Platform |
| `envs/ENVIRONMENT/APP/values.yaml` | Settings and image digest of one application | Application team |
| `argocd/` | AppProjects, Applications and namespaces | Platform |

## Rules

- The chart sets the security context, network policies and probes. They have no
  setting, and the values schema refuses unknown settings.
- An image must come from `releases/*` and is pinned by digest.
- A smoke test runs after each deployment. If it fails, the sync is marked as
  failed. The new version is not rolled back.
- Only the `dev` environment is active.

## Checks

```bash
scripts/validate.sh          # Lint, render and validate every environment
scripts/test-rejections.sh   # Unsafe settings must be refused
```

Both run on each pull request. They need `helm` and `kubeconform`, which
`scripts/install-tool.sh` installs on Linux.

## Add an application

1. Create `envs/dev/APP/values.yaml`.
2. Add the namespace and Application to `argocd/dev/APP.yaml`.
3. Add the namespace to the destinations in `argocd/projects/apps-dev.yaml`.
