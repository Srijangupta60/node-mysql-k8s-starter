## Scripts

The `scripts/` directory contains helper shell scripts used by the Azure DevOps CI/CD pipeline to automate Kubernetes image updates.

These scripts help ensure that only the environments selected during a manual pipeline execution are updated.

### Directory Structure

```text
scripts/
├── update-k8s-images.sh
└── commit-and-push-manifests.sh
```

### 1. update-k8s-images.sh

This script updates the frontend and backend Docker image tags in the selected Kubernetes environment overlays.

**Responsibilities:**

- Accepts the Azure Pipeline Build ID.
- Accepts the DEV, QE, and PROD deployment selections.
- Validates the Build ID and environment selections.
- Updates the image tags only in the selected environment overlays.
- Keeps unselected environment overlays unchanged.
- Validates the updated Kubernetes manifests using `kubectl kustomize`.

**Example:**

```bash
./scripts/update-k8s-images.sh 125 true false false
```

In this example:

- `125` is the pipeline Build ID.
- `true` selects DEV.
- `false` skips QE.
- `false` skips PROD.

The script updates both frontend and backend image tags in:

```text
kubernetes/overlays/dev/kustomization.yaml
```

The resulting image tag will be:

```text
dev-125
```

Similarly, the environment-specific tags follow this naming convention:

| Environment | Image tag |
|---|---|
| DEV | `dev-BUILD_ID` |
| QE | `qe-BUILD_ID` |
| PROD | `prod-BUILD_ID` |

The script also verifies that each selected overlay contains exactly one frontend image definition, one backend image definition, and two image tags before completing the update.

### 2. commit-and-push-manifests.sh

After the image tags have been updated, this script commits and pushes the selected Kubernetes manifest changes to the source branch.

**Responsibilities:**

- Validates the Build ID and source branch.
- Validates the selected environments.
- Configures the Git commit identity for the pipeline.
- Stages only the selected environment overlay files.
- Creates a Git commit if changes are detected.
- Pushes the commit to the source branch.

**Example:**

```bash
./scripts/commit-and-push-manifests.sh 125 refs/heads/main true false false
```

In this example, only the DEV overlay is staged, committed, and pushed.

The commit message follows this format:

```text
Update Kubernetes images for build 125 [skip ci]
```

The `[skip ci]` suffix prevents the manifest update commit from triggering another CI pipeline run where supported by the pipeline configuration.

### How Both Scripts Work Together

The Azure Pipeline uses these scripts in sequence:

1. Docker images are built for the frontend and backend.
2. Images are tagged and pushed to Azure Container Registry for the selected environments.
3. `update-k8s-images.sh` updates the corresponding Kubernetes overlay image tags.
4. `commit-and-push-manifests.sh` commits and pushes only the selected overlay changes.
5. Argo CD can then detect the updated Git repository state and reconcile the configured application, provided its Application configuration is set up to track those paths.

**Important:** These scripts are automation helpers. They do not independently build Docker images, push images to ACR, or deploy workloads to AKS. Those responsibilities are handled by the Azure Pipeline and the GitOps deployment configuration.