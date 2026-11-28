
#!/usr/bin/env bash

set -Eeuo pipefail

# --------------------------------------------------
# Configuration
# --------------------------------------------------

BUILD_ID="${1:-}"
SOURCE_BRANCH="${2:-}"

DEPLOY_DEV="${3:-false}"
DEPLOY_QE="${4:-false}"
DEPLOY_PROD="${5:-false}"

# --------------------------------------------------
# Logging and error handling
# --------------------------------------------------

log() {
    echo "[INFO] $*"
}

error() {
    echo "[ERROR] $*" >&2
    exit 1
}

trap 'error "Script failed at line $LINENO."' ERR

# --------------------------------------------------
# Validate inputs
# --------------------------------------------------

[[ "$BUILD_ID" =~ ^[0-9]+$ ]] ||
    error "Invalid or missing Build ID."

[[ "$SOURCE_BRANCH" == refs/heads/* ]] ||
    error "Invalid source branch: $SOURCE_BRANCH"

BRANCH_NAME="${SOURCE_BRANCH#refs/heads/}"

[[ -n "$BRANCH_NAME" ]] ||
    error "Branch name is empty."

# Normalize checkbox values
DEPLOY_DEV="${DEPLOY_DEV,,}"
DEPLOY_QE="${DEPLOY_QE,,}"
DEPLOY_PROD="${DEPLOY_PROD,,}"

# Validate selections
for VALUE in "$DEPLOY_DEV" "$DEPLOY_QE" "$DEPLOY_PROD"; do
    [[ "$VALUE" == "true" || "$VALUE" == "false" ]] ||
        error "Invalid environment selection: $VALUE"
done

if [[ "$DEPLOY_DEV" == "false" &&
      "$DEPLOY_QE" == "false" &&
      "$DEPLOY_PROD" == "false" ]]; then
    error "No environment selected. Select at least one environment."
fi

# --------------------------------------------------
# Validate repository
# --------------------------------------------------

git rev-parse --is-inside-work-tree >/dev/null 2>&1 ||
    error "Current directory is not a Git repository."

# --------------------------------------------------
# Configure Git identity
# --------------------------------------------------

git config user.email "azure-pipeline@devops.local"
git config user.name "Azure DevOps Pipeline"

# --------------------------------------------------
# Stage only selected environment overlays
# --------------------------------------------------

SELECTED_FILES=()

if [[ "$DEPLOY_DEV" == "true" ]]; then
    SELECTED_FILES+=("kubernetes/overlays/dev/kustomization.yaml")
fi

if [[ "$DEPLOY_QE" == "true" ]]; then
    SELECTED_FILES+=("kubernetes/overlays/qe/kustomization.yaml")
fi

if [[ "$DEPLOY_PROD" == "true" ]]; then
    SELECTED_FILES+=("kubernetes/overlays/prod/kustomization.yaml")
fi

for FILE in "${SELECTED_FILES[@]}"; do
    [[ -f "$FILE" ]] || error "Required overlay not found: $FILE"
done

log "Staging selected environment overlays..."

git add -- "${SELECTED_FILES[@]}"

# --------------------------------------------------
# Check for changes
# --------------------------------------------------

if git diff --cached --quiet; then
    log "No manifest changes detected. Nothing to commit."
    exit 0
fi

# --------------------------------------------------
# Commit changes
# --------------------------------------------------

COMMIT_MESSAGE="Update Kubernetes images for build ${BUILD_ID} [skip ci]"

log "Creating commit..."

git commit -m "$COMMIT_MESSAGE"

# --------------------------------------------------
# Push changes
# --------------------------------------------------

log "Pushing changes to branch: $BRANCH_NAME"

git push origin "HEAD:${SOURCE_BRANCH}"

log "Selected environment overlays successfully committed and pushed."
