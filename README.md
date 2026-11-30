# Sample CRUD Application on Azure Kubernetes Service

## Project Overview

This repository demonstrates how to build, containerize, deploy, and operate a simple three-tier CRUD application using a cloud-native DevOps workflow.

The application is a **User Directory**. Users can create, view, update, and delete records containing a name, father's name, address, and pincode. The frontend communicates with a Node.js REST API, and the API stores the records in MySQL.

The same application can run locally with Docker Compose or be deployed to Azure Kubernetes Service (AKS) using infrastructure as code, CI/CD, and GitOps.

### Application components

| Component | Technology | Responsibility |
|---|---|---|
| Frontend | HTML, CSS, JavaScript, Nginx | Displays the User Directory interface and sends API requests |
| Backend | Node.js, Express.js | Exposes REST endpoints and validates CRUD requests |
| Database | MySQL 8.0 | Stores user records |
| Local orchestration | Docker, Docker Compose | Builds and runs the three application services locally |
| Container registry | Azure Container Registry (ACR) | Stores frontend and backend Docker images |
| Kubernetes platform | Azure Kubernetes Service (AKS) | Runs the application workloads |
| Infrastructure as Code | Terraform | Provisions Azure infrastructure and supporting platform components |
| CI/CD | Azure DevOps Pipelines | Builds images, pushes environment-specific tags, and updates Kubernetes manifests |
| Kubernetes configuration | Kubernetes manifests, Kustomize | Defines shared resources and DEV/QE/PROD overlays |
| GitOps | Argo CD | Watches the configured Git repository and synchronizes Kubernetes resources |
| Ingress / traffic routing | Azure Application Gateway for Containers, ALB Controller, Gateway API | Routes external HTTP traffic to QE and PROD applications |
| Terraform PR automation | Atlantis | Runs Terraform plans and approved applies from pull requests |
| Terraform state | Azure Blob Storage | Stores remote Terraform state |

### Main capabilities

- Create, read, update, and delete user records through the web interface.
- Run frontend, backend, and MySQL locally with one Docker Compose command.
- Provision the Azure network, AKS cluster, ACR, agent VM, and supporting resources using Terraform.
- Build frontend and backend Docker images in Azure DevOps.
- Select DEV, QE, PROD, or a combination of environments when manually running the pipeline.
- Publish environment-specific image tags and update only the selected Kustomize overlays.
- Use Argo CD to continuously reconcile each environment with its Git repository path.
- Use a shared Azure Application Gateway for Containers Gateway for QE and PROD, while DEV uses its own Kubernetes LoadBalancer service.
- Use Atlantis to review Terraform plans in pull requests and apply only after approval.

### High-level deployment flow

1. Developers change application code or Kubernetes/Terraform configuration in Git.
2. Azure DevOps builds the frontend and backend images and pushes the selected environment tags to ACR.
3. The pipeline updates the selected environment's Kustomize overlay and commits the manifest change.
4. Argo CD detects the Git change and synchronizes the corresponding environment in AKS.
5. For infrastructure changes, Atlantis runs Terraform plan on a pull request; an authorized reviewer requests apply after reviewing the plan.

### Environments

| Environment | Kubernetes namespace | External access pattern |
|---|---|---|
| DEV | `crud-dev` | Frontend Service uses type `LoadBalancer` |
| QE | `crud-qe` | HTTPRoute through the shared Gateway |
| PROD | `crud-prod` | HTTPRoute through the shared Gateway |

The Gateway examples in this repository use HTTP. HTTPS requires a TLS certificate and an HTTPS listener configuration; it should not be assumed to be enabled automatically.

### Repository contents

- `backend/` — Node.js and Express API.
- `frontend/` — static User Directory UI served by Nginx.
- `database/` — MySQL initialization SQL.
- `kubernetes/` — base manifests and DEV/QE/PROD Kustomize overlays.
- `scripts/` — scripts used by the pipeline to update and commit image tags.
- `terraform/` — main Azure infrastructure configuration.
- `terraform-bootstrap/` — Terraform remote-state storage and supporting RBAC setup.
- `azure-pipelines.yml` — Azure DevOps CI pipeline.
- `atlantis.yaml` — Atlantis Terraform project definition.
- `docker-compose.yml` — local application deployment.

### Important note about example names

Names such as `sample-crud-platform`, `Sample-SelfHosted`, `sample-acr-connection`, and the sample Azure resource names in this README are illustrative examples, not credentials or existing resources. When following the Azure sections, replace them with names from your own subscription and make sure values match the corresponding Terraform variables, pipeline variables, Azure DevOps agent pool, and service connection. Never publish personal names, subscription IDs, PATs, private keys, or other secrets in the README.

---

# Architecture Diagrams

## Overall Architecture and CI/CD Flow
<img width="1920" height="1280" alt="node-mysql-k8s-cicd-flow" src="https://github.com/user-attachments/assets/70637dc4-ef02-42dd-818a-ea094d0ffff8" />

# DEV Environment - SVC Type -> Load Balancer
<img width="1915" height="971" alt="image" src="https://github.com/user-attachments/assets/d6fcccf8-9508-44a8-b078-743dcbbbfb44" />

