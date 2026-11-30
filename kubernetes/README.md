# Kubernetes Deployment

## 1. Overview

Kubernetes is used to deploy and manage the three-tier CRUD application consisting of:

1. **Frontend:** HTML, CSS, and JavaScript served through Nginx.
2. **Backend:** Node.js and Express.js REST API.
3. **Database:** MySQL 8.0.

The application is deployed on Azure Kubernetes Service (AKS).

Kubernetes manages application containers, replicas, networking, health checks, and persistent database storage.

The project uses Kustomize to organize Kubernetes manifests into a reusable base configuration and environment-specific overlays.

Three environments are maintained:

- DEV
- QE
- PROD

Each environment has its own Kubernetes namespace and environment-specific frontend and backend image tags.

## 2. Kubernetes Directory Structure

All Kubernetes deployment manifests are maintained inside the `kubernetes/` directory.

```text
kubernetes/
│
├── base/
│   │
│   ├── backend/
│   │   ├── deployment.yml
│   │   └── service.yml
│   │
│   ├── frontend/
│   │   ├── deployment.yml
│   │   └── service.yml
│   │
│   ├── database/
│   │   ├── configmap.yml
│   │   ├── pvc.yml
│   │   ├── secret.yml
│   │   ├── service.yml
│   │   └── statefulset.yml
│   │
│   └── kustomization.yaml
│
└── overlays/
    │
    ├── dev/
    │   ├── frontend-service-patch.yml
    │   ├── kustomization.yaml
    │   └── namespace.yml
    │
    ├── qe/
    │   ├── frontend-route.yml
    │   ├── kustomization.yaml
    │   └── namespace.yml
    │
    └── prod/
        ├── frontend-route.yml
        ├── kustomization.yaml
        └── namespace.yml
```

## 3. Kubernetes Architecture

The application follows a three-tier architecture.

```text
                 External Users
                       |
                       v
              Frontend Entry Point
                       |
                       v
               Frontend Service
                       |
                       v
              Frontend Deployment
                 (2 Replicas)
                       |
                       | API Requests
                       v
                Backend Service
                       |
                       v
              Backend Deployment
                 (2 Replicas)
                       |
                       | SQL Queries
                       v
                 MySQL Service
                       |
                       v
               MySQL StatefulSet
                  (1 Replica)
                       |
                       v
              Persistent Storage
```

The frontend handles user interactions, the backend processes application requests, and MySQL stores the application data.

The backend and database are not directly exposed to external users.

## 4. Kustomize Implementation

Kustomize is used to manage common Kubernetes configurations and environment-specific differences.

Instead of maintaining three separate copies of all application manifests, the project uses:

- **Base:** Contains common application resources.
- **Overlays:** Contains environment-specific configurations.

### 4.1 Base Configuration

**Location:** `kubernetes/base/`

The base directory contains reusable Kubernetes manifests for all three application components.

The base configuration includes:

| Component | Kubernetes Resources |
|---|---|
| Frontend | Deployment and Service |
| Backend | Deployment and Service |
| Database | StatefulSet, Service, PVC, Secret and ConfigMap |

The base Kustomization file:

```text
kubernetes/base/kustomization.yaml
```

References all the common Kubernetes resources.

The environment overlays reuse these resources and apply their respective configurations.

### 4.2 Environment Overlays

**Location:** `kubernetes/overlays/`

Each environment has a separate overlay containing:

- Kubernetes namespace definition.
- Environment-specific image tags.
- Environment-specific frontend exposure configuration.
- Additional environment-specific resources where required.

### Environment Configuration

| Configuration | DEV | QE | PROD |
|---|---|---|---|
| Namespace | `crud-dev` | `crud-qe` | `crud-prod` |
| Frontend Replicas | 2 | 2 | 2 |
| Backend Replicas | 2 | 2 | 2 |
| MySQL Replicas | 1 | 1 | 1 |
| Image Tags | DEV-specific | QE-specific | PROD-specific |
| Frontend Exposure | LoadBalancer | Azure ALB Gateway | Azure ALB Gateway |
| Database | Separate deployment | Separate deployment | Separate deployment |

Each environment deploys its own database resources into its respective namespace.

This provides environment isolation and prevents the DEV, QE, and PROD application components from sharing the same MySQL database deployment.

