<h1 align="center">PostgreSQL + pgAdmin Stack</h1>
<p align="center">
  <strong>Local development stack running PostgreSQL 18 and pgAdmin 4 on a Kind cluster via plain kubectl manifests.</strong>
  <br />
  <em>Kubernetes · Kind · PostgreSQL 18 · pgAdmin 4 · NGINX Ingress</em>
</p>

<p align="center">
  <a href="#quick-start"><img src="https://img.shields.io/badge/Quick_Start-4CAF50?style=for-the-badge" alt="Quick Start" /></a>
</p>

<p align="center">
  <a href="https://docs.anthropic.com/en/docs/claude-code"><img src="https://img.shields.io/badge/Claude_Code-D97757?style=flat&logo=claude&logoColor=white" alt="Claude Code" /></a>
  <a href="https://github.com/features/copilot"><img src="https://img.shields.io/badge/GitHub_Copilot-000000?style=flat&logo=github&logoColor=white" alt="GitHub Copilot" /></a>
  <a href="https://cursor.sh"><img src="https://img.shields.io/badge/Cursor-000000?style=flat&logo=cursor&logoColor=white" alt="Cursor" /></a>
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Kubernetes-326CE5?style=flat&logo=kubernetes&logoColor=white" alt="Kubernetes" />
  <img src="https://img.shields.io/badge/PostgreSQL-316192?style=flat&logo=postgresql&logoColor=white" alt="PostgreSQL" />
  <img src="https://img.shields.io/badge/Docker-2496ED?style=flat&logo=docker&logoColor=white" alt="Docker" />
  <img src="https://img.shields.io/badge/Nginx-009639?style=flat&logo=nginx&logoColor=white" alt="Nginx" />
</p>

## Features

| Feature | Description |
|---|---|
| Persistent data | Postgres data lives in `./data/` on the host through a `hostPath` mount and survives restarts and teardown. |
| Deterministic apply order | Secrets are applied before the workloads that consume them via `envFrom`, avoiding `CreateContainerConfigError`. |
| Plain manifests | No build system or Dockerfiles — `kubectl apply -f k8s/` is the entire workflow. |
| Local connectivity | Postgres is reachable via in-cluster DNS; pgAdmin runs behind an NGINX Ingress or a port-forward. |
| Bounded resources | CPU and memory requests and limits are set on both the Postgres and pgAdmin workloads. |

## Quick Start

### Prerequisites

| Tool | Version | Notes |
|---|---|---|
| Kind | >= v0.23 | Mounts `./data/` into the node as `/mnt/workspaces/postgres/data` |
| kubectl | >= 1.27 | Pointed at the correct kubeconfig/context |
| NGINX Ingress | — | Already installed on the cluster (`ingressClassName: nginx`) |

### Apply

Apply the manifests in this exact order. Applying out of order causes `CreateContainerConfigError` because the Secrets must exist before pods reference them via `envFrom`.

```bash
kubectl apply -f k8s/postgres-statefulset.yaml    # Service + StatefulSet
kubectl apply -f k8s/postgres-secret.yaml           # POSTGRES_USER/PASSWORD (envFrom ref)
kubectl apply -f k8s/pgadmin-secret.yaml            # PGADMIN_DEFAULT_EMAIL/PASSWORD
kubectl apply -f k8s/pgadmin-deployment.yaml        # Deployment + Ingress (depends on secret)
```

### Validate

```bash
kubectl get secret,svc,endpoints,sts,pods
```

## Usage

### Connect to PostgreSQL

The password is the `POSTGRES_PASSWORD` value stored in the gitignored `k8s/postgres-secret.yaml`.

```bash
psql -h postgres.default.svc.cluster.local -U postgres -W
```

### Access pgAdmin through the Ingress

```bash
echo "127.0.0.1 pgadmin.localhost" | sudo tee -a /etc/hosts
# open http://pgadmin.localhost
```

### Use the port-forward fallback

```bash
kubectl port-forward svc/pgadmin 8080:80
# open http://localhost:8080
```

### Restart Postgres without losing data

```bash
kubectl rollout restart statefulset/postgres
```

## Architecture

```mermaid
%%{init: {
  'theme': 'base',
  'themeVariables': {
    'fontSize': '14px',
    'darkMode': true,
    'lineColor': '#8B949E',
    'textColor': '#E6EDF3'
  }
}}%%
graph LR
    B[Browser<br/>pgAdmin UI] --> I[NGINX Ingress<br/>pgadmin.localhost]
    I --> P[pgAdmin 4<br/>Deployment :80]
    P --> S[postgres.default.svc.cluster.local<br/>Headless Service :5432]
    C[psql / Client] --> S
    S --> D[PostgreSQL 18<br/>StatefulSet :5432]
    D --> V[(Host Volume<br/>./data)]

    classDef client fill:#3B82F6,stroke:#2563EB,color:#fff,stroke-width:2px
    classDef gateway fill:#F59E0B,stroke:#D97706,color:#fff,stroke-width:2px
    classDef service fill:#10B981,stroke:#059669,color:#fff,stroke-width:2px
    classDef data fill:#8B5CF6,stroke:#7C3AED,color:#fff,stroke-width:2px

    class B,C client
    class I gateway
    class P,S,D service
    class V data
```

## Configuration

### Environment Variables

The workloads consume credentials through `envFrom`. The manifests `k8s/*-secret.yaml` are gitignored, so create them locally from scratch — values are never committed.

| Variable | Description | Default |
|---|---|---|
| `POSTGRES_USER` | Postgres superuser created on first start | `postgres` |
| `POSTGRES_PASSWORD` | Password for the Postgres user | — |
| `PGADMIN_DEFAULT_EMAIL` | Email used to sign in to pgAdmin | — |
| `PGADMIN_DEFAULT_PASSWORD` | Password used to sign in to pgAdmin | — |

## Project Structure

```
postgres/
├── k8s/                               # kubectl manifests
│   ├── postgres-statefulset.yaml      # Headless Service + StatefulSet
│   ├── postgres-secret.yaml           # Postgres credentials (gitignored)
│   ├── pgadmin-deployment.yaml        # Deployment + ClusterIP Service + Ingress
│   └── pgadmin-secret.yaml            # pgAdmin credentials (gitignored)
├── data/                              # LIVE Postgres runtime dir (hostPath) — do not edit while the server runs
├── AGENTS.md                          # Workspace conventions
└── .gitignore                         # Ignores k8s/*-secret.yaml and data/
```

## Tech Stack

### Database

| Technology | Purpose |
|---|---|
| PostgreSQL 18 | Primary database (`postgres:18-alpine`) |

### Administration

| Technology | Purpose |
|---|---|
| pgAdmin 4 | Web-based database administration UI (`dpage/pgadmin4:latest`) |

### Infrastructure

| Technology | Purpose |
|---|---|
| Kubernetes | Workload orchestration (StatefulSet, Deployment, Service, Ingress) |
| Kind | Local cluster runtime |
| NGINX Ingress | Cluster ingress for pgAdmin |

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/your-feature`)
3. Commit your changes (`git commit -m 'feat: add your feature'`)
4. Push to the branch (`git push origin feature/your-feature`)
5. Open a Pull Request

## License

Released under the [MIT License](LICENSE) — © 2026 Kairosys.

<!-- BEAUTIFIED -->
