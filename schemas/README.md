# Schemas

Copies of the JSON schemas that `scripts/validate.sh` uses. The files are in the
repository so that a failed download cannot block a merge, such as a rollback.

A kind without a schema here fails validation. To add a kind or change a version,
edit `scripts/update-schemas.sh`, run it and review the change.

| Folder | Source | License |
|---|---|---|
| `kubernetes` | [yannh/kubernetes-json-schema](https://github.com/yannh/kubernetes-json-schema) | Apache 2.0 |
| All others | [datreeio/CRDs-catalog](https://github.com/datreeio/CRDs-catalog) | Apache 2.0 |
