# PostgreSQL + pgAdmin stack (furseal workspace)

A minimal **local development scaffold** that runs a PostgreSQL 18 / pgAdmin 4 stack inside the **`furseal`** Kubernetes namespace on a Kind cluster.  
No build system, no tests — just manifests under [`k8s/`](./k8s/) and live data in [`data/`](./data/).

## Directory layout

```text
postgres/
├── k8s/                  # kubectl manifests (Kind node consumes these)
│   ├── postgres-statefulset.yaml  Namespace + Headless Service `postgres:5432` + StatefulSet
│   │   (also defines the hostPath mount → /mnt/workspaces/postgres/data)
│   ├── pgadmin-deployment.yaml    Deployment + ClusterIP Service (`pgAdmin`)
│   ├── pgadmin-ingress.yaml       Ingress for pgAdmin — missing by default; see 'Accessing services'
│   └── *-secret.yaml              PostgreSQL & pgAdmin credentials (gitignore'd to avoid credential leaks)
├── data/                  ← LIVE PG runtime dir (PG_VERSION, global/, pg_wal/…)
└── .gitignore             Ignores k8s/*-secret.yaml so secrets never hit VCS
```

⚠️ **Do not edit files in `data/` while the database is running.** Runtime writes to `postmaster.pid`, `global/`, etc. must be quiesced first; otherwise you risk corruption or cluster downtime during your next debug session.

## Prerequisites

| Tool      | Version          | Notes                                                   |
|-----------|------------------|---------------------------------------------------------|
| **Kind**  | >= v0.23         | Mount `./data/` into the cluster node as `/mnt/workspaces/postgres/data` (see `extraMounts` below) <br> **Ingress controller**: NGINX is expected to be installed on your Kind node (nginx-ingress or ingress-nginx); no automated setup here. Verify with: kubectl get pods -n ingress-nginx |
| **kubectl**| >= 1.27          | Used for all actions; must point at the correct kubeconfig/context               |

> 📌 Assumptions: NGINX Ingress is already running on your Kind cluster (`ingressClassName: nginx`), and `data/` has an existing PostgreSQL runtime dir mounted appropriately (e.g., during development or backup restores). For fresh installations, initialize a new data directory first. Also note that only the namespace object inside postgres-statefulset.yaml defines `furseal`; any dependent commands assume it already exists before running other manifests.

## Quickstart: apply in this order 

This sequence is mandatory. Applying out of order leads to cryptic RBAC or missing-env errors because Kubernetes doesn't resolve forward references ahead of time (especially Secrets and ServiceAccounts).

```bash
kubectl config use-context kind-<cluster_name>   # e.g., 'kind-furseal', ensures correct cluster targeting
# 1) Namespace, Headless Service, StatefulSet (no Secrets yet — just object definitions)
kubectl apply -f k8s/postgres-statefulset.yaml    # Must precede Secret + Deployment creation steps below (defines Namespace `furseal`, HeadlessSvc `postgres` → /var/lib/postgresql mount via HostPath); this creates PostgreSQL's network identity before secrets are referenced by envFrom in later manifests. Verify with: kubectl get namespace,fse
kubectl apply -f k8s/postgres-secret.yaml     # Binds to StatefulSet via envFrom (must exist beforehand)

# 2) pgAdmin Deployment (depends on its Secret existing locally first):
kubectl apply -f k8s/pgadmin-deployment.yaml     # Namespace `furseal`, Service + Ingress, and a Deployment named 'pgadmin' using image dpage/pgadmin4:latest — depends on the pgAdmin Secret being applied first via envFrom; otherwise it will fail with CreateContainerConfigError.
kubectl apply -f k8s/pgadmin-secret.yaml

# Optional validation (run after applying):
kubectl get -n furseal namespace,secret,svc,endpoints sts,pods  # Shows Namespace `furseal`, service endpoints for pgAdmin and Postgres HeadlessSvc, secrets matching the StatefulSet name, and all related Pods managed by StatefulSets/Deployments.
```

📌 If you need to isolate a step or script retries safely: Prefix any command with `--dry-run=client -o yaml` against an existing manifest (`kubectl apply -f file.yaml --dry-run=client -oyaml`) — it only fails forward on real errors and is idempotent. The `furseal` namespace must be pre-created either manually or via a dedicated Namespace manifest (the StatefulSet YAML may include this implicitly). If your workflow assumes the namespace already exists, use `--namespace` flags consistently for all apply/dry-run steps to prevent cross-namespace failures during validation/testing sequences involving Ingress class checks against nginx resources. Ensure no stray characters precede `fse:` in any inline expressions or variables used.

