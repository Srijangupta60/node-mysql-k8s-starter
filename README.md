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

# Part E: Atlantis - Terraform Pull Request Automation

## 27. What Is Atlantis?

Atlantis automates Terraform workflows through Azure DevOps pull requests.

In this project, Atlantis runs as a Docker container on the South India VM that is also used as the Azure DevOps self-hosted agent. It receives Azure DevOps Service Hook events, checks out the pull request branch, and runs Terraform commands for the project configured in \`atlantis.yaml\`.

The workflow is:

1. Create a feature branch and make a Terraform change.
2. Push the branch to Azure Repos and create a pull request.
3. Azure DevOps sends the pull request event to Atlantis.
4. Atlantis automatically runs \`terraform plan\` and posts the result in the pull request.
5. Review the plan.
6. Add the \`atlantis apply\` comment only when the proposed changes are approved.
7. Atlantis applies the approved Terraform changes and reports the result.

Atlantis does not replace Terraform. It runs Terraform on behalf of the pull request workflow.

## 28. Atlantis Components Used in This Project

| Component | Configuration |
|---|---|
| Host VM | \`vm-elitebook-agent-south\` |
| VM administrator | \`azureagent\` |
| Atlantis version | \`v0.48.2\` |
| Docker image | \`ghcr.io/runatlantis/atlantis:v0.48.2\` |
| Atlantis port | \`4141\` |
| Atlantis URL format | \`https://<VM_PUBLIC_IP>:4141\` |
| Terraform project directory | \`terraform\` |
| Atlantis workspace | \`default\` |
| Terraform version | \`v1.17.0\` |
| Git provider | Azure DevOps |
| Azure authentication | VM system-assigned managed identity |

The VM public IP can be retrieved from Terraform:

\`\`\`bash
cd terraform
terraform output -raw agent_south_vm_public_ip
\`\`\`

## 29. Configure the Atlantis Azure Managed Identity

Atlantis needs permission to read and update the Terraform remote state and manage the Azure resources declared in the Terraform project.

The South India VM has a system-assigned managed identity. The bootstrap configuration contains optional variables that grant this identity the required access.

### 29.1 Retrieve the VM managed identity and AKS node resource group

Run these commands from a machine authenticated to the correct Azure subscription:

\`\`\`bash
az login
az account set --subscription "<AZURE_SUBSCRIPTION_ID>"

ATLANTIS_PRINCIPAL_ID=$(az vm show \
  --resource-group rg-node-mysql-devops \
  --name vm-elitebook-agent-south \
  --query identity.principalId \
  --output tsv)

AKS_NODE_RESOURCE_GROUP=$(az aks show \
  --resource-group rg-node-mysql-devops \
  --name aks-elitebook-devops \
  --query nodeResourceGroup \
  --output tsv)

echo "$ATLANTIS_PRINCIPAL_ID"
echo "$AKS_NODE_RESOURCE_GROUP"
\`\`\`

Do not guess the AKS-managed resource group name. Retrieve it from the cluster as shown above.

### 29.2 Add the Atlantis values to the bootstrap variables

Open \`terraform-bootstrap/terraform.tfvars\`. Keep the existing subscription and Storage Account settings, and add the following values:

\`\`\`hcl
atlantis_vm_principal_id                = "<ATLANTIS_PRINCIPAL_ID>"
atlantis_project_resource_group_name    = "rg-node-mysql-devops"
atlantis_aks_node_resource_group_name   = "<AKS_NODE_RESOURCE_GROUP>"
\`\`\`

Replace the two placeholders with the values returned by the previous commands.

### 29.3 Apply the bootstrap RBAC configuration

Run the bootstrap Terraform configuration again so it can create the conditional Atlantis role assignments:

\`\`\`bash
cd terraform-bootstrap
terraform init
terraform validate
terraform plan
terraform apply
\`\`\`

The Atlantis VM identity receives these permissions:

| Scope | Role | Purpose |
|---|---|---|
| Terraform state Blob Container | Storage Blob Data Contributor | Read and write the remote Terraform state |
| Main project Resource Group | Contributor | Manage project resources |
| Main project Resource Group | Role Based Access Control Administrator | Manage required role assignments |
| AKS-managed Resource Group | Role Based Access Control Administrator | Manage required AKS-managed role assignments |

These are powerful permissions. They are assigned to the Atlantis VM identity so Terraform can perform the operations defined by this project. Do not grant them to an unrelated identity.

### 29.4 Verify managed identity authentication on the VM

Connect to the VM using its SSH public IP and the private key associated with the public key supplied to Terraform:

\`\`\`bash
ssh -i <PATH_TO_PRIVATE_KEY> azureagent@<VM_PUBLIC_IP>
\`\`\`

On the VM, authenticate through its managed identity:

\`\`\`bash
az login --identity
az account show
\`\`\`

The identity shown must be the VM's managed identity. The Atlantis container uses managed identity authentication for Azure; do not put an Azure client secret or certificate in its environment file.

## 30. Prepare the Atlantis Host Directories

On the South India VM, create the directories used by the Atlantis container:

\`\`\`bash
mkdir -p /home/azureagent/atlantis/data
mkdir -p /home/azureagent/atlantis/certs
mkdir -p /home/azureagent/atlantis/ssh
chmod 700 /home/azureagent/atlantis
\`\`\`

The directories are mounted into the container as follows:

| Host directory | Container directory | Purpose |
|---|---|---|
| \`/home/azureagent/atlantis/data\` | \`/home/atlantis/.atlantis\` | Atlantis working data and checked-out repositories |
| \`/home/azureagent/atlantis/certs\` | \`/etc/atlantis/certs\` | HTTPS certificate and private key |
| \`/home/azureagent/atlantis/ssh\` | \`/home/atlantis/ssh\` | SSH public key used by the Terraform configuration |

Copy the SSH public key to the mounted directory and ensure the file path matches the Terraform variable:

\`\`\`bash
cp <PATH_TO_PUBLIC_KEY> /home/azureagent/atlantis/ssh/elitebook-agent.pub
\`\`\`

The Terraform variable used by this project is:

\`\`\`text
/home/atlantis/ssh/elitebook-agent.pub
\`\`\`

The matching private key must remain private and must not be committed to Git.

The TLS certificate and matching private key must be placed in the host certificate directory. The container expects the corresponding paths configured in its environment file. Use a certificate appropriate for the public hostname or IP used by the Atlantis URL. The repository does not generate or store these certificate files.

## 31. Create the Azure DevOps Personal Access Token

Atlantis needs an Azure DevOps identity that can read the repository and write pull request status/comments.

In Azure DevOps:

1. Open User Settings.
2. Select Personal access tokens.
3. Create a new token with an appropriate expiry.
4. Give it access to the project/repository used by Atlantis.
5. Grant the minimum scopes required by Atlantis:
   - Code: Read & Write
   - Code: Status
   - Member Entitlement Management: Read
6. Create the token and copy it immediately.

Store the token securely. Do not paste it into this README, a Terraform file, or a committed pipeline variable file.

## 32. Configure the Atlantis Environment File

Create the environment file on the VM:

\`\`\`bash
nano /home/azureagent/atlantis/.env
\`\`\`

The file contains the Azure DevOps connection, webhook authentication, Atlantis URL, TLS paths, Terraform version, and Azure managed identity settings.

Use the following template. Replace every placeholder with the correct value. Do not commit this file:

\`\`\`dotenv
# Azure DevOps API identity
ATLANTIS_AZUREDEVOPS_USER=<AZURE_DEVOPS_USERNAME>
ATLANTIS_AZUREDEVOPS_TOKEN=<AZURE_DEVOPS_PAT>
ATLANTIS_AZUREDEVOPS_HOSTNAME=dev.azure.com

# Azure DevOps Service Hook Basic Authentication
ATLANTIS_AZUREDEVOPS_WEBHOOK_USER=<WEBHOOK_BASIC_AUTH_USERNAME>
ATLANTIS_AZUREDEVOPS_WEBHOOK_PASSWORD=<LONG_RANDOM_WEBHOOK_PASSWORD>

# Restrict Atlantis to this Azure DevOps repository
ATLANTIS_REPO_ALLOWLIST=dev.azure.com/JSDevops2026/EliteBook/node-mysql-k8s-starter

# Atlantis listener and public URL
ATLANTIS_PORT=4141
ATLANTIS_ATLANTIS_URL=https://<VM_PUBLIC_IP>:4141

# Terraform version used by this project
ATLANTIS_DEFAULT_TF_VERSION=v1.17.0

# TLS certificate and matching private key inside the container
ATLANTIS_SSL_CERT_FILE=/etc/atlantis/certs/<CERTIFICATE_FILE>
ATLANTIS_SSL_KEY_FILE=/etc/atlantis/certs/<PRIVATE_KEY_FILE>

# Protect the Atlantis web UI
ATLANTIS_WEB_BASIC_AUTH=true
ATLANTIS_WEB_USERNAME=atlantis-admin
ATLANTIS_WEB_PASSWORD=<LONG_RANDOM_UI_PASSWORD>

# AzureRM provider and Azure Blob backend authentication
ARM_USE_MSI=true
ARM_USE_CLI=false
ARM_USE_AZUREAD=true
ARM_SUBSCRIPTION_ID=<AZURE_SUBSCRIPTION_ID>

# Terraform input variables required by this repository
TF_VAR_subscription_id=<AZURE_SUBSCRIPTION_ID>
TF_VAR_agent_ssh_public_key_path=/home/atlantis/ssh/elitebook-agent.pub
TF_VAR_agent_ssh_source_ip_cidr=<YOUR_CURRENT_PUBLIC_IP>/32
TF_VAR_acr_name=elitebookacr2026srijan
\`\`\`

The \`ATLANTIS_ATLANTIS_URL\` spelling is intentional: Atlantis derives environment variable names by prefixing the flag name with \`ATLANTIS_\`. The flag is \`--atlantis-url\`, so its environment variable is \`ATLANTIS_ATLANTIS_URL\`.

The Terraform project declares four required input variables. The \`TF_VAR_...\` variables above provide those values to Terraform without committing a \`.tfvars\` file. If you change any required Terraform variable in the future, provide its corresponding \`TF_VAR_<variable_name>\` value to Atlantis as well.

Protect the file:

\`\`\`bash
chmod 600 /home/azureagent/atlantis/.env
\`\`\`

Do not display the file contents in screenshots or logs because it contains access tokens and passwords.

## 33. Start Atlantis Using Docker

The project runs Atlantis using the official Atlantis Docker image.

Start the container on the VM:

\`\`\`bash
docker run -d \\
  --name atlantis \\
  --restart unless-stopped \\
  --network host \\
  --env-file /home/azureagent/atlantis/.env \\
  -v /home/azureagent/atlantis/data:/home/atlantis/.atlantis \\
  -v /home/azureagent/atlantis/certs:/etc/atlantis/certs:ro \\
  -v /home/azureagent/atlantis/ssh:/home/atlantis/ssh:ro \\
  ghcr.io/runatlantis/atlantis:v0.48.2 server
\`\`\`

The container uses host networking, so port 4141 is exposed directly on the VM. A Docker \`-p\` port mapping is not required.

Check the container:

\`\`\`bash
docker ps
docker logs atlantis
\`\`\`

Follow the logs while testing:

\`\`\`bash
docker logs -f atlantis
\`\`\`

If the container needs to be restarted after an environment-file change:

\`\`\`bash
docker rm -f atlantis
\`\`\`

Then execute the \`docker run\` command again. The persistent data, certificate, and SSH directories remain on the VM.

## 34. Configure Azure DevOps Service Hooks

Atlantis must receive pull request events from Azure DevOps.

In the Azure DevOps project:

1. Open **Project settings**.
2. Select **Service hooks**.
3. Select **Create subscription**.
4. Choose **Web Hooks**.
5. Create a subscription for **Pull request created**.
6. Set the URL to:

   \`\`\`text
   https://<VM_PUBLIC_IP>:4141/events
   \`\`\`

7. Configure the Basic Authentication username and password to match:
   - \`ATLANTIS_AZUREDEVOPS_WEBHOOK_USER\`
   - \`ATLANTIS_AZUREDEVOPS_WEBHOOK_PASSWORD\`
8. Keep the event payload options set to send all required details.
9. Finish creating the subscription.

Create additional subscriptions for:

- Pull request updated
- Pull request commented on

Use resource version 1.0 for Pull request created and Pull request updated, and resource version 2.0 for Pull request commented on.

If the webhook cannot connect, verify that the VM's Network Security Group allows inbound TCP 4141, that the Atlantis container is running, and that the URL uses HTTPS with a valid certificate. Azure DevOps requires HTTPS when Basic Authentication is configured for the Service Hook.

## 35. Understand the Atlantis Project Configuration

The repository root contains \`atlantis.yaml\`:

\`\`\`yaml
version: 3

projects:
  - name: node-mysql-infrastructure
    dir: terraform
    workspace: default
    terraform_version: v1.17.0
\`\`\`

This tells Atlantis:

| Setting | Meaning |
|---|---|
| \`version: 3\` | Atlantis repository configuration format |
| \`name\` | Unique project name |
| \`dir: terraform\` | Run Terraform from the main Terraform directory |
| \`workspace: default\` | Use the default Terraform workspace |
| \`terraform_version\` | Use Terraform v1.17.0 for this project |

The Terraform state backend is configured in \`terraform/backend.tf\`, so Atlantis and local Terraform use the same Azure Blob state. Do not run competing Terraform applies from another machine while Atlantis is managing a pull request for the same workspace.

## 36. Test the Atlantis Pull Request Workflow

Use a feature branch for testing. Do not test by making an unreviewed change directly on the protected/default branch.

From the repository root:

\`\`\`bash
git switch -c feature/test-atlantis
\`\`\`

Make a small, reviewable Terraform configuration change, then commit and push the branch to the Azure DevOps remote:

\`\`\`bash
git add terraform/
git commit -m "Test Atlantis Terraform plan"
git push -u azure feature/test-atlantis
\`\`\`

Create a pull request in Azure DevOps using that branch as the source and the intended integration branch as the target.

When the Service Hooks are working:

1. Atlantis receives the pull request event.
2. Atlantis runs \`terraform plan\` for the configured project.
3. Atlantis posts the plan result to the pull request.
4. Review the plan and confirm that it contains only the expected changes.

The Atlantis UI is available at:

\`\`\`text
https://<VM_PUBLIC_IP>:4141/
\`\`\`

Use the UI username and password configured in the environment file.

## 37. Atlantis Pull Request Commands

Atlantis commands are entered as pull request comments.

| Command | Purpose |
|---|---|
| \`atlantis plan\` | Run or re-run Terraform plan |
| \`atlantis apply\` | Apply the changes from the approved plan |
| \`atlantis unlock\` | Release a stale project/workspace lock when appropriate |

A plan is not an apply. Review the complete plan before commenting \`atlantis apply\`.

Atlantis locks the project/workspace while a pull request has an active plan. If a pull request is abandoned or its plan is no longer needed, close or resolve the pull request as appropriate. Use \`atlantis unlock\` only when the lock is genuinely stale and you have confirmed that no apply is running.

After the pull request is merged, the Terraform change is part of the target branch. Atlantis is responsible for the pull request plan/apply workflow; Azure Pipelines remains responsible for the application image build and Kubernetes overlay update workflow.

## 38. Atlantis Troubleshooting and Operational Checks

Check whether the container is running:

\`\`\`bash
docker ps --filter name=atlantis
\`\`\`

Inspect recent logs:

\`\`\`bash
docker logs --tail 100 atlantis
\`\`\`

Check whether the VM is listening on port 4141:

\`\`\`bash
sudo ss -lntp | grep 4141
\`\`\`

Check the container's restart state:

\`\`\`bash
docker inspect atlantis --format '{{.State.Status}} {{.State.Restarting}}'
\`\`\`

Common checks:

- **No plan appears in the pull request:** verify the Azure DevOps Service Hook subscriptions and inspect \`docker logs atlantis\`.
- **Webhook authentication fails:** confirm the Service Hook Basic Authentication values match the two webhook environment variables.
- **Atlantis cannot access Azure state:** verify \`az login --identity\` works on the VM and that the VM identity has Storage Blob Data Contributor on the state container.
- **Terraform receives an authorization error:** verify the Atlantis VM identity has the required project and AKS-managed Resource Group role assignments.
- **Terraform reports a missing input variable:** confirm the matching \`TF_VAR_<name>\` variable is present in the Atlantis environment file.
- **HTTPS or webhook connection fails:** verify the certificate/key paths, certificate validity, VM NSG rules, and the public URL.
- **Atlantis cannot find the SSH public key:** verify the host file exists and is mounted at \`/home/atlantis/ssh/elitebook-agent.pub\`.

Keep the Azure DevOps PAT, webhook password, Atlantis UI password, SSH private key, TLS private key, and local Terraform variable files outside Git.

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