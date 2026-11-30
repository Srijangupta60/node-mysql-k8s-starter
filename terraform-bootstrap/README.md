## Terraform Bootstrap

The `terraform-bootstrap/` directory contains the Terraform configuration responsible for creating and preparing the Azure Storage backend used by the main Terraform project.

### Why is Terraform Bootstrap required?

Terraform needs a place to store its state file. Instead of storing the main project's state file locally, this project uses Azure Blob Storage as a remote backend.

However, the Storage Account and Blob Container must exist before the main Terraform configuration can initialize its Azure Storage backend.

Terraform Bootstrap solves this dependency by creating those resources first.

### Directory Structure

```text
terraform-bootstrap/
├── .terraform.lock.hcl
├── main.tf
├── providers.tf
├── rbac.tf
├── variables.tf
└── versions.tf
```

### 1. main.tf

This file creates the Azure resources required for Terraform remote state storage.

**Resources created:**

| Resource | Name / Configuration |
|---|---|
| Resource Group | `rg-terraform-state` |
| Storage Account | Configurable through `storage_account_name` |
| Blob Container | `tfstate` |

The Storage Account uses:

- Standard performance tier.
- Locally Redundant Storage (LRS).
- StorageV2 account kind.
- Minimum TLS version 1.2.
- HTTPS-only traffic.
- Public access to nested storage items disabled.

The Blob Container is configured with private access.

### 2. providers.tf

Configures the AzureRM Terraform provider and uses the Azure subscription ID supplied through the Terraform variable.

### 3. variables.tf

Defines the inputs required by the bootstrap configuration.

| Variable | Purpose | Default |
|---|---|---|
| `subscription_id` | Azure subscription ID | Required |
| `location` | Azure region | `centralindia` |
| `resource_group_name` | State resource group | `rg-terraform-state` |
| `storage_account_name` | Globally unique Storage Account name | Required |
| `container_name` | Blob Container name | `tfstate` |
| `atlantis_vm_principal_id` | Atlantis VM managed identity object ID | `null` |
| `atlantis_project_resource_group_name` | Main project resource group | `null` |
| `atlantis_aks_node_resource_group_name` | AKS-managed resource group | `null` |

The Storage Account name must contain 3–24 lowercase letters or numbers and must be globally unique in Azure.

### 4. rbac.tf

This file configures Azure Role-Based Access Control permissions.

It handles two main requirements:

**Local Terraform identity**

The identity running the bootstrap configuration receives the `Storage Blob Data Contributor` role on the Terraform state container.

This allows Terraform to access and manage the remote state blob.

**Atlantis VM managed identity**

When the optional Atlantis variables are provided, the configuration assigns the following permissions:

- `Storage Blob Data Contributor` on the Terraform state container, allowing Atlantis to access the remote state.
- `Contributor` on the project's resource group, allowing Atlantis to manage project infrastructure.
- `Role Based Access Control Administrator` on the project's resource group.
- `Role Based Access Control Administrator` on the AKS-managed resource group.

The Atlantis-specific role assignments are conditional. If the optional variables are not supplied, those assignments are not created.

### 5. versions.tf

Defines the Terraform and AzureRM provider version requirements.

- Terraform: `>= 1.5.0`
- AzureRM provider: `~> 4.0`

### 6. .terraform.lock.hcl

Locks the selected provider versions and records their checksums to help maintain consistent provider installations across Terraform runs.

### How to Initialize and Apply Terraform Bootstrap

Run the following commands from the repository root:

```bash
cd terraform-bootstrap
```

First, authenticate with Azure:

```bash
az login
```

Select the appropriate subscription:

```bash
az account set --subscription "<AZURE_SUBSCRIPTION_ID>"
```

Create a local `terraform.tfvars` file inside `terraform-bootstrap/`:

```hcl
subscription_id     = "<AZURE_SUBSCRIPTION_ID>"
storage_account_name = "<GLOBALLY_UNIQUE_STORAGE_ACCOUNT_NAME>"
```

The storage account name must be globally unique.

Initialize Terraform:

```bash
terraform init
```

Validate the configuration:

```bash
terraform validate
```

Review the infrastructure changes:

```bash
terraform plan
```

Create the backend resources:

```bash
terraform apply
```

Review the proposed changes and confirm the apply operation.

### How Does This Connect to the Main Terraform Configuration?

After the bootstrap resources have been created, the main Terraform configuration can initialize its remote backend.

The main project's `terraform/backend.tf` references:

| Setting | Value |
|---|---|
| Resource Group | `rg-terraform-state` |
| Storage Account | `elitebooktfstate2026sj` |
| Blob Container | `tfstate` |
| State file key | `node-mysql-k8s-starter.tfstate` |
| Authentication | Azure AD |

**Important:** The Storage Account name configured during bootstrap must match the Storage Account name referenced in `terraform/backend.tf`.

Once the backend resources exist and the required permissions are available, initialize the main Terraform configuration:

```bash
cd ../terraform
terraform init
```

Terraform can now use Azure Blob Storage to maintain the main project's remote state.

### Important Notes

- Run Terraform Bootstrap before initializing the main Terraform backend for the first time.
- Keep the bootstrap Terraform state safe. It manages the resources that store the main project's state.
- Do not delete the Terraform state Storage Account or Blob Container while the main infrastructure still depends on them.
- Keep `terraform.tfvars` out of Git because it contains environment-specific configuration.
- The Atlantis-specific RBAC permissions can be configured by supplying the optional Atlantis variables when the Atlantis VM and relevant resource groups are available.