# QE Environment SHARED ALB-> QE & PROD 
<img width="1917" height="968" alt="image" src="https://github.com/user-attachments/assets/1bf239fc-fe0d-43da-960c-b21d9a0546dc" />

# PROD Environment SHARED ALB-> QE & PROD
<img width="1915" height="981" alt="image" src="https://github.com/user-attachments/assets/186ffeab-081b-4e07-82b2-dc5ce5c0050d" />

# ARGO CD Dash Board
<img width="1918" height="964" alt="image" src="https://github.com/user-attachments/assets/e2bccea0-06e7-47a1-85ec-dbe4bec665b9" />

# Atlantis Dashboard With Lock Id and AZURE Web Hooks on pr for Atlantis Plan/Apply
<img width="1812" height="931" alt="image" src="https://github.com/user-attachments/assets/333b8e20-179f-4043-8a94-de21493581f3" />
<img width="1353" height="156" alt="webhooks for atlantis" src="https://github.com/user-attachments/assets/124d562e-ea47-4dd1-9107-7f5505ec5b87" />
<img width="1907" height="681" alt="image" src="https://github.com/user-attachments/assets/d02e4759-b6c0-48a6-94c4-f96f3aaeb2b0" />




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

The sample values below are used throughout this generic README. Before running the pipeline, update the matching values in `azure-pipelines.yml` (`pool.name`, `acrServiceConnection`, and `acrLoginServer`) so they match the agent pool, service connection, and ACR created in your Azure DevOps project:

```text
Agent Pool: SampleProject-SelfHosted
ACR Service Connection: acr-sample-connection
```

---

## 2. Clone the Repository

Open a terminal and navigate to the directory where you want to store the project.

Clone the GitHub repository:

```bash
git clone https://github.com/<GITHUB_OWNER>/<REPOSITORY>.git
```

Navigate into the project:

```bash
cd sample-crud-platform
```

Check the repository contents:

```bash
ls
```

The project structure looks like this:

```text
sample-crud-platform/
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

### 9.1 Register the Azure resource providers

The Application Gateway for Containers / Azure ALB integration uses additional Azure resource providers. Register them before running the main Terraform deployment:

```bash
az provider register --namespace Microsoft.NetworkFunction
az provider register --namespace Microsoft.ServiceNetworking
```

Check their registration state:

```bash
az provider show --namespace Microsoft.NetworkFunction --query registrationState --output tsv
az provider show --namespace Microsoft.ServiceNetworking --query registrationState --output tsv
```

Wait until both return `Registered`. If they show `Registering`, wait and check again.

The subscription must also have the normal AKS and networking providers available. Terraform/Azure may register other providers as required, but the two providers above are the additional ALB-related registrations used by this project.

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
storage_account_name = "sampletfstate2026sj"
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

- Resource Group: `rg-sample-tfstate`
- Azure Storage Account: `sampletfstate2026sj`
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

acr_name = "sampleacr2026srijan"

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
| Resource Group | `rg-sample-tfstate` |
| Storage Account | `sampletfstate2026sj` |
| Container | `tfstate` |
| State Key | `sample-crud-platform.tfstate` |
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
  --resource-group rg-sample-platform \
  --name aks-sample-devops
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
az acr login --name sampleacr2026srijan
```

Check the repositories:

```bash
az acr repository list \
  --name sampleacr2026srijan \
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

### 17.1 Configure Argo CD to watch the Azure Repos repository

The CI pipeline updates the Kubernetes overlays in Azure Repos. Therefore, Argo CD must watch the Azure Repos repository that receives those commits, not a separate GitHub copy that is not automatically synchronized.

For this project, the Azure Repos URL is:

```text
https://dev.azure.com/<AZDO_ORGANIZATION>/<AZDO_PROJECT>/_git/<AZDO_REPOSITORY>
```

For your own Azure DevOps organization, project, and repository, replace this URL with the URL shown under **Repos → Files → Clone**.

First, install the Argo CD CLI on your workstation. Use the official installation instructions for your operating system: https://argo-cd.readthedocs.io/en/stable/cli_installation/

Keep the port-forward running in one terminal:

```bash
kubectl port-forward svc/argocd-server 8080:443 -n argocd
```

In a second terminal, retrieve the initial administrator password:

```bash
ARGOCD_PASSWORD=$(kubectl -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 --decode)
echo "$ARGOCD_PASSWORD"
```

Log in to Argo CD:

```bash
argocd login localhost:8080 --username admin --password "$ARGOCD_PASSWORD" --insecure
```

The `--insecure` option is for this local port-forward to the chart's default TLS endpoint. Do not expose the initial admin password or commit it to Git. Change the initial password after first login:

```bash
argocd account update-password
```

#### Add the private Azure Repos repository

Create a dedicated Azure DevOps PAT with **Code: Read** permission for the repository. Do not reuse the Atlantis PAT unless you intentionally want to share credentials.

Read the token without echoing it:

```bash
read -rsp "Azure Repos read-only PAT: " AZDO_REPO_PAT
echo
```

Register the repository:

```bash
argocd repo add \
  https://dev.azure.com/<AZDO_ORGANIZATION>/<AZDO_PROJECT>/_git/<AZDO_REPOSITORY> \
  --username "<AZURE_DEVOPS_USERNAME>" \
  --password "$AZDO_REPO_PAT"
