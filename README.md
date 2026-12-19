# Hello Nginx — Helm Starter Project

A minimal, from-scratch Helm chart that deploys **Nginx** serving a custom HTML page injected via a Kubernetes `ConfigMap`, exposed by a `Service` and an optional `Ingress`.

---

## Project Structure

```text
.
├── Makefile                          # Shortcut commands for local testing & cluster lifecycle
├── README.md                         # Project documentation
├── bin/                              # Packaged Helm chart archives (.tgz) created by `make package`
├── envs/                             # Environment-specific value overrides (-f)
│   ├── values-dev.yaml               # Development overrides (1 replica, DEV banner)
│   └── values-prod.yaml              # Production overrides (3 replicas, NodePort, Ingress)
└── hello-nginx/                      # Helm Chart root directory
    ├── Chart.yaml                    # Chart metadata (name, chart version, appVersion)
    ├── values.yaml                   # Default configuration values
    ├── values.schema.json            # JSON Schema / OpenAPI validation for values.yaml
    └── templates/                    # Go/Helm template files rendered into K8s manifests
        ├── _helpers.tpl              # Reusable label templates (not sent to Kubernetes)
        ├── configmap.yaml            # Custom index.html injected from .Values.page
        ├── deployment.yaml           # Nginx Deployment (with ConfigMap SHA-256 auto-rollout)
        ├── service.yaml              # Kubernetes Service exposing Nginx
        ├── ingress.yaml              # Optional Ingress (enabled via .Values.ingress.enabled)
        └── NOTES.txt                 # Post-install CLI instructions printed by Helm
```

---

## Prerequisites

- **Helm** (v3 or v4) — `helm version`
- **kubectl** — `kubectl version --client`
- *(Optional for live deployment)* Access to a running Kubernetes cluster (`kubectl cluster-info`)

---

## Quick Start (Using `Makefile`)

Run `make help` at any time to list all available targets:

```bash
make help
```

### 1. Validate & Preview Locally (No Cluster Required)

```bash
# Lint the chart for syntax and best-practice issues
make lint

# Render all Kubernetes YAML manifests to stdout
make template

# Render manifests with the optional Ingress resource enabled
make template-ingress

# Validate rendered manifests against the Kubernetes API server OpenAPI schema
make validate-openapi
```

### 2. Deploy to Kubernetes

```bash
# Install (or upgrade) release 'demo' in namespace 'test-helm'
make install

# Check Helm release status and Kubernetes pods/services/configmaps
make status

# Fetch the live HTML page from inside the running Nginx pod
make test-page
```

To view the page in your browser, forward local port `8080` to the Service:

```bash
make port-forward
# Open http://localhost:8080 (override local port with: make port-forward PORT=9090)
```

### 3. Upgrade & Rollback

When you change `page.title` or `page.message`, the `checksum/config` annotation in `deployment.yaml` automatically triggers a zero-downtime Pod rollout:

```bash
# Upgrade with a custom HTML title
make upgrade TITLE="Hello Version 2!"

# Verify the updated page & inspect revision history
make test-page
make history

# Roll back to Revision 1
make rollback REVISION=1
```

### 4. Clean Up

```bash
# Uninstall the Helm release
make uninstall

# Delete the 'test-helm' namespace completely
make clean-ns
```

---

## Multi-Environment Configuration (`envs/`)

Instead of passing long `--set` flags, Helm merges environment files (`-f`) **on top of** `hello-nginx/values.yaml` — so each environment file only needs to specify what changes!

```bash
# Lint both environment files against values.schema.json
make lint ENV=dev
make lint ENV=prod

# Preview rendered YAML differences between dev and prod
make template ENV=dev
make template ENV=prod

# Deploy Dev vs Prod into separate namespaces/releases
make install ENV=dev  RELEASE=hello-dev  NAMESPACE=dev
make install ENV=prod RELEASE=hello-prod NAMESPACE=prod

# Or using raw Helm CLI:
helm upgrade --install hello-prod ./hello-nginx -f ./envs/values-prod.yaml -n prod --create-namespace
```

---

## Packaging & Installing from `.tgz`

