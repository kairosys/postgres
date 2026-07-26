# AGENTS.md — postgres workspace

## What lives here

This is NOT the PostgreSQL source tree (no `src/`, no Makefile, not a git repo).
It is a **local data + Kubernetes deployment** scaffold for a Postgres 18 stack:

```
data/          ← live PG data dir (PG_VERSION, global/, pg_wal/…) — DO NOT EDIT MANUALLY while server runs
k8s/           ← Kustomize/kubectl manifests that run the cluster locally (kind/minikube/Docker Desktop)
  postgres-secret.yaml      POSTGRES_USER/PASSWORD Secret        ← gitignored (contains credentials)
  pgadmin-secret.yaml       matching pgAdmin Secret              ← gitignored (misnamed; reuses key names)
  postgres-statefulset.yaml Headless Service + StatefulSet + Namespace `furseal`
data/18/docker/postgresql.conf, postmaster.pid, … ← runtime artifacts from a docker-mounted data dir at /mnt/workspaces/postgres/data
.DS_Store      macOS Finder metadata (harmless noise)
.gitignore     ignores the Secret YAMLs above so creds don't leak into VCS
```

No build system. No tests. No lint. `kubectl`/`kustomize` are the only tools that touch this repo meaningfully.**  verify** by `kubectl apply -f k8s/` and connecting via pgAdmin on `pgadmin.localhost` (Ingress) or port-forwarding the Service.