## 5. Kubernetes Namespace Management

Each environment has a dedicated namespace.

| Environment | Namespace | Purpose |
|---|---|---|
| DEV | `crud-dev` | Development and initial testing |
| QE | `crud-qe` | Quality engineering and validation |
| PROD | `crud-prod` | Production deployment |

Namespaces provide logical isolation of Kubernetes resources.

Each environment maintains its own:

- Frontend Deployment and Service.
- Backend Deployment and Service.
- MySQL StatefulSet and Service.
- MySQL ConfigMap.
- MySQL Secret.
- MySQL PersistentVolumeClaim.

The environment-specific `namespace.yml` file defines the namespace and labels.

The Kustomize overlay applies the namespace to the namespaced resources included in its configuration.

## 6. Frontend Kubernetes Deployment

**Location:** `kubernetes/base/frontend/`

The frontend is deployed using a Kubernetes Deployment and Service.

### 6.1 Frontend Deployment

Manifest:

```text
kubernetes/base/frontend/deployment.yml
```

Configuration:

| Property | Value |
|---|---|
| Deployment Name | `frontend` |
| Replicas | 2 |
| Container Port | 80 |
| Image | Azure Container Registry frontend image |
| Image Pull Policy | Always |
| CPU Request | 100m |
| CPU Limit | 300m |
| Memory Request | 64Mi |
| Memory Limit | 256Mi |

The Deployment maintains two frontend replicas to provide basic availability.

### 6.2 Frontend Service

Manifest:

```text
kubernetes/base/frontend/service.yml
```

The base frontend Service uses:

```yaml
type: ClusterIP
```

It exposes port 80 and forwards incoming traffic to the frontend Pods.

The DEV overlay changes the Service type to LoadBalancer, while QE and PROD use HTTPRoute resources with the shared Azure Application Load Balancer Gateway.

## 7. Backend Kubernetes Deployment

**Location:** `kubernetes/base/backend/`

The backend is deployed using a Kubernetes Deployment and ClusterIP Service.

### 7.1 Backend Deployment

Manifest:

```text
kubernetes/base/backend/deployment.yml
```

Configuration:

| Property | Value |
|---|---|
| Deployment Name | `backend` |
| Replicas | 2 |
| Container Port | 5000 |
| CPU Request | 100m |
| CPU Limit | 500m |
| Memory Request | 128Mi |
| Memory Limit | 512Mi |
| Image Pull Policy | Always |

The backend Deployment maintains two replicas to handle incoming application requests.

### 7.2 Environment Variables

The backend requires database connectivity information.

| Variable | Value |
|---|---|
| `PORT` | 5000 |
| `DB_HOST` | mysql |
| `DB_PORT` | 3306 |
| `DB_NAME` | cruddb |
| `DB_USER` | Retrieved from `mysql-secret` |
| `DB_PASSWORD` | Retrieved from `mysql-secret` |

The database username and password are retrieved through Kubernetes Secret references.

### 7.3 Backend Service

Manifest:

```text
kubernetes/base/backend/service.yml
```

The backend Service uses:

```yaml
type: ClusterIP
```

Configuration:

| Property | Value |
|---|---|
| Service Name | `backend` |
| Service Port | 5000 |
| Target Port | 5000 |

The frontend Nginx configuration forwards API requests to:

```text
http://backend:5000
```

Kubernetes DNS resolves the backend Service name and distributes traffic to its available Pods.

## 8. Kubernetes Health Probes

Kubernetes health probes help monitor application containers and determine their operational status.

### Backend Probes

The backend Deployment defines three probes:

| Probe | Configuration | Purpose |
|---|---|---|
| Startup | TCP port 5000 | Checks whether the backend has started |
| Readiness | HTTP `/health` | Checks application and database connectivity |
| Liveness | TCP port 5000 | Checks whether the backend process is responding |

The readiness probe uses the backend `/health` endpoint.

The endpoint executes a database connectivity check before reporting a successful response.

### MySQL Probes

The MySQL StatefulSet also defines three probes.

| Probe | Purpose |
|---|---|
| Startup | Allows MySQL additional time to initialize |
| Readiness | Checks whether MySQL can accept connections |
| Liveness | Detects an unresponsive MySQL process |

These probes use:

```bash
mysqladmin ping
```