## Accessing services

### 🐘 PostgreSQL (internal)
Use Kubernetes DNS resolution:
- **HeadlessSvc**: `postgres.furseal.svc.cluster.local`  
  ⚠️ Note: HostPath is defined for `/mnt/workspaces/postgres/data`, not PVC-bound volumes, so ensure that path is provisioned on the Kind node as an exact match or deployment risks failing at runtime. Mount via securityContext fsGroup override if file permissions cause permission errors during backup/restore workflows; verify `mountPropagation: Bidirectional` only when host-level persistence syncing is intended across Pod restarts.

```bash
# Inside any cluster-resident tool (e.g., kubectl exec into another pod):
psql -h postgres.furseal.svc.cluster.local -U postgres \
      -W   # then paste password from k8s/postgres-secret.yaml
```

### 🖥️ pgAdmin web UI (internal domain)

| Method | Command / URL | Notes |
|---|---|---|
| **Ingress** *(recommended)* | [http://pgadmin.localhost](http://pgadmin.localhost) | Requires Ingress resource (`k8s/pgadmin-ingress.yaml`); assumes `furseal` namespace already defined and NGINX handles class name mapping correctly. Add `127.0.0.1 pgadmin.localhost` to `/etc/hosts`. If unsure, consult the official guide: <https://kubernetes.github.io/ingress-nginx/deploy/>. If you see a 404 despite correct deployment/statefulset setup, check whether an alternative ingress like nginx-proxy or Traefik has taken precedence on port :80 — verify with `kubectl get svc -n kube-system` before assuming NGINX handles traffic. Use `--timeout=seconds` flag during apply to ensure resource initialization waits complete successfully (default is 1m); avoid modifying manifests manually for timeouts unless troubleshooting known failure patterns where default settings fail consistently. |
| **Port-forward** *(fallback)* | `kubectl port-forward svc/pgadmin furseal 8080:80`<br>Then [http://localhost:8080](http://localhost:8080) | No Ingress dependency needed; works even without cluster-wide routing. |

🔁 Always validate both Headless (`clusterIP: None`) and ClusterIP services are running post-`kubectl get`, ensuring containers are `READY`. For external access, confirm ports via `-L 5432` mapping (psql default when omitted) or specify with `-- -h localhost -U postgres` to trigger password prompt securely.

## Maintenance commands

```bash
# Logs
kubectl logs statefulset/postgres -n furseal   # single POD at a time without flags; use `-c` for container name if multi-container pods are introduced later
kubectl logs deployment/pgadmin    -n furseal   # includes Ingress health checks & error traces (e.g., missing secret ref)

# Inspect runtime configuration / PVC-backed data source path inside container:
kubectl exec deploy/pgadmin -n furseal -- env | grep POSTGRES_ && \
kubectl get secret postgres-secret -n furseal -o jsonpath='{.data}'   # exposes keys used by pgAdmin's internal storage metadata lookup (e.g., PGADMIN_DEFAULT_EMAIL); validate values manually or via CI gate before applying changes to live secrets

# Safely delete stack without losing ./data:
kubectl delete namespace furseal                        # removes all objects EXCEPT Kind hostPath mount at /mnt/workspaces/postgres/data (managed externally)
rm -rf k8s/fse-*   # optional cleanup for secret manifests not gitignored; data preserved until explicitly cleared from node-level storage path

# Manual full reset:
kubectl delete namespace furseal && \
  kubectl config unset current-context || true && \
  echo "Kind context cleaned"; rm -i /mnt/workspaces/postgres/data/pg_control  # DANGEROUS — removes cluster metadata for fresh init only after confirming all DBs are backeded up and validated against production parity requirements.

# Restart just PostgreSQL without clearing host path:
kubectl rollout restart statefulset postgres -n furseal   && \
kubectl delete jobs,cronjobs --all -n default   # cleanup side-effects if any (e.g., init-provisioner) left dangling in non-furseal namespaces. This forces a new Pod while retaining PVC data mounted from /mnt/workspaces/postgres/data (hostPath); no external volume snapshots required since live updates persist across restarts until node reset occurs. For full resets, delete namespace or use --force for stuck finalizers — verify pre-cleanup snapshots before proceeding to avoid data loss during state transitions in production scenarios.
```