```

Clear the shell variable after registration:

```bash
unset AZDO_REPO_PAT
argocd repo list
```

The repository should show as successful. If it is private and connection fails, verify the PAT has Code Read permission and that the URL is copied exactly from Azure Repos.

#### Create one Argo CD Application per environment

Create three Applications so each environment tracks only its own overlay. Run these commands from the repository root or any directory; the paths are paths inside the Git repository.

DEV:

```bash
argocd app create crud-dev \
  --repo https://dev.azure.com/<AZDO_ORGANIZATION>/<AZDO_PROJECT>/_git/<AZDO_REPOSITORY> \
  --path kubernetes/overlays/dev \
  --revision main \
  --dest-server https://kubernetes.default.svc \
  --dest-namespace crud-dev \
  --sync-policy automated \
  --auto-prune \
  --self-heal
```

QE:

```bash
argocd app create crud-qe \
  --repo https://dev.azure.com/<AZDO_ORGANIZATION>/<AZDO_PROJECT>/_git/<AZDO_REPOSITORY> \
  --path kubernetes/overlays/qe \
  --revision main \
  --dest-server https://kubernetes.default.svc \
  --dest-namespace crud-qe \
  --sync-policy automated \
  --auto-prune \
  --self-heal
```

PROD:

```bash
argocd app create crud-prod \
  --repo https://dev.azure.com/<AZDO_ORGANIZATION>/<AZDO_PROJECT>/_git/<AZDO_REPOSITORY> \
  --path kubernetes/overlays/prod \
  --revision main \
  --dest-server https://kubernetes.default.svc \
  --dest-namespace crud-prod \
  --sync-policy automated \
  --auto-prune \
  --self-heal
```

These commands configure automatic synchronization. If you prefer to review every change before deployment, omit `--sync-policy automated`, `--auto-prune`, and `--self-heal`, then use `argocd app sync <APP_NAME>` when you approve a deployment.

Verify the Applications:

```bash
argocd app list
argocd app get crud-dev
argocd app get crud-qe
argocd app get crud-prod
```

If an Application is OutOfSync, inspect its diff before syncing:

```bash
argocd app diff crud-dev
argocd app sync crud-dev
```

Repeat for QE or PROD when appropriate.

**Important:** These Application creation commands are an explicit setup step. Terraform installs Argo CD but does not create these three Applications. The example uses the `main` branch and the Azure Repos URL for this project; change both if your repository uses a different branch or location.

---

# Part C: Build and Deploy Through Azure DevOps

## 18. Configure the Azure DevOps Pipeline

The repository contains the pipeline definition:

```text
azure-pipelines.yml
```

The pipeline builds the frontend and backend Docker images, publishes selected environment tags to ACR, and updates the corresponding Kubernetes overlays.

Before running the pipeline, complete the following setup. The Terraform configuration creates the VM infrastructure and installs Docker, Git, curl, and jq. It does **not** register the VM as an Azure Pipelines agent.

### 18.1 Create or import the Azure Repos repository

This project uses Azure Repos for the pipeline and Atlantis pull-request workflow. The public GitHub repository is the source/documentation copy; Azure Pipelines commits image-tag updates to the Azure Repos repository used by the pipeline.

In Azure DevOps:

1. Create an organization and a project if you do not already have them.
2. Open **Repos → Files**.
3. If the repository does not exist, use **Import repository** and import:
   `https://github.com/<GITHUB_OWNER>/<REPOSITORY>.git`
4. Confirm that the imported repository contains `azure-pipelines.yml`, `atlantis.yaml`, `terraform/`, `terraform-bootstrap/`, `kubernetes/`, and `scripts/`.
5. Use the Azure Repos clone URL shown by **Clone**.

For the original project, the Azure DevOps repository URL is:

```text
https://dev.azure.com/<AZDO_ORGANIZATION>/<AZDO_PROJECT>/_git/<AZDO_REPOSITORY>
```

If you import the GitHub repository into a new Azure DevOps project, substitute your own URL in the Argo CD and Atlantis configuration sections.

### 18.2 Create the self-hosted agent pool

1. In Azure DevOps, open **Organization settings → Agent pools**.
2. Select **Add pool**.
3. Choose **Self-hosted**.
4. Name the pool exactly `SampleProject-SelfHosted`, because that name is referenced in `azure-pipelines.yml`.
5. Open the pool's **Security** settings and ensure the project Build Service identity is allowed to use the pool.

### 18.3 Connect to the VM created by Terraform

From the repository root, retrieve the public IP:

```bash
cd terraform
terraform output -raw agent_south_vm_public_ip
```

Connect using the private key matching the public key supplied in `agent_ssh_public_key_path`:

```bash
ssh -i <PATH_TO_PRIVATE_KEY> azureagent@<AGENT_VM_PUBLIC_IP>
```

The VM uses Ubuntu 22.04 and the Linux username `azureagent`.

Check the tools installed by Terraform cloud-init:

```bash
docker --version
git --version
curl --version
jq --version
sudo systemctl status docker
```

Ensure the VM user can run Docker without sudo. The Terraform cloud-init adds `azureagent` to the Docker group; log out and reconnect after first provisioning so the new group membership is applied:

```bash
sudo usermod -aG docker azureagent
```

Install `kubectl`, which is required by the image-update script to run `kubectl kustomize`:

```bash
KUBECTL_VERSION=$(curl -L -s https://dl.k8s.io/release/stable.txt)
curl -LO "https://dl.k8s.io/release/${KUBECTL_VERSION}/bin/linux/amd64/kubectl"
sudo install -o root -g root -m 0755 kubectl /usr/local/bin/kubectl
rm kubectl
kubectl version --client
```

### 18.4 Download and configure the Azure Pipelines agent

1. In Azure DevOps, open **Organization settings → Agent pools → SampleProject-SelfHosted**.
2. Select **New agent**, choose **Linux**, and copy the download URL for the current agent package shown by Azure DevOps. Do not reuse an old version-specific URL from another installation.
3. On the VM, create an agent directory and download/extract the package. Replace the URL with the one copied from Azure DevOps:

```bash
mkdir -p ~/myagent
cd ~/myagent
curl -fL "<AZURE_DEVOPS_AGENT_PACKAGE_URL>" -o agent.tar.gz
tar zxvf agent.tar.gz
```

4. Configure the agent interactively:

```bash
./config.sh
```

When prompted:
- Server URL: `https://dev.azure.com/<YOUR_ORGANIZATION>`
- Authentication type: `PAT`
- Personal access token: use a dedicated PAT with **Agent Pools: Read & manage** scope
- Agent pool: `SampleProject-SelfHosted`
- Agent name: for example, `vm-sample-agent-south`
- Work folder: accept the default `_work`, unless you have a reason to change it
- Run as service: choose the service installation option if prompted, or install it in the next step

5. Install and start the agent service:

```bash
sudo ./svc.sh install azureagent
sudo ./svc.sh start
sudo ./svc.sh status
```

6. Return to **Organization settings → Agent pools → SampleProject-SelfHosted → Agents**. The VM should appear as **Online**.

The agent registration PAT is different from the Atlantis PAT. Store it securely and revoke it when it is no longer needed. Do not commit it to Git.

### 18.5 Create the ACR Docker Registry service connection

The pipeline uses the Docker@2 task with the service connection name `acr-sample-connection`. It must be a **Docker Registry** service connection, not an arbitrary Azure subscription connection.

1. In the Azure DevOps project, open **Project settings → Service connections**.
2. Select **New service connection → Docker Registry**.
3. Choose **Azure Container Registry** as the registry type.
4. Select the Azure subscription and the registry created by Terraform.
5. Use service-principal authentication if prompted.
6. Name the connection exactly `acr-sample-connection`.
7. Save it and grant the pipeline permission to use it.

The service principal behind this connection needs `AcrPush` permission on the registry. If the wizard does not grant it automatically, retrieve the ACR resource ID and assign the role to the service principal object ID:

```bash
az acr show --name sampleacr2026srijan --query id --output tsv
```

Then, using the service principal object ID shown in the service connection details:

```bash
az role assignment create \
  --assignee-object-id "<SERVICE_PRINCIPAL_OBJECT_ID>" \
  --assignee-principal-type ServicePrincipal \
  --role AcrPush \
  --scope "<ACR_RESOURCE_ID>"
```

The Terraform-created VM managed identity also receives `AcrPush`, but the pipeline's Docker@2 login uses the service connection configured above. These are separate identities.

### 18.6 Create the pipeline from the YAML file

1. Open **Pipelines → New pipeline**.
2. Select **Azure Repos Git** and choose the repository.
3. Select **Existing Azure Pipelines YAML file**.
4. Choose `/azure-pipelines.yml`.
5. Save the pipeline and verify its pool and service connection references.
6. Grant the pipeline Build Service identity permission to contribute to the repository if the pipeline is expected to commit the updated overlay files.

The pipeline pushes the manifest commit back to the same Azure Repos source branch. If branch policies prohibit direct pushes, adjust the policy or change the script/workflow to create a pull request instead.

The pipeline uses these exact names, so if you choose different names, update `azure-pipelines.yml` before running it:
- Agent pool: `SampleProject-SelfHosted`
- Docker Registry service connection: `acr-sample-connection`

The VM's managed identity and the ACR service connection serve different purposes. The VM identity is used for Azure resource access by workloads running on the VM; the Docker@2 task authenticates using the configured service connection.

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

This commits and pushes the changed Kubernetes manifests to the source branch. In an Azure Pipelines run, the checked-out repository's `origin` remote points to the Azure Repos repository, so this commit is pushed to Azure Repos, not automatically to the separate GitHub remote.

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

# Part E: Atlantis - Terraform Pull Request Automation

## 27. What Atlantis Does in This Project

Atlantis automates Terraform plan and apply operations through Azure Repos pull requests. It runs on the South India VM that is also used as the Azure Pipelines self-hosted agent.

The Terraform configuration creates the VM and its system-assigned managed identity. It does **not** install or configure the Azure Pipelines agent or Atlantis; those are separate manual setup steps documented below.

The workflow is:

1. A developer creates a feature branch and changes Terraform files.
2. The branch is pushed to Azure Repos and a pull request is created.
3. Azure DevOps sends the pull-request event to Atlantis through a Service Hook.
4. Atlantis checks out the pull request and automatically runs Terraform plan for the project configured in the repository's `atlantis.yaml`.
5. Atlantis posts the plan result in the pull request.
6. A reviewer checks the proposed changes.
7. An authorized user comments `atlantis apply` only after the plan is approved.
8. Atlantis applies the saved plan and reports the result.

