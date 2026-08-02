# PostgreSQL + pgAdmin stack

A minimal **local development scaffold** that runs a PostgreSQL 18 / pgAdmin 4 stack on a Kind cluster.
No build system, no tests — just manifests under [`k8s/`](./k8s/) and live data in [`data/`](./data/).

## Directory layout

```text
postgres/
├── k8s/                   # kubectl manifests (Kind node consumes these)
│   ├── postgres-statefulset.yaml  # Headless Service + StatefulSet
│   ├── pgadmin-deployment.yaml    # Deployment + ClusterIP Service + Ingress
│   └── *-secret.yaml              # PostgreSQL & pgAdmin credentials (gitignored)
├── data/                  # LIVE PG runtime dir — DO NOT EDIT while server runs
└── .gitignore            # Ignores k8s/*-secret.yaml and data/
```

## Prerequisites

| Tool       | Version   | Notes                                                   |
|------------|-----------|---------------------------------------------------------|
| **Kind**   | >= v0.23  | Mount `./data/` into the node as `/mnt/workspaces/postgres/data` |
| **kubectl**| >= 1.27   | Must point at the correct kubeconfig/context            |
| **NGINX Ingress** | —     | Already running on your Kind cluster (`ingressClassName: nginx`) |

## Quickstart

Apply manifests in this exact order. Applying out of order causes `CreateContainerConfigError` because Secrets must exist before pods reference them via `envFrom`.

```bash
kubectl apply -f k8s/postgres-statefulset.yaml     # Service + StatefulSet
kubectl apply -f k8s/postgres-secret.yaml            # POSTGRES_USER/PASSWORD
kubectl apply -f k8s/pgadmin-secret.yaml             # PGADMIN_DEFAULT_EMAIL/PASSWORD
kubectl apply -f k8s/pgadmin-deployment.yaml         # Deployment + Ingress (depends on secret)
```

Validate:
```bash
kubectl get secret,svc,endpoints,sts,pods
```

## Accessing services

### PostgreSQL

```bash
# Kubernetes DNS:
psql -h postgres.default.svc.cluster.local -U postgres -W
```

### pgAdmin

| Method    | Command / URL  | Notes |
|-----------|----------------|-------|
| **Ingress** | http://pgadmin.localhost | Add `127.0.0.1 pgadmin.localhost` to `/etc/hosts` |
| **Port-forward** | `kubectl port-forward svc/pgadmin 8080:80` | Then open http://localhost:8080 |

## Maintenance

```bash
# Logs
kubectl logs statefulset/postgres
kubectl logs deployment/pgadmin

# Restart Postgres (keeps data)
kubectl rollout restart statefulset/postgres

# Tear down (preserves data/ on host)
kubectl delete -f k8s/pgadmin-deployment.yaml -f k8s/pgadmin-secret.yaml -f k8s/postgres-secret.yaml -f k8s/postgres-statefulset.yaml
```
