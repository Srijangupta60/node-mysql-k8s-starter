<img width="1920" height="1280" alt="node-mysql-k8s-cicd-flow" src="https://github.com/user-attachments/assets/70637dc4-ef02-42dd-818a-ea094d0ffff8" />

# Complete Setup and Deployment Guide

This guide explains how to clone, configure, run, and deploy the Node.js and MySQL CRUD application.

The project supports two main deployment approaches:

1. **Local deployment:** Run the complete application using Docker Compose.
2. **Azure deployment:** Provision Azure infrastructure using Terraform, deploy the application to AKS, and use Azure DevOps Pipelines to build and publish application images.

---

## 1. Prerequisites

### 1.1 Local Application Requirements

Install the following tools before running the application locally.

| Tool | Purpose |
|---|---|
| Git | Clone the repository |
| Docker | Build and run application containers |
| Docker Compose | Run frontend, backend, and MySQL together |

On Windows, Docker Desktop with the WSL2 backend is a convenient option.

**Note:** Node.js and MySQL do not need to be installed separately for the Docker Compose deployment. Both run inside containers.

### 1.2 Azure Deployment Requirements

For the Azure deployment, the following tools and access are required.

| Tool / Access | Purpose |
|---|---|
| Azure CLI | Authenticate and interact with Azure |
| Terraform >= 1.5.0 | Provision Azure infrastructure |
| Git | Clone and manage the repository |
| Docker | Build and test application images |
| kubectl | Manage Kubernetes resources |
| Azure subscription | Host the Azure infrastructure |
| Azure DevOps organization | Host the CI/CD pipeline and repository |

The Azure deployment also requires:

- Permission to create Azure resources and the required RBAC role assignments.
- An Azure DevOps self-hosted agent pool.
- An Azure Container Registry service connection.
- Access to the Azure DevOps repository.

The current pipeline expects the agent pool and ACR service connection to be named:

```text
Agent Pool: EliteBook-SelfHosted
ACR Service Connection: acr-elitebook-connection
```

---

## 2. Clone the Repository

Open a terminal and navigate to the directory where you want to store the project.

Clone the GitHub repository:

```bash
git clone https://github.com/Srijangupta60/node-mysql-k8s-starter.git
```

Navigate into the project:

```bash
cd node-mysql-k8s-starter
```

Check the repository contents:

```bash
ls
```

The project structure looks like this:

```text
node-mysql-k8s-starter/
│
├── backend/
├── database/
├── frontend/
├── kubernetes/
├── scripts/
├── terraform/
├── terraform-bootstrap/
│
├── docker-compose.yml
├── azure-pipelines.yml
├── atlantis.yaml
└── README.md
```

You now have the complete application source code and infrastructure configuration.

---

# Part A: Run the Application Locally Using Docker Compose

## 3. Understand the Local Architecture

The application consists of three services:

- Frontend: HTML, CSS, and JavaScript served using Nginx.
- Backend: Node.js and Express.js REST API.
- Database: MySQL 8.0.

Docker Compose creates and connects these three services.

```text
             Browser
                |
                |
          localhost:8080
                |
                v
          Frontend (Nginx)
                |
                | API Requests
                v
          Backend (Node.js)
                |
                | SQL Queries
                v
             MySQL 8.0
```

The frontend is accessible from the host machine. The backend and MySQL communicate through the Docker Compose network.

## 4. Start the Application

Make sure Docker Desktop or the Docker Engine is running.

From the repository root, execute:

```bash
docker compose up --build -d
```

This command performs the following operations:

1. Builds the frontend Docker image.
2. Builds the backend Docker image.
3. Pulls the MySQL 8.0 image if it is not already available.
4. Creates the Docker network.
5. Creates and starts the MySQL container.
6. Waits for MySQL to become healthy.
7. Starts the backend container.
8. Waits for the backend health check.
9. Starts the frontend container.

The `-d` option runs the containers in the background.

## 5. Verify the Containers

Check the running containers:

```bash
docker compose ps
```

The frontend, backend, and MySQL services should be running.

Check the application logs if required:

```bash
docker compose logs
```

To check an individual service:

```bash
docker compose logs frontend
```

```bash
docker compose logs backend
```

```bash
docker compose logs mysql
```

## 6. Access the Application

Open your browser and navigate to:

```text
http://localhost:8080
```

The frontend should now be accessible.

You can use the CRUD functionality to:

- Add users.
- View users.
- Retrieve user information.
- Perform the available application operations.