Atlantis does not replace Terraform. It runs Terraform commands in response to pull-request events.

## 28. Versions and Project Configuration

The repository's `atlantis.yaml` currently defines:

```yaml
version: 3

projects:
  - name: sample-platform-infrastructure
    dir: terraform
    workspace: default
    terraform_version: v1.17.0
```

This means Atlantis manages the main Terraform configuration in `terraform/`, uses the `default` workspace, and selects Terraform `v1.17.0`.

The bootstrap configuration in `terraform-bootstrap/` is deliberately not listed as an Atlantis project. Run bootstrap changes separately using an authorized Azure identity. Do not assume Atlantis will plan or apply changes in that directory.

The example below pins Atlantis to `v0.50.0`. Pin a specific release rather than using the floating `latest` tag. Atlantis Docker images no longer bundle Terraform; `ATLANTIS_DEFAULT_TF_VERSION` is set so Atlantis downloads the version required by the project.

Useful official references:
- Atlantis releases: https://github.com/runatlantis/atlantis/releases
- Atlantis deployment: https://www.runatlantis.io/docs/deployment
- Azure DevOps webhook setup: https://www.runatlantis.io/docs/configuring-webhooks
- Atlantis server configuration: https://www.runatlantis.io/docs/server-configuration
- Atlantis Azure DevOps token scopes: https://www.runatlantis.io/docs/access-credentials

## 29. Configure Azure RBAC for the Atlantis VM Identity

Atlantis must be able to:
- Read and write the Terraform state blob.
- Manage resources in the main project resource group.
- Create the role assignments required by the main Terraform configuration in the relevant resource groups.

The VM has a system-assigned managed identity. Retrieve its principal ID and the AKS-managed resource group name from a machine authenticated to the correct subscription:

```bash
az login
az account set --subscription "<AZURE_SUBSCRIPTION_ID>"

ATLANTIS_PRINCIPAL_ID=$(az vm show \
  --resource-group rg-sample-platform \
  --name vm-sample-agent-south \
  --query identity.principalId \
  --output tsv)

AKS_NODE_RESOURCE_GROUP=$(az aks show \
  --resource-group rg-sample-platform \
  --name aks-sample-devops \
  --query nodeResourceGroup \
  --output tsv)

echo "$ATLANTIS_PRINCIPAL_ID"
echo "$AKS_NODE_RESOURCE_GROUP"
```

Do not guess the AKS-managed resource group name. Query it from the AKS resource as shown above.

Open `terraform-bootstrap/terraform.tfvars`. Preserve the existing `subscription_id` and `storage_account_name` values and add:

```hcl
atlantis_vm_principal_id              = "<ATLANTIS_PRINCIPAL_ID>"
atlantis_project_resource_group_name  = "rg-sample-platform"
atlantis_aks_node_resource_group_name = "<AKS_NODE_RESOURCE_GROUP>"
```

Replace both placeholders with the values returned by Azure CLI.

Run the bootstrap configuration again from the repository root:

```bash
cd terraform-bootstrap
terraform init
terraform validate
terraform plan
terraform apply
```

Review the plan before applying. The current `terraform-bootstrap/rbac.tf` assigns the Atlantis VM identity:

| Scope | Role | Purpose |
|---|---|---|
| Terraform state Blob Container | Storage Blob Data Contributor | Read/write the main Terraform state |
| Main project Resource Group | Contributor | Manage project infrastructure |
| Main project Resource Group | Role Based Access Control Administrator | Create required role assignments |
| AKS-managed Resource Group | Role Based Access Control Administrator | Manage required AKS-related role assignments |

These are powerful permissions. They are included because the Terraform project creates resources and role assignments. Use a dedicated VM identity and do not grant these permissions to an unrelated account.

Allow Azure RBAC time to propagate before testing Atlantis.

## 30. Connect to the Atlantis VM and Verify Managed Identity

Retrieve the VM public IP from the main Terraform outputs:

```bash
cd terraform
terraform output -raw agent_south_vm_public_ip
```

Connect from the workstation whose public IP is allowed by the VM Network Security Group:

```bash
ssh -i <PATH_TO_PRIVATE_KEY> azureagent@<VM_PUBLIC_IP>
```

The VM runs Ubuntu 22.04 and uses the `azureagent` account.

Verify that the VM managed identity can authenticate:

```bash
az login --identity
az account show
```

If Azure CLI is not installed on the VM and you want to perform this check there, install Azure CLI using Microsoft's Ubuntu instructions first. The Atlantis container itself uses the Azure managed identity for the AzureRM provider and Blob backend; do not put an Azure client secret in the Atlantis environment file.

## 31. Create a DNS Name and TLS Certificate

Azure DevOps Service Hooks require HTTPS when Basic Authentication is configured. Use a DNS name that resolves to the VM public IP; do not use a raw IP address for a publicly trusted certificate.

1. Create an `A` record such as `atlantis.example.com` pointing to the VM public IP.
2. Wait until DNS resolves to that public IP.
3. The VM Terraform Network Security Group already allows inbound TCP 80 for certificate validation and TCP 4141 for Atlantis.
4. Install Certbot on the VM and request a certificate:

```bash
sudo apt-get update
sudo apt-get install -y certbot
sudo certbot certonly --standalone -d atlantis.example.com
```

Replace `atlantis.example.com` with your own DNS name. Certbot's standalone challenge needs port 80 to be reachable and free while validation runs.

Create the Atlantis directories:

```bash
mkdir -p /home/azureagent/atlantis/data
mkdir -p /home/azureagent/atlantis/certs
mkdir -p /home/azureagent/atlantis/ssh
chmod 700 /home/azureagent/atlantis
```

Copy the certificate and private key:

```bash
sudo cp /etc/letsencrypt/live/atlantis.example.com/fullchain.pem /home/azureagent/atlantis/certs/fullchain.pem
sudo cp /etc/letsencrypt/live/atlantis.example.com/privkey.pem /home/azureagent/atlantis/certs/privkey.pem
```

Replace the DNS name in the paths with your actual certificate directory name. The certificate must be readable by the Atlantis container. The next section shows how to identify the container UID/GID so you can grant read access without making the private key world-readable.

## 32. Prepare the SSH Public Key Required by Terraform

The main Terraform configuration uses `file(pathexpand(var.agent_ssh_public_key_path))` to read the SSH public key when it creates the agent VM.

Atlantis therefore needs access to the **public** key file at plan/apply time. Copy the same public key that was used for the Terraform deployment:

```bash
cp <PATH_TO_PUBLIC_KEY> /home/azureagent/atlantis/ssh/sample-agent.pub
```

Do not copy the matching private key into the Atlantis container and do not commit either key to Git.

The path visible inside the container will be:

```text
/home/atlantis/ssh/sample-agent.pub
```

## 33. Create the Azure DevOps PAT for Atlantis

Use a dedicated Azure DevOps account for Atlantis if possible. The pull-request comments and status updates will be made using this account.

In Azure DevOps, open **User settings → Personal access tokens → New Token**. Select the organization and set a reasonable expiry. The minimum scopes documented by Atlantis for Azure DevOps are:

- Code: Read & Write
- Code: Status
- Member Entitlement Management: Read

Create the token and copy it immediately. Store it securely. Do not put it in Git, Terraform files, screenshots, or this README.

This PAT is different from:
- The Azure Pipelines agent-registration PAT.
- The Argo CD read-only repository PAT.
- The ACR Docker Registry service connection credential.

## 34. Configure the Atlantis Environment File

Create the environment file on the VM:

```bash
nano /home/azureagent/atlantis/.env
```

Use this template and replace every placeholder:

```dotenv
# Azure DevOps API identity used by Atlantis
ATLANTIS_AZUREDEVOPS_USER=<AZURE_DEVOPS_USERNAME_OR_EMAIL>
ATLANTIS_AZUREDEVOPS_TOKEN=<ATLANTIS_AZURE_DEVOPS_PAT>
ATLANTIS_AZUREDEVOPS_HOSTNAME=dev.azure.com

# Azure DevOps Service Hook Basic Authentication
ATLANTIS_AZUREDEVOPS_WEBHOOK_USER=<WEBHOOK_BASIC_AUTH_USERNAME>
ATLANTIS_AZUREDEVOPS_WEBHOOK_PASSWORD=<LONG_RANDOM_WEBHOOK_PASSWORD>

# Only accept events for this Azure Repos repository
ATLANTIS_REPO_ALLOWLIST=dev.azure.com/<AZDO_ORGANIZATION>/SampleProject/sample-crud-platform

# Atlantis listener and externally reachable URL
ATLANTIS_PORT=4141
ATLANTIS_ATLANTIS_URL=https://atlantis.example.com:4141

# Terraform version required by atlantis.yaml
ATLANTIS_DEFAULT_TF_VERSION=v1.17.0

# TLS files mounted inside the container
ATLANTIS_SSL_CERT_FILE=/etc/atlantis/certs/fullchain.pem
ATLANTIS_SSL_KEY_FILE=/etc/atlantis/certs/privkey.pem

# Protect the Atlantis web UI
ATLANTIS_WEB_BASIC_AUTH=true
ATLANTIS_WEB_USERNAME=atlantis-admin
ATLANTIS_WEB_PASSWORD=<LONG_RANDOM_UI_PASSWORD>

# AzureRM provider and Azure Blob backend use the VM managed identity
ARM_USE_MSI=true
ARM_USE_CLI=false
ARM_USE_AZUREAD=true
ARM_SUBSCRIPTION_ID=<AZURE_SUBSCRIPTION_ID>

# Required Terraform input variables
TF_VAR_subscription_id=<AZURE_SUBSCRIPTION_ID>
TF_VAR_acr_name=sampleacr2026srijan
TF_VAR_agent_ssh_public_key_path=/home/atlantis/ssh/sample-agent.pub
TF_VAR_agent_ssh_source_ip_cidr=<TRUSTED_ADMIN_PUBLIC_IP>/32
```

For a different Azure DevOps organization/project/repository, update `ATLANTIS_REPO_ALLOWLIST` to the repository's full hostname/organization/project/repository path. The Azure DevOps username and PAT must belong to an identity that can access the repository.

