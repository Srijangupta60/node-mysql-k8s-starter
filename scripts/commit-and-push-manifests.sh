
#!/usr/bin/env bash

set -Eeuo pipefail

# --------------------------------------------------
# Configuration
# --------------------------------------------------

BUILD_ID="${1:-}"
SOURCE_BRANCH="${2:-}"

BACKEND_FILE="kubernetes/backend/deployment.yml"
FRONTEND_FILE="kubernetes/frontend/deployment.yml"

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

for file in "$BACKEND_FILE" "$FRONTEND_FILE"; do
    [[ -f "$file" ]] || error "Required manifest not found: $file"
done

# --------------------------------------------------
# Configure Git identity
# --------------------------------------------------

git config user.email "azure-pipeline@devops.local"
git config user.name "Azure DevOps Pipeline"

# --------------------------------------------------
# Stage manifest changes
# --------------------------------------------------

log "Staging updated Kubernetes manifests..."

git add "$BACKEND_FILE" "$FRONTEND_FILE"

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

log "Manifest changes successfully committed and pushed."