The backend exposes its health endpoint internally at:

```text
http://localhost:5000/health
```

The Compose configuration uses port 8080 for the frontend. The backend port is not published directly to the host.

## 7. Stop the Application

To stop and remove the application containers and Compose network:

```bash
docker compose down
```

The named MySQL volume is retained, so database data remains available when the application is started again.

To remove the application containers and delete the MySQL data volume as well:

```bash
docker compose down -v
```

**Warning:** The `-v` option deletes the persistent MySQL data created by this Compose deployment.

To start the application again:

```bash
docker compose up --build -d
```

The local Docker Compose deployment is now complete.

---

# Part B: Deploy the Application on Azure AKS

The Azure deployment uses Terraform to provision infrastructure and Azure Kubernetes Service to run the application.

## 8. Understand the Azure Architecture

The main Azure components include:

- Azure Resource Group.
- Azure Virtual Network and subnets.
- Azure Kubernetes Service (AKS).
- Azure Container Registry (ACR).
- Azure DevOps self-hosted agent VM.
- Azure Application Load Balancer Controller.
- Azure Application Load Balancer and Gateway.
- Argo CD.

Terraform manages the infrastructure.

Azure DevOps builds and publishes application images.

Kubernetes manages the application containers, and Argo CD provides the GitOps deployment capability once an application is configured for synchronization.

## 9. Authenticate with Azure

Install the Azure CLI and authenticate:

```bash
az login
```

List the available subscriptions:

```bash
az account list --output table
```

Select the subscription that should be used for this project:

```bash
az account set --subscription "<AZURE_SUBSCRIPTION_ID>"
```

Verify the selected subscription:

```bash
az account show
```

Make sure the account has the necessary permissions to create the infrastructure and RBAC assignments.

## 10. Create the Terraform Remote State Backend

Before initializing the main Terraform configuration, create the Azure Storage Account and Blob Container used for remote state.

This is the responsibility of the `terraform-bootstrap/` directory.

Navigate into it:

```bash
cd terraform-bootstrap
```

Create a local file named `terraform.tfvars`:

```hcl
subscription_id      = "<AZURE_SUBSCRIPTION_ID>"
storage_account_name = "elitebooktfstate2026sj"
```

The Storage Account name above matches the value configured in the main Terraform backend.

If you choose a different globally unique Storage Account name, update `terraform/backend.tf` accordingly before initializing the main configuration.

Initialize Terraform:

```bash
terraform init
```

Validate the configuration:

```bash
terraform validate
```

Review the resources that Terraform will create:

```bash
terraform plan
```

Create the backend resources:

```bash
terraform apply
```

Confirm the operation when prompted.

The bootstrap configuration creates:

- Resource Group: `rg-terraform-state`
- Azure Storage Account: `elitebooktfstate2026sj`
- Blob Container: `tfstate`

It also configures the applicable Azure RBAC permissions.

The local identity running this configuration needs sufficient permissions to create the resources and assign the required roles.

**Important:** Keep the bootstrap Terraform state file safe. The bootstrap configuration itself uses local Terraform state, while the main project uses Azure Blob Storage.

## 11. Configure the Main Terraform Variables

Navigate to the main Terraform directory:

```bash
cd ../terraform
```

Create a local file named `terraform.tfvars`.

Example:

```hcl
subscription_id = "<AZURE_SUBSCRIPTION_ID>"

acr_name = "elitebookacr2026srijan"

agent_ssh_public_key_path = "/absolute/path/to/your/id_rsa.pub"

agent_ssh_source_ip_cidr = "YOUR_PUBLIC_IP/32"
```

Replace the example values with your own configuration.

The required variables are:

| Variable | Description |
|---|---|
| `subscription_id` | Azure subscription ID |
| `acr_name` | Globally unique Azure Container Registry name |
| `agent_ssh_public_key_path` | Absolute path to your SSH public key |
| `agent_ssh_source_ip_cidr` | Your public IP in CIDR notation |

You can generate an SSH key pair if you do not already have one:

```bash
ssh-keygen -t rsa -b 4096
```

Find your public IP address and use it with `/32`:

```bash
curl -4 ifconfig.me
```

For example, if your public IP is `203.0.113.10`, the CIDR value would be:

```text
203.0.113.10/32
```

Keep the private SSH key secure. Only the public key should be supplied to Terraform.

**Important:** The ACR name must remain consistent with the image references used in the pipeline, scripts, and Kubernetes overlays. If you change the registry name, update those references too.