Instead of deploying from a source directory (`./hello-nginx`), you can package the chart into a versioned `.tgz` archive for distribution or CI/CD pipelines.

### 1. Build the `.tgz` Archive

```bash
make package
# Outputs: ./bin/hello-nginx-0.1.0.tgz
```

### 2. Inspect & Preview the `.tgz` (Without Extracting)

```bash
# View chart metadata
helm show chart ./bin/hello-nginx-0.1.0.tgz

# Export default values to customize
helm show values ./bin/hello-nginx-0.1.0.tgz > my-values.yaml

# Render Kubernetes manifests directly from the archive
helm template demo ./bin/hello-nginx-0.1.0.tgz
```

### 3. Install Directly from the `.tgz` File

Pass the `.tgz` path anywhere you would normally pass the chart folder:

```bash
# Using Makefile (override CHART variable)
make install CHART=./bin/hello-nginx-0.1.0.tgz

# Or using raw Helm CLI (with optional custom values file)
helm upgrade --install demo ./bin/hello-nginx-0.1.0.tgz \
  --namespace test-helm \
  --create-namespace \
  --wait
```

### 4. Push & Install via an OCI Registry (Production Workflow)

In production teams, packaged `.tgz` charts are pushed to OCI-compliant registries (GitHub `ghcr.io`, Docker Hub, AWS ECR, Harbor):

```bash
# Push packaged archive to an OCI registry
helm push ./bin/hello-nginx-0.1.0.tgz oci://ghcr.io/<your-org>/charts

# Install directly from the registry from anywhere
helm upgrade --install demo oci://ghcr.io/<your-org>/charts/hello-nginx \
  --version 0.1.0 \
  --namespace test-helm \
  --create-namespace
```

---

## Schema & OpenAPI Validation

This project validates configuration at two levels:

1. **Input Values Schema (`hello-nginx/values.schema.json`)**:
   Automatically enforced on `helm lint`, `helm template`, `helm install`, and `helm upgrade`. Catches unknown/misspelled keys (`additionalProperties: false`), invalid types, port/replica bounds, and invalid enum values.
2. **Kubernetes OpenAPI v3 Server Validation (`make validate-openapi`)**:
   Renders all chart templates and validates them against the live Kubernetes API server schema using `kubectl apply --dry-run=server` without creating resources.

---

## Configurable Values (`hello-nginx/values.yaml`)

| Key | Default | Description |
| :--- | :--- | :--- |
| `replicaCount` | `1` | Number of Nginx pod replicas |
| `image.repository` | `nginx` | Container image name |
| `image.tag` | `"1.27.0-alpine"` | Container image tag |
| `image.pullPolicy` | `IfNotPresent` | Kubernetes image pull policy |
| `service.type` | `ClusterIP` | Kubernetes Service type (`ClusterIP`, `NodePort`, `LoadBalancer`) |
| `service.port` | `80` | Service port |
| `ingress.enabled` | `false` | Set to `true` to create an `Ingress` resource |
| `ingress.className` | `""` | Optional IngressClass name (e.g., `nginx`, `traefik`) |
| `ingress.host` | `hello-nginx.local` | Hostname routed by Ingress |
| `ingress.path` | `/` | URL path routed by Ingress |
| `ingress.pathType` | `Prefix` | Kubernetes Ingress path matching type |
| `page.title` | `"Hello from Helm!"` | HTML `<title>` and `<h1>` heading |
| `page.message` | `"Welcome to your first custom Helm chart."` | Paragraph text rendered in `index.html` |

---

## Raw Helm Commands Reference

If you prefer running `helm` directly without `make`:

```bash
# Lint & preview
helm lint ./hello-nginx
helm template demo ./hello-nginx --namespace test-helm

# Install
helm upgrade --install demo ./hello-nginx --namespace test-helm --create-namespace --wait

# Override values via --set or a custom values file (-f)
helm upgrade demo ./hello-nginx -n test-helm --set replicaCount=2 --set page.title="Custom!"

# History & rollback
helm history demo -n test-helm
helm rollback demo 1 -n test-helm --wait

# Uninstall
helm uninstall demo -n test-helm
```
