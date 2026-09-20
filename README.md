<h1 align="center">PostgreSQL on Kubernetes</h1>

<p align="center">
  <strong>Local development scaffold for PostgreSQL 18 + pgAdmin 4 on Kind.</strong>
  <br />
  <em>Alpine with pgvector. Persistent data.</em>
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

# 2. Build and load the custom image (Podman-backed Kind)
podman build -t localhost/postgres-pgvector:18.4-alpine-vector0.8.6 .
podman save --format docker-archive -o /tmp/postgres-pgvector-18.4.tar localhost/postgres-pgvector:18.4-alpine-vector0.8.6
kind load image-archive /tmp/postgres-pgvector-18.4.tar --name mac-studio

# 3. Apply in mandatory order
kubectl apply -f k8s/postgres-statefulset.yaml
kubectl apply -f k8s/postgres-secret.yaml
kubectl apply -f k8s/pgadmin-secret.yaml
kubectl apply -f k8s/pgadmin-deployment.yaml

# 4. Access pgAdmin at http://pgadmin.localhost
```

## Architecture

```mermaid
graph LR
    A["Browser<br/>(pgadmin.localhost)"] --> B["nginx Ingress"]
    B --> C["pgAdmin Service :80"]
    C --> D["pgAdmin Pod<br/>(dpage/pgadmin4)"]
    D -->|"5432"| E["postgres Service<br/>(headless)"]
    E --> F["postgres Pod<br/>(Alpine + pgvector)"]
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
| Image | `localhost/postgres-pgvector:18.4-alpine-vector0.8.6` | `dpage/pgadmin4:latest` |
| Timezone | `Asia/Hong_Kong` | `Asia/Hong_Kong` |
| Memory | 256Mi req / 2048Mi lim | 256Mi req / 512Mi lim |
| CPU | 100m req | — |
| Storage | `hostPath` → `/mnt/workspaces/postgres/data` | — |

## pgvector

The Dockerfile pins the existing PostgreSQL 18.4 Alpine base by digest and builds
pgvector 0.8.6 with LLVM 21 in a separate stage. Only the extension artifacts are
copied into the runtime image. The build context excludes data and secrets.

After rebuilding, load the image into every Kind node before applying the
StatefulSet. The cluster name above is `mac-studio`; adapt it for other clusters.
Use a new image tag for upgrades and update the manifest to match.

Enable pgvector separately in each database that needs it:

```sql
CREATE EXTENSION IF NOT EXISTS vector;
SELECT extversion FROM pg_extension WHERE extname = 'vector';
```

Installing the image alone does not enable the extension in existing databases.
The existing `/var/lib/postgresql` data mount is preserved during rollout.

## Gotchas

- **Apply order is mandatory** — secrets must exist before pods reference them
- `k8s/*-secret.yaml`, `k8s/*-external-ingress.yaml`, and `data/` are gitignored
- `data/` is a live `hostPath` mount — do not edit while Postgres is running

## License

[MIT](LICENSE) © 2026 Kevin Tsang (Kairosys).

<!-- BEAUTIFIED -->