Kubernetes uses their results to manage container readiness and health.

## 9. MySQL Kubernetes Deployment

**Location:** `kubernetes/base/database/`

MySQL is deployed using a StatefulSet because it is a stateful application that requires persistent storage.

### 9.1 MySQL StatefulSet

Manifest:

```text
kubernetes/base/database/statefulset.yml
```

Configuration:

| Property | Value |
|---|---|
| StatefulSet Name | `mysql` |
| Replicas | 1 |
| Container Image | `mysql:8.0` |
| Container Port | 3306 |
| Database | `cruddb` |
| Persistent Storage | `mysql-pvc` |

The MySQL StatefulSet maintains one database Pod per environment.

### 9.2 PersistentVolumeClaim

Manifest:

```text
kubernetes/base/database/pvc.yml
```

MySQL uses a PersistentVolumeClaim named:

```text
mysql-pvc
```

Storage configuration:

| Property | Value |
|---|---|
| PVC Name | `mysql-pvc` |
| Requested Storage | 2Gi |
| Access Mode | ReadWriteOnce |

The PersistentVolumeClaim is mounted inside the MySQL container at:

```text
/var/lib/mysql
```

This allows database files to persist beyond the lifecycle of an individual MySQL Pod.

The manifest does not explicitly specify a StorageClass, so volume provisioning uses the cluster's default StorageClass.

### 9.3 MySQL ConfigMap

Manifest:

```text
kubernetes/base/database/configmap.yml
```

The ConfigMap is named:

```text
mysql-init-script
```

It contains the SQL initialization script used to create the `users` table.

The script is mounted inside the MySQL container at:

```text
/docker-entrypoint-initdb.d/init.sql
```

The initialization script runs when MySQL initializes an empty data directory.

### 9.4 MySQL Secret

Manifest:

```text
kubernetes/base/database/secret.yml
```

The Kubernetes Secret is named:

```text
mysql-secret
```

It provides:

- `MYSQL_ROOT_PASSWORD`
- `MYSQL_USER`
- `MYSQL_PASSWORD`

The StatefulSet references these values using `secretKeyRef`.

The current values are demonstration credentials for this learning project. Kubernetes Secret values stored in Base64 format are encoded, not encrypted by Base64 itself.

### 9.5 MySQL Service

Manifest:

```text
kubernetes/base/database/service.yml
```

The MySQL Service uses:

```yaml
clusterIP: None
```

This creates a headless Service.

The Service exposes TCP port 3306 and provides DNS-based discovery for the MySQL StatefulSet Pod.

The backend connects using:

```text
mysql:3306
```

## 10. Environment-Specific Application Exposure

The project uses different frontend exposure methods for DEV, QE, and PROD.

### 10.1 DEV — LoadBalancer Service

The DEV overlay contains:

```text
kubernetes/overlays/dev/frontend-service-patch.yml
```

It patches the frontend Service to use:

```yaml
spec:
  type: LoadBalancer
```

Azure Kubernetes Service provisions an Azure Load Balancer for external frontend access.

The frontend becomes externally reachable through the assigned LoadBalancer IP, subject to the required networking configuration.

This approach is straightforward for development and initial testing.

### 10.2 QE and PROD — Azure Application Load Balancer

QE and PROD use a shared Azure Application Load Balancer and Kubernetes Gateway API resources.

The Azure Application Load Balancer Controller is deployed through Terraform using Helm.

Its managed identity provides the required Azure permissions.

The shared Gateway is defined in:

```text
terraform/gateway.tf
```

The Gateway configuration uses:

```text
shared-qe-prod-gateway
```

It belongs to the namespace:

```text
azure-alb-system
```

The Gateway currently exposes an HTTP listener on port 80.

### HTTPRoute Configuration

QE and PROD use separate HTTPRoute resources.

**QE:**

```text
kubernetes/overlays/qe/frontend-route.yml
```

Hostname:

```text
qe.example.com
```

**PROD:**

```text
kubernetes/overlays/prod/frontend-route.yml
```

Hostname:

```text
app.example.com
```

Both HTTPRoutes reference the shared Gateway:

```yaml
parentRefs:
  - name: shared-qe-prod-gateway
    namespace: azure-alb-system
    sectionName: http
```

Incoming requests are forwarded to the frontend Service on port 80.

