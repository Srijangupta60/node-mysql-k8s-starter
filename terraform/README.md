## Terraform Infrastructure

The `terraform/` directory contains the Infrastructure as Code (IaC) configuration used to provision and manage the Azure infrastructure required by this project.

Terraform automates the creation of Azure resources, AKS, Azure Container Registry, networking, the self-hosted Azure DevOps agent VM, Application Gateway for Containers, and Argo CD.

### Directory Structure

```text
terraform/
├── .terraform.lock.hcl
├── versions.tf
├── providers.tf
├── variables.tf
├── main.tf
├── network.tf
├── acr.tf
├── aks.tf
├── agent-network.tf
├── agent-vm-south.tf
├── alb-network.tf
├── alb-identity.tf
├── alb-controller.tf
├── application-load-balancer.tf
├── gateway.tf
├── argocd.tf
├── backend.tf
└── outputs.tf
```

### 1. Terraform Configuration and Providers

**`versions.tf`**

Defines the required Terraform version and provider dependencies.

The project uses:

- AzureRM provider (`~> 4.0`) to manage Azure resources.
- Helm provider (`~> 2.17`) to install Kubernetes applications through Helm.
- Kubernetes provider (`~> 2.38`) to manage Kubernetes resources.

**`providers.tf`**

Configures the AzureRM, Helm, and Kubernetes providers.

The AzureRM provider connects to the specified Azure subscription. The Helm and Kubernetes providers use the AKS cluster credentials to communicate with the cluster.

**`variables.tf`**

Defines configurable values such as:

- Azure subscription ID.
- Resource group and Azure region.
- Virtual network and subnet configuration.
- AKS cluster name and node configuration.
- Azure Container Registry name.
- Azure DevOps agent VM configuration.
- SSH public key path and allowed SSH source IP.

This keeps frequently changed configuration values separate from resource definitions.

### 2. Azure Resource Group and Networking

**`main.tf`**

Creates the main Azure Resource Group that contains the project's infrastructure.

It also applies resource tags such as Project, Application, Environment, and ManagedBy.

**`network.tf`**

Creates the main Azure Virtual Network and the subnet dedicated to AKS nodes.

**`agent-network.tf`**

Creates a separate Virtual Network and subnet in South India for the Azure DevOps self-hosted agent VM.

**`alb-network.tf`**

Creates a dedicated subnet for Application Gateway for Containers and configures the required subnet delegation.

It also grants the ALB controller identity the Network Contributor role on this subnet.

### 3. Azure Container Registry

**`acr.tf`**

Creates an Azure Container Registry (ACR) using the Basic SKU.

The registry stores the Docker images built for the frontend and backend applications.

The configuration also grants the AKS kubelet identity the `AcrPull` role so that AKS can pull container images from the registry.

The agent VM receives the `AcrPush` permission through its identity configuration in `agent-vm-south.tf`.

### 4. Azure Kubernetes Service

**`aks.tf`**

Creates the Azure Kubernetes Service (AKS) cluster.

The configuration includes:

- A user-assigned managed identity for the AKS control plane.
- Network Contributor permission on the AKS subnet.
- One configurable system node pool.
- Azure CNI Overlay networking.
- OIDC issuer and Workload Identity support.
- A Free-tier AKS management configuration.

AKS provides the Kubernetes environment where the frontend, backend, and MySQL workloads run.

### 5. Azure DevOps Self-Hosted Agent VM

**`agent-network.tf` and `agent-vm-south.tf`**

These files create the networking and virtual machine infrastructure for the self-hosted Azure DevOps agent.

The VM configuration includes:

- Ubuntu 22.04 LTS.
- SSH public-key authentication.
- Docker, Git, curl, and jq installation through cloud-init.
- A static public IP address.
- A Network Security Group with inbound rules for SSH, HTTP, and Atlantis access.
- A system-assigned managed identity.

The VM's managed identity receives the `AcrPush` role on ACR, allowing it to authenticate and push container images without enabling the registry's administrator account.

The same VM infrastructure is also used to host the Atlantis service.

### 6. Azure Application Gateway for Containers

The following files configure the Azure Application Gateway for Containers integration with AKS.

**`alb-identity.tf`**

Creates a user-assigned managed identity for the ALB controller.

It also configures a Federated Identity Credential that connects the Azure identity to the Kubernetes service account using AKS OIDC Workload Identity.

Required Azure permissions are assigned to the controller identity.

**`alb-controller.tf`**

Installs the Azure ALB controller using its Helm chart.

The controller runs in the `azure-alb-system` namespace and uses the managed identity configured above.

**`application-load-balancer.tf`**

Creates the Kubernetes `ApplicationLoadBalancer` custom resource.

It associates the shared Application Load Balancer with the dedicated ALB subnet.

**`gateway.tf`**

Creates the shared Kubernetes Gateway resource.

The Gateway uses the `azure-alb-external` GatewayClass and exposes an HTTP listener on port 80.

It is configured to accept routes from all namespaces, allowing the QE and PROD HTTPRoutes to attach to the shared Gateway.

### 7. Argo CD Installation

**`argocd.tf`**

Installs Argo CD into the AKS cluster using the official Argo Helm chart.

The configuration:

- Creates the `argocd` namespace.
- Installs the `argo-cd` Helm chart.
- Waits for the installation to complete.
- Configures the Argo CD server Service as `ClusterIP`.

Argo CD provides the GitOps continuous delivery component used to reconcile Kubernetes resources from the configured Git repository.

### 8. Terraform Remote State

**`backend.tf`**

Configures the Azure Storage Account as the remote Terraform backend.

The configuration uses:

| Setting | Value |
|---|---|
| Resource Group | `rg-terraform-state` |
| Storage Account | `elitebooktfstate2026sj` |
| Blob Container | `tfstate` |
| State File | `node-mysql-k8s-starter.tfstate` |
| Authentication | Azure AD |

Remote state allows Terraform to store infrastructure state centrally in Azure Storage instead of relying on a local state file.

**Important:** The storage account, resource group, and blob container must exist before Terraform can initialize this backend. Their creation is handled separately by the `terraform-bootstrap/` directory.

### 9. Terraform Outputs

**`outputs.tf`**

Defines useful output values after Terraform provisions the infrastructure.

Examples include:

- Resource group name and location.
- Virtual network name and ID.
- AKS cluster name and ID.
- AKS kubelet identity object ID.
- ACR name, login server, and resource ID.
- Self-hosted agent VM name and public/private IP addresses.

These outputs help retrieve important infrastructure information without manually navigating through the Azure Portal.

### 10. Terraform Execution

After configuring the required variables and ensuring that the remote backend has been created, Terraform can be initialized and executed.

```bash
cd terraform

terraform init

terraform validate

terraform plan

terraform apply
```

To review the resources Terraform manages:

```bash
terraform state list
```

To inspect the outputs:

```bash
terraform output
```

In this project, Terraform is also integrated with Atlantis. Pull requests containing Terraform changes can trigger Atlantis plans, allowing infrastructure changes to be reviewed before they are applied.

### Important Notes

- Do not commit real credentials, private SSH keys, Terraform state files, or sensitive variable files to Git.
- The Azure subscription ID and SSH public key path must be configured appropriately for the environment.
- The remote state storage infrastructure must be bootstrapped before initializing the main Terraform backend.
- Terraform manages the Azure infrastructure and the Kubernetes resources explicitly declared in its configuration. Application workload deployment and GitOps reconciliation are handled by the Kubernetes manifests, Azure Pipelines, and Argo CD configuration.