## 12. Initialize the Main Terraform Backend

The main Terraform configuration uses the Azure Storage backend defined in:

```text
terraform/backend.tf
```

Its configuration is:

| Setting | Value |
|---|---|
| Resource Group | `rg-terraform-state` |
| Storage Account | `elitebooktfstate2026sj` |
| Container | `tfstate` |
| State Key | `node-mysql-k8s-starter.tfstate` |
| Authentication | Azure AD |

Initialize Terraform:

```bash
terraform init
```

Terraform connects to Azure Blob Storage and prepares the remote backend.

The identity used for this operation needs `Storage Blob Data Contributor` access to the state container. The bootstrap configuration assigns this permission to the identity that runs it.

If the role assignment was just created, allow some time for Azure RBAC permission changes to propagate before retrying authentication or initialization.

## 13. Validate and Provision Azure Infrastructure

Validate the Terraform configuration:

```bash
terraform validate
```

Review the execution plan:

```bash
terraform plan
```

If the proposed changes are correct, provision the infrastructure:

```bash
terraform apply
```

Terraform provisions the infrastructure defined in the `terraform/` directory, including:

- Azure Resource Group.
- Virtual Network and subnets.
- Azure Container Registry.
- Azure Kubernetes Service.
- Managed identities and role assignments.
- Azure DevOps agent VM infrastructure.
- Azure Application Load Balancer subnet and identity.
- Azure Application Load Balancer Controller.
- Application Load Balancer resource and Gateway.
- Argo CD Helm installation.

Some resources, particularly AKS and the networking components, can take several minutes to provision.

After completion, inspect the Terraform outputs:

```bash
terraform output
```

Useful outputs include:

- AKS cluster name.
- Resource Group name.
- ACR login server.
- Agent VM public IP.
- Agent VM private IP.

## 14. Connect to the AKS Cluster

Authenticate to the cluster using Azure CLI:

```bash
az aks get-credentials \
  --resource-group rg-node-mysql-devops \
  --name aks-elitebook-devops
```

Check the Kubernetes nodes:

```bash
kubectl get nodes
```

The AKS worker node should eventually show the `Ready` status.

Check the namespaces:

```bash
kubectl get namespaces
```

The project uses three application namespaces:

| Environment | Namespace |
|---|---|
| DEV | `crud-dev` |
| QE | `crud-qe` |
| PROD | `crud-prod` |

It also uses separate system namespaces for components such as the Azure Application Load Balancer Controller and Argo CD.

## 15. Verify the Azure Container Registry

Check the ACR resource:

```bash
az acr list --output table
```

Log in to the registry:

```bash
az acr login --name elitebookacr2026srijan
```

Check the repositories:

```bash
az acr repository list \
  --name elitebookacr2026srijan \
  --output table
```

The application images are:

```text
frontend
backend
```

The AKS kubelet identity is assigned the required ACR pull permission by Terraform, allowing Kubernetes to pull application images from the registry.

## 16. Verify the Application Load Balancer and Gateway

The Terraform configuration installs the Azure Application Load Balancer Controller and creates the shared ApplicationLoadBalancer and Gateway resources.

Check the controller:

```bash
kubectl get pods -n azure-alb-system
```

Check the ApplicationLoadBalancer resource:

```bash
kubectl get applicationloadbalancer -n azure-alb-system
```

Check the Gateway:

```bash
kubectl get gateway -n azure-alb-system
```

Inspect the Gateway status:

```bash
kubectl describe gateway shared-qe-prod-gateway \
  -n azure-alb-system
```

The current Gateway configuration provides an HTTP listener on port 80.

QE and PROD use HTTPRoute resources connected to this shared Gateway.

The example hostnames in the manifests are:

```text
qe.example.com
app.example.com
```

For real access through a browser, configure DNS records for your own domain to point to the Azure Application Load Balancer frontend address.

The current configuration is HTTP-only. HTTPS and TLS certificate configuration are not included in this initial setup.

## 17. Verify Argo CD

Terraform installs Argo CD through its Helm configuration.

Check the Argo CD namespace:

```bash
kubectl get pods -n argocd
```

Check the services:

```bash
kubectl get services -n argocd
```

The current Terraform configuration installs Argo CD with a ClusterIP service.

To access the Argo CD UI locally, use port forwarding:

```bash
kubectl port-forward svc/argocd-server 8080:443 -n argocd
```

Then open:

```text
https://localhost:8080
```