The example hostnames require corresponding DNS records pointing to the Azure Application Load Balancer frontend address.

The current Gateway manifest defines HTTP only. HTTPS and TLS listener configuration are separate future enhancements.

## 11. Kustomize Image Management

The frontend and backend images are stored in Azure Container Registry.

Registry:

```text
elitebookacr2026srijan.azurecr.io
```

The Kustomize overlays define environment-specific image tags.

Example tag naming convention:

| Environment | Backend Image | Frontend Image |
|---|---|---|
| DEV | `backend:dev-BUILD_ID` | `frontend:dev-BUILD_ID` |
| QE | `backend:qe-BUILD_ID` | `frontend:qe-BUILD_ID` |
| PROD | `backend:prod-BUILD_ID` | `frontend:prod-BUILD_ID` |

The actual image tags are maintained in the respective overlay's `kustomization.yaml`.

For example:

```yaml
images:
  - name: elitebookacr2026srijan.azurecr.io/backend
    newName: elitebookacr2026srijan.azurecr.io/backend
    newTag: "dev-19"

  - name: elitebookacr2026srijan.azurecr.io/frontend
    newName: elitebookacr2026srijan.azurecr.io/frontend
    newTag: "dev-19"
```

The Azure Pipelines workflow updates only the selected environment overlays after successful image publishing.

This avoids manually editing container image versions inside the base Deployment manifests for each environment.

## 12. Building and Validating Kustomize Overlays

Kustomize can render the complete Kubernetes configuration for an environment.

From the project root, run:

### DEV

```bash
kubectl kustomize kubernetes/overlays/dev
```

### QE

```bash
kubectl kustomize kubernetes/overlays/qe
```

### PROD

```bash
kubectl kustomize kubernetes/overlays/prod
```

These commands render the combined base resources and environment-specific configurations.

They do not deploy resources to the cluster.

### Manual Deployment

For manual testing or deployment, an overlay can be applied using:

```bash
kubectl apply -k kubernetes/overlays/dev
```

For QE:

```bash
kubectl apply -k kubernetes/overlays/qe
```

For PROD:

```bash
kubectl apply -k kubernetes/overlays/prod
```

In the project's GitOps workflow, Argo CD is used to reconcile Kubernetes resources from the configured Git repository and environment path. Manual `kubectl apply` should be reserved for controlled testing rather than used as a competing deployment mechanism.

## 13. Useful Kubernetes Commands

### Check Namespaces

```bash
kubectl get namespaces
```

### Check Resources in DEV

```bash
kubectl get all -n crud-dev
```

### Check Resources in QE

```bash
kubectl get all -n crud-qe
```

### Check Resources in PROD

```bash
kubectl get all -n crud-prod
```

### Check Deployments

```bash
kubectl get deployments -n crud-dev
```

### Check Pods

```bash
kubectl get pods -o wide -n crud-dev
```

### Check Services

```bash
kubectl get services -n crud-dev
```

### Check Database Storage

```bash
kubectl get pvc -n crud-dev
kubectl get pv
```

### Check MySQL StatefulSet

```bash
kubectl get statefulset mysql -n crud-dev
```

### Check Frontend Logs

```bash
kubectl logs deployment/frontend -n crud-dev
```

### Check Backend Logs

```bash
kubectl logs deployment/backend -n crud-dev
```

### Check MySQL Logs

```bash
kubectl logs statefulset/mysql -n crud-dev
```

### Check Azure Gateway Resources

```bash
kubectl get gateway -n azure-alb-system
kubectl get httproute -n crud-qe
kubectl get httproute -n crud-prod
```

### Check Gateway Status

```bash
kubectl describe gateway shared-qe-prod-gateway -n azure-alb-system
```

## 14. Summary

Kubernetes provides the container orchestration layer for the application.

The project uses Deployments for the frontend and backend, and a StatefulSet for MySQL.

Kustomize provides a reusable base configuration and separate environment overlays for DEV, QE, and PROD.

Each environment has its own namespace, application workloads, database resources, and environment-specific image tags.

DEV exposes the frontend through a LoadBalancer Service, whereas QE and PROD use HTTPRoute resources connected to a shared Azure Application Load Balancer Gateway.

Argo CD provides the GitOps deployment mechanism, while AKS manages the running application workloads.c