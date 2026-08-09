<h1 align="center">PostgreSQL on Kubernetes</h1>

<p align="center">
  <strong>Local development scaffold for PostgreSQL 18 + pgAdmin 4 on Kind.</strong>
  <br />
  <em>Zero-config deployment. Persistent data. No build system.</em>
</p>

<p align="center">
  <a href="#quick-start"><img src="https://img.shields.io/badge/Quick%20Start-2196F3?style=for-the-badge" alt="Quick Start" /></a>
  <a href="LICENSE"><img src="https://img.shields.io/badge/License-MIT-green?style=for-the-badge" alt="License" /></a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Kubernetes-326CE5?style=flat&logo=kubernetes&logoColor=white" alt="Kubernetes" />
  <img src="https://img.shields.io/badge/PostgreSQL-4169E1?style=flat&logo=postgresql&logoColor=white" alt="PostgreSQL" />
  <img src="https://img.shields.io/badge/pgAdmin-%23222222?style=flat&logo=pgadmin&logoColor=white" alt="pgAdmin" />
  <img src="https://img.shields.io/badge/Alpine-D70A53?style=flat&logo=alpinelinux&logoColor=white" alt="Alpine" />
  <img src="https://img.shields.io/badge/nginx-%23009639.svg?style=flat&logo=nginx&logoColor=white" alt="nginx" />
</p>

---

## Features

- **PostgreSQL 18** — Alpine image with persistent `hostPath` storage
- **pgAdmin 4** — Web UI exposed via nginx Ingress at `pgadmin.localhost`
- **Ordered deployment** — Mandatory apply sequence prevents `CreateContainerConfigError`
- **Asia/Hong_Kong timezone** — Configured for both Postgres and pgAdmin
- **Data survives restarts** — `data/` directory on host persists across pod cycles

## Quick Start

```bash
# 1. Ensure secrets exist (gitignored — create locally)
# k8s/postgres-secret.yaml: POSTGRES_USER, POSTGRES_PASSWORD
# k8s/pgadmin-secret.yaml: PGADMIN_DEFAULT_EMAIL, PGADMIN_DEFAULT_PASSWORD

# 2. Apply in mandatory order
kubectl apply -f k8s/postgres-statefulset.yaml
kubectl apply -f k8s/postgres-secret.yaml
kubectl apply -f k8s/pgadmin-secret.yaml
kubectl apply -f k8s/pgadmin-deployment.yaml

# 3. Access pgAdmin at http://pgadmin.localhost
```

## Architecture

```mermaid
graph LR
    A["Browser<br/>(pgadmin.localhost)"] --> B["nginx Ingress"]
    B --> C["pgAdmin Service :80"]
    C --> D["pgAdmin Pod<br/>(dpage/pgadmin4)"]
    D -->|"5432"| E["postgres Service<br/>(headless)"]
    E --> F["postgres Pod<br/>(postgres:18-alpine)"]
    F -->|"hostPath"| G["data/<br/>(host mount)"]

    classDef client fill:#F43F5E,stroke:#F43F5E,stroke-width:2px,color:#fff
    classDef gateway fill:#FB8500,stroke:#FB8500,stroke-width:2px,color:#fff
    classDef service fill:#3B82F6,stroke:#3B82F6,stroke-width:2px,color:#fff
    classDef data fill:#10B981,stroke:#10B981,stroke-width:2px,color:#fff

    class A client
    class B gateway
    class C,D service
    class E,F,G data
```

## Commands

| Action | Command |
|--------|---------|
| Deploy | See Quick Start (ordered apply) |
| Tear down | `kubectl delete -f k8s/pgadmin-deployment.yaml -f k8s/pgadmin-secret.yaml -f k8s/postgres-secret.yaml -f k8s/postgres-statefulset.yaml` |
| Restart Postgres | `kubectl rollout restart statefulset/postgres` |
| Port-forward pgAdmin | `kubectl port-forward svc/pgadmin 8080:80` |

## Connectivity

| Service | Address |
|---------|---------|
| Postgres (cluster DNS) | `postgres.default.svc.cluster.local:5432` |
| pgAdmin (web) | `http://pgadmin.localhost` |

Add `127.0.0.1 pgadmin.localhost` to `/etc/hosts` if not already present.

## Configuration

| Parameter | Postgres | pgAdmin |
|-----------|----------|---------|
| Image | `postgres:18-alpine` | `dpage/pgadmin4:latest` |
| Timezone | `Asia/Hong_Kong` | `Asia/Hong_Kong` |
| Memory | 256Mi req / 2048Mi lim | 128Mi req / 512Mi lim |
| CPU | 100m req | — |
| Storage | `hostPath` → `/mnt/workspaces/postgres/data` | — |

## Gotchas

- **Apply order is mandatory** — secrets must exist before pods reference them
- `k8s/*-secret.yaml`, `k8s/*-external-ingress.yaml`, and `data/` are gitignored
- `data/` is a live `hostPath` mount — do not edit while Postgres is running

## License

[MIT](LICENSE) © 2026 Kevin Tsang (Kairosys).

<!-- BEAUTIFIED -->