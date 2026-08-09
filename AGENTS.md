# AGENTS.md — postgres workspace

## What lives here

Local development scaffold for a PostgreSQL 18 + pgAdmin 4 stack running on Kind. No build system, no tests, no lint. Only `kubectl`/`kustomize` operations.

## Commands

**Apply order** (mandatory — apply out of order causes `CreateContainerConfigError`):
```bash
kubectl apply -f k8s/postgres-statefulset.yaml    # Service + StatefulSet
kubectl apply -f k8s/postgres-secret.yaml           # POSTGRES_USER/PASSWORD (envFrom ref)
kubectl apply -f k8s/pgadmin-secret.yaml            # PGADMIN_DEFAULT_EMAIL/PASSWORD
kubectl apply -f k8s/pgadmin-deployment.yaml        # Deployment + Ingress (depends on secret)
```

**Tear down** (preserves `data/` on host):
```bash
kubectl delete -f k8s/pgadmin-deployment.yaml -f k8s/pgadmin-secret.yaml -f k8s/postgres-secret.yaml -f k8s/postgres-statefulset.yaml
```

**Restart Postgres only** (keeps data):
```bash
kubectl rollout restart statefulset/postgres
```

## Connectivity

- Postgres DNS: `postgres.default.svc.cluster.local:5432`
- pgAdmin web: `http://pgadmin.localhost` (add `127.0.0.1 pgadmin.localhost` to `/etc/hosts`)
- Port-forward fallback: `kubectl port-forward svc/pgadmin 8080:80`

## Gotchas

- `k8s/*-secret.yaml`, `k8s/*-external-ingress.yaml`, and `data/` are gitignored. Create/update these files locally from scratch — they won't be tracked.
- `data/` is the live PG data directory mounted via `hostPath` → DO NOT EDIT while server runs.
- Postgres image: `postgres:18-alpine`. pgAdmin: `dpage/pgadmin4:latest`.