The `TF_VAR_agent_ssh_source_ip_cidr` value is the trusted administrator's public IP in CIDR notation, because the Terraform NSG rule controls who can SSH to the VM. It is not the Atlantis VM's private IP. If the administrator's public IP changes, update this value before a Terraform plan/apply that changes the NSG.

The Terraform backend uses Azure AD authentication, and the AzureRM provider uses the VM managed identity. The VM identity must have the RBAC permissions configured in Section 29.

Protect the file:

```bash
chmod 600 /home/azureagent/atlantis/.env
```

Do not run `cat .env` in shared terminals or include the contents in support logs.

## 35. Set Certificate Permissions and Start Atlantis

Pull the pinned Atlantis image:

```bash
docker pull ghcr.io/runatlantis/atlantis:v0.50.0
```

Find the UID and GID used by the image:

```bash
ATLANTIS_UID=$(docker run --rm --entrypoint id ghcr.io/runatlantis/atlantis:v0.50.0 -u)
ATLANTIS_GID=$(docker run --rm --entrypoint id ghcr.io/runatlantis/atlantis:v0.50.0 -g)
echo "Atlantis UID=$ATLANTIS_UID GID=$ATLANTIS_GID"
```

Make the persistent data directory writable by the Atlantis user:

```bash
sudo chown -R "$ATLANTIS_UID:$ATLANTIS_GID" /home/azureagent/atlantis/data
```

Allow the container user to read the TLS key without making it world-readable:

```bash
sudo chown root:"$ATLANTIS_GID" /home/azureagent/atlantis/certs
sudo chown root:"$ATLANTIS_GID" /home/azureagent/atlantis/certs/privkey.pem
sudo chmod 750 /home/azureagent/atlantis/certs
sudo chmod 640 /home/azureagent/atlantis/certs/privkey.pem
sudo chmod 644 /home/azureagent/atlantis/certs/fullchain.pem
```

Start the container:

```bash
docker run -d \
  --name atlantis \
  --restart unless-stopped \
  --network host \
  --env-file /home/azureagent/atlantis/.env \
  -v /home/azureagent/atlantis/data:/home/atlantis/.atlantis \
  -v /home/azureagent/atlantis/certs:/etc/atlantis/certs:ro \
  -v /home/azureagent/atlantis/ssh:/home/atlantis/ssh:ro \
  ghcr.io/runatlantis/atlantis:v0.50.0 server
```

The container uses host networking, so it listens directly on VM port 4141; do not add a Docker `-p` mapping when using `--network host`.

Check the container and logs:

```bash
docker ps --filter name=atlantis
docker logs --tail 100 atlantis
```

Follow the logs during initial testing:

```bash
docker logs -f atlantis
```

If the container exits, inspect the logs before changing configuration. Common startup causes include a wrong environment variable, missing certificate file, certificate permission failure, or inability to download the configured Terraform version.

After renewing the Let's Encrypt certificate, copy the renewed files into the mounted certificate directory using the same permissions and restart the container so it reloads the certificate:

```bash
docker restart atlantis
```

## 36. Configure Azure DevOps Service Hooks

Atlantis receives Azure DevOps pull-request events through Service Hooks.

In the Azure DevOps project:

1. Open **Project settings → Service hooks**.
2. Select **Create subscription**.
3. Choose **Web Hooks** and continue.
4. Select **Pull request created**.
5. If the wizard provides repository filters, select only the repository managed by Atlantis.
6. Set the URL to:

   ```text
   https://atlantis.example.com:4141/events
   ```

7. Enable Basic Authentication and enter the same username/password configured by:
   - `ATLANTIS_AZUREDEVOPS_WEBHOOK_USER`
   - `ATLANTIS_AZUREDEVOPS_WEBHOOK_PASSWORD`
8. Keep the event payload dropdowns set to **All**.
9. Set resource version to **1.0** for Pull request created and Pull request updated; use **2.0** for Pull request commented on.
10. Finish the subscription.

Repeat the process for these three event types:
- Pull request created
- Pull request updated
- Pull request commented on

The webhook endpoint must include `/events`. Azure DevOps requires HTTPS when Basic Authentication is configured. The Service Hook user needs permission to create subscriptions in the Azure DevOps project.

Check Atlantis logs after creating a test pull request. A received webhook should appear in the logs. If no event appears, test the Service Hook delivery in Azure DevOps and verify DNS, the VM public IP, NSG TCP 4141, the TLS certificate, and Basic Authentication values.

## 37. Test the Atlantis Pull Request Workflow

Use a feature branch and a small, non-destructive Terraform change for the first test. Do not test by changing the default branch directly.

From a local clone of the Azure Repos repository:

```bash
git switch -c feature/test-atlantis
```

Make a small Terraform configuration change, then commit and push:

```bash
git add terraform/
git commit -m "Test Atlantis Terraform plan"
git push -u origin feature/test-atlantis
```

Create a pull request in Azure Repos with this feature branch as the source and the intended integration branch as the target.

When the Service Hooks and credentials are configured correctly:
1. Atlantis receives the pull-request event.
2. Atlantis reads the repository's `atlantis.yaml`.
3. Atlantis runs `terraform plan` for the `terraform/` project.
4. Atlantis posts the plan output/status to the pull request.

Review the full plan before applying anything.

## 38. Atlantis Pull Request Commands

Atlantis commands are entered as comments on the Azure Repos pull request.

