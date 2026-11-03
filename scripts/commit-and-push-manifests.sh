
#!/usr/bin/env bash

set -Eeuo pipefail

# --------------------------------------------------
# Configuration
# --------------------------------------------------

BUILD_ID="${1:-}"
SOURCE_BRANCH="${2:-}"

DEV_OVERLAY_FILE="kubernetes/overlays/dev/kustomization.yaml"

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

if [[ ! "$BUILD_ID" =~ ^[0-9]+$ ]]; then
    error "Invalid or missing Build ID."
fi

if [[ "$SOURCE_BRANCH" != refs/heads/* ]]; then
    error "Invalid source branch: $SOURCE_BRANCH"
fi

BRANCH_NAME="${SOURCE_BRANCH#refs/heads/}"

if [[ -z "$BRANCH_NAME" ]]; then
    error "Branch name is empty."
fi

# --------------------------------------------------
# Validate repository and files
# --------------------------------------------------

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
    error "Current directory is not a Git repository."
fi

[[ -f "$DEV_OVERLAY_FILE" ]] || error "Required overlay not found: $DEV_OVERLAY_FILE"

# --------------------------------------------------
# Configure Git identity
# --------------------------------------------------

git config user.email "azure-pipeline@devops.local"
git config user.name "Azure DevOps Pipeline"

# --------------------------------------------------
# Stage development overlay changes
# --------------------------------------------------

log "Staging updated development overlay..."

git add "$DEV_OVERLAY_FILE"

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

COMMIT_MESSAGE="Update Kubernetes images to build ${BUILD_ID} [skip ci]"

log "Creating commit..."

git commit -m "$COMMIT_MESSAGE"

# --------------------------------------------------
# Push changes
# --------------------------------------------------

log "Pushing changes to branch: $BRANCH_NAME"

git push origin "HEAD:${SOURCE_BRANCH}"

log "Development overlay changes successfully committed and pushed."