Argo CD installation provides the GitOps platform. To make it synchronize this application, an Argo CD Application resource must also be configured with the correct repository URL, branch, and Kubernetes overlay path.

The Helm installation alone does not create that application configuration.

---

# Part C: Build and Deploy Through Azure DevOps

## 18. Configure the Azure DevOps Pipeline

The repository contains the pipeline definition:

```text
azure-pipelines.yml
```

The pipeline builds the frontend and backend Docker images, publishes selected environment tags to ACR, and updates the corresponding Kubernetes overlays.

Before running the pipeline, configure the following in Azure DevOps:

1. Connect the Azure Repos project repository.
2. Create an Azure Container Registry service connection named `acr-elitebook-connection`.
3. Configure the self-hosted agent pool named `EliteBook-SelfHosted`.
4. Ensure the self-hosted agent has Docker installed and is registered and online.
5. Ensure the pipeline identity has permission to use the service connection and push commits to the repository branch.

The Terraform configuration creates the agent VM infrastructure and installs basic utilities, including Docker. Registering the machine as an Azure DevOps agent and configuring the Atlantis service are separate setup tasks.

## 19. Run the Pipeline Manually

The pipeline has no automatic branch trigger:

```yaml
trigger: none
```

It is designed for manual execution.

The pipeline provides three Boolean parameters:

| Parameter | Purpose |
|---|---|
| Deploy DEV | Publish and update DEV images |
| Deploy QE | Publish and update QE images |
| Deploy PROD | Publish and update PROD images |

Open the pipeline in Azure DevOps and select **Run pipeline**.

Choose the required environment parameters.

For example:

- Select only DEV to publish DEV image tags and update the DEV overlay.
- Select only QE to publish QE image tags and update the QE overlay.
- Select DEV and QE to update both environments.
- Select all three to update DEV, QE, and PROD.

At least one environment should be selected.

## 20. Understand the Pipeline Stages

The pipeline executes three main stages.

### Stage 1: Build Docker Images

Builds the frontend and backend images using their respective Dockerfiles.

The images are initially tagged using the Azure DevOps Build ID:

```text
frontend:BUILD_ID
backend:BUILD_ID
```

The images are saved as a Docker archive and published as a pipeline artifact.

### Stage 2: Push Selected Environment Images

Downloads and loads the Docker image archive.

Authenticates to ACR using the configured service connection.

For each selected environment, the pipeline creates environment-specific tags and pushes them to ACR.

Example:

```text
frontend:dev-BUILD_ID
backend:dev-BUILD_ID

frontend:qe-BUILD_ID
backend:qe-BUILD_ID

frontend:prod-BUILD_ID
backend:prod-BUILD_ID
```

Only the selected environment tags are pushed.

### Stage 3: Update Kubernetes Manifests

The pipeline executes the scripts in the `scripts/` directory.

First:

```bash
./scripts/update-k8s-images.sh
```

This updates the image tags in the selected Kustomize overlays.

Next:

```bash
./scripts/commit-and-push-manifests.sh
```

This commits and pushes the changed Kubernetes manifests to the source branch.

The commit uses `[skip ci]` to avoid unintentionally triggering another pipeline run.

The result is that the selected environment's Kubernetes manifests reference the newly published application images.

---

## 21. Deploy the Kubernetes Overlays

The project maintains three Kustomize overlays:

```text
kubernetes/overlays/dev
kubernetes/overlays/qe
kubernetes/overlays/prod
```

Each overlay uses the common Kubernetes base and applies its environment-specific namespace, image tags, and frontend exposure configuration.

Before applying an overlay, render it to verify the generated Kubernetes configuration.

For DEV:

```bash
kubectl kustomize kubernetes/overlays/dev
```

For QE:

```bash
kubectl kustomize kubernetes/overlays/qe
```

For PROD:

```bash
kubectl kustomize kubernetes/overlays/prod
```

For a controlled initial deployment or manual testing, apply the required overlay:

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

In the GitOps workflow, Argo CD should perform this reconciliation after its Application resource is configured with the appropriate repository and overlay path. Avoid using manual `kubectl apply` as a competing deployment mechanism once Argo CD is managing the same resources.

## 22. Verify the Application Deployment

Check the application namespaces:

```bash
kubectl get namespaces
```

Check DEV resources:

```bash
kubectl get all -n crud-dev
```

Check QE resources:

```bash
kubectl get all -n crud-qe
```

Check PROD resources:

```bash
kubectl get all -n crud-prod
```

Check the frontend and backend deployments:

```bash
kubectl get deployments -n crud-dev
```

Check the database StatefulSet:

```bash
kubectl get statefulset -n crud-dev
```

Check persistent storage:

```bash
kubectl get pvc -n crud-dev
```

Check application logs:

```bash
kubectl logs deployment/frontend -n crud-dev
```

```bash
kubectl logs deployment/backend -n crud-dev
```

```bash
kubectl logs statefulset/mysql -n crud-dev
```

Check the DEV frontend Service and its external IP:

```bash
kubectl get service frontend -n crud-dev
```

DEV uses a LoadBalancer Service.

QE and PROD use the shared Azure Application Load Balancer Gateway and their respective HTTPRoute resources.

Check their routing configuration:

```bash
kubectl get httproute -n crud-qe
```

```bash
kubectl get httproute -n crud-prod
```

Once the relevant frontend endpoint and DNS configuration are ready, open the application in a browser.

---

# Part D: Important Operational Notes

## 23. Terraform State Management

The project uses two Terraform configurations for different purposes:

| Directory | Responsibility |
|---|---|
| `terraform-bootstrap/` | Creates Azure Storage resources for remote state |
| `terraform/` | Creates and manages the main Azure infrastructure |

Always create the bootstrap backend before initializing the main Terraform configuration for the first time.

Do not delete the remote state Storage Account while the main Terraform configuration still depends on it.

## 24. Credentials and Configuration

The repository contains demonstration credentials for learning purposes.

For example, the Docker Compose configuration defines its database credentials directly in the Compose file, and the Kubernetes Secret contains demonstration values.

These values should not be reused as real production credentials.

Do not commit any of the following:

- Private SSH keys.
- Azure credentials or client secrets.
- Personal access tokens.
- Terraform state files.
- Real environment-specific `.tfvars` files.

Keep local configuration files and credentials outside version control.

## 25. Azure Cost Considerations

The Azure deployment creates billable resources.

Depending on the resources provisioned and how long they remain running, costs can include:

- AKS worker nodes.
- Azure Container Registry.
- Virtual machines.
- Public IP addresses.
- Load balancing and application networking.
- Storage resources.

Review the Azure pricing for the selected regions and resource SKUs before provisioning.

For a learning environment, avoid leaving unnecessary infrastructure running.

## 26. Destroying the Azure Infrastructure

When you no longer need the Azure environment, destroy the main project infrastructure first.

Navigate to the main Terraform directory:

```bash
cd terraform
```

Review the planned destruction:

```bash
terraform plan -destroy
```

Destroy the main infrastructure:

```bash
terraform destroy
```

Only after the main infrastructure has been destroyed and its remote state is no longer required should you consider removing the Terraform backend resources.

To remove the bootstrap resources, navigate to:

```bash
cd ../terraform-bootstrap
```

Review the destruction plan:

```bash
terraform plan -destroy
```

Then:

```bash
terraform destroy
```

**Warning:** Destroying the bootstrap resources removes the Storage Account and Blob Container that hold the main Terraform state. Do not do this before the main infrastructure has been safely destroyed and the state is no longer needed. Keep a backup of important state information before removing the backend.

---

# Final Deployment Summary

The complete project workflow can be summarized as follows:

```text
                 GitHub / Azure Repos
                          |
                          v
                  Clone Repository
                          |
               +----------+----------+
               |                     |
               v                     v
         Local Deployment       Azure Deployment
               |                     |
               v                     v
         Docker Compose       Terraform Bootstrap
               |                     |
               v                     v
         Frontend + API        Azure Remote State
               |                     |
               v                     v
             MySQL              Main Terraform
                                     |
                                     v
                                Azure Resources
                                     |
                       +-------------+-------------+
                       |                           |
                       v                           v
                      AKS                         ACR
                       |                           |
                       |                     Azure DevOps
                       |                       Pipeline
                       |                           |
                       |                     Build Images
                       |                           |
                       |                     Push Image Tags
                       |                           |
                       |                     Update Overlays
                       |                           |
                       +-------------+-------------+
                                     |
                                     v
                              Kubernetes
                              DEV / QE / PROD
                                     |
                                     v
                                  Argo CD
                              GitOps Sync*
```

`*` Argo CD must have an Application resource configured for the relevant repository and overlay before it can synchronize these application workloads.

The project demonstrates a complete learning path from a locally running Docker Compose application to an Azure-hosted Kubernetes deployment using Terraform, Azure DevOps, ACR, Kustomize, and Argo CD.c