| Command | Purpose |
|---|---|
| `atlantis plan` | Run or re-run Terraform plan |
| `atlantis apply` | Apply the saved plan after review/approval |
| `atlantis unlock` | Release a stale project/workspace lock after confirming no operation is running |

A plan is not an apply. Never comment `atlantis apply` until the plan has been reviewed and the pull request has the required approval.

Atlantis locks the project/workspace while a pull request has an active plan. Do not run a competing `terraform apply` locally against the same state while Atlantis is operating. If a lock is stale, confirm no plan/apply is running before unlocking it.

After the pull request is merged, the Terraform change is part of the target branch. Azure Pipelines remains responsible for building application images and updating Kubernetes overlays; Atlantis is responsible for the Terraform pull-request workflow.

## 39. Atlantis Security Notes

Atlantis executes Terraform from pull-request branches. Terraform configuration can execute programs during planning, so only allow trusted contributors to create pull requests that Atlantis will process.

For this learning project:
- Keep `ATLANTIS_REPO_ALLOWLIST` restricted to the one intended Azure Repos repository.
- Do not enable fork pull requests.
- Use a dedicated Azure DevOps PAT with the minimum documented scopes and rotate it before expiry.
- Keep the webhook Basic Authentication password and Atlantis UI password strong and different.
- Keep TLS enabled and do not disable certificate validation in Azure DevOps.
- Keep the Atlantis environment file, private TLS key, SSH private key, and Terraform state out of Git.
- The Terraform-created NSG currently allows inbound TCP 4141 from the Internet so Azure DevOps can reach the webhook. The endpoint is protected by HTTPS and authentication; for a stricter deployment, place Atlantis behind an access-controlled reverse proxy or restrict inbound sources where the Azure DevOps service-hook network requirements permit it.
- The VM managed identity has broad permissions. Treat the VM and its Docker access as privileged infrastructure.

## 40. Atlantis Troubleshooting

Check whether the container is running:

```bash
docker ps --filter name=atlantis
```

Inspect recent logs:

```bash
docker logs --tail 100 atlantis
```

Check whether the VM is listening on port 4141:

```bash
sudo ss -lntp | grep 4141
```

Common problems:

| Symptom | Checks |
|---|---|
| No plan appears in the pull request | Verify all three Service Hook subscriptions, their delivery status, and `docker logs atlantis`. |
| Webhook authentication fails | Ensure the Service Hook Basic Auth username/password match the Atlantis webhook environment variables. |
| Atlantis rejects the repository | Check the exact hostname/org/project/repo value in `ATLANTIS_REPO_ALLOWLIST`. |
| Azure DevOps API calls fail | Check the PAT, expiry, organization, and the three required scopes. |
| Terraform cannot read remote state | Verify VM managed identity authentication and Storage Blob Data Contributor on the state container. |
| Azure resource operation is forbidden | Verify the role assignments configured in Section 29 and allow for RBAC propagation. |
| Terraform reports a missing variable | Check the matching `TF_VAR_<variable_name>` entry in the environment file. |
| Terraform cannot read the SSH public key | Verify the host public-key file exists and is mounted at `/home/atlantis/ssh/sample-agent.pub`. |
| Atlantis fails TLS startup | Verify certificate/key paths, expiry, file ownership, and container read access. |
| Atlantis cannot download Terraform | Check outbound network access and `ATLANTIS_DEFAULT_TF_VERSION`; Atlantis downloads the version specified by the project. |

---

## 41. Final Reproduction Checklist

Use this checklist when building the project from a fresh environment:

- [ ] Install Git, Docker, Azure CLI, Terraform, kubectl, and the Argo CD CLI.
- [ ] Clone the GitHub repository and import it into Azure Repos for the Azure DevOps workflows.
- [ ] Run the application locally with Docker Compose.
- [ ] Authenticate to the correct Azure subscription.
- [ ] Register the ALB-related Azure resource providers.
- [ ] Create the Terraform state backend using `terraform-bootstrap/`.
- [ ] Create the main `terraform/terraform.tfvars` file and SSH key pair.
- [ ] Initialize and apply the main Terraform configuration.
- [ ] Connect to AKS and verify the node, ACR, ALB controller, ApplicationLoadBalancer, and Gateway.
- [ ] Register the South India VM as an online Azure Pipelines self-hosted agent.
- [ ] Create the `acr-sample-connection` Docker Registry service connection with ACR Push permission.
- [ ] Create the Azure Pipeline from `azure-pipelines.yml`.
- [ ] Run a selected environment pipeline and verify the image tags in the matching Kustomize overlay.
- [ ] Configure the Argo CD repository credential and create the DEV, QE, and PROD Applications.
- [ ] Verify application Pods, Services, database PVCs, HTTPRoutes, and browser access.
- [ ] Configure the Atlantis VM managed-identity RBAC, DNS, TLS certificate, PAT, environment file, Docker container, and Azure DevOps Service Hooks.
- [ ] Test Atlantis with a feature-branch pull request and review a plan before applying.

This README documents the configuration currently present in the repository and the manual setup steps needed around it. Azure resource creation, role assignment, agent registration, certificate issuance, pipeline execution, and Atlantis pull-request processing still need to be performed and verified in the target subscription and Azure DevOps organization.
