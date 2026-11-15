
#!/usr/bin/env bash

set -Eeuo pipefail

# --------------------------------------------------
# Configuration
# --------------------------------------------------

ACR="elitebookacr2026srijan.azurecr.io"
BUILD_ID="${1:-}"

DEV_OVERLAY_FILE="kubernetes/overlays/dev/kustomization.yaml"

BACKEND_IMAGE="${ACR}/backend"
FRONTEND_IMAGE="${ACR}/frontend"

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

# --------------------------------------------------
# Validate build ID
# --------------------------------------------------

log "Validating build ID..."

if [[ -z "$BUILD_ID" ]]; then
    error "Build ID is missing. Usage: $0 <BUILD_ID>"
fi

if [[ ! "$BUILD_ID" =~ ^[0-9]+$ ]]; then
    error "Invalid build ID: '$BUILD_ID'. Expected a numeric Azure DevOps Build ID."
fi

log "Build ID validated: $BUILD_ID"

# --------------------------------------------------
# Validate required file
# --------------------------------------------------

log "Checking Kustomize overlay..."

[[ -f "$DEV_OVERLAY_FILE" ]] || error "Required file not found: $DEV_OVERLAY_FILE"

log "Development overlay file exists."

# --------------------------------------------------
# Validate image references
# --------------------------------------------------

log "Validating backend and frontend image definitions..."

BACKEND_COUNT=$(grep -Fc "name: ${BACKEND_IMAGE}" "$DEV_OVERLAY_FILE" || true)
FRONTEND_COUNT=$(grep -Fc "name: ${FRONTEND_IMAGE}" "$DEV_OVERLAY_FILE" || true)

if [[ "$BACKEND_COUNT" -ne 1 ]]; then
    error "Expected exactly one backend image definition; found $BACKEND_COUNT."
fi

if [[ "$FRONTEND_COUNT" -ne 1 ]]; then
    error "Expected exactly one frontend image definition; found $FRONTEND_COUNT."
fi

log "Backend and frontend image definitions validated."

# --------------------------------------------------
# Validate image tags
# --------------------------------------------------

log "Validating existing image tags..."

TAG_COUNT=$(grep -Ec '^[[:space:]]*newTag:[[:space:]]*"[0-9]+"[[:space:]]*$' "$DEV_OVERLAY_FILE" || true)

if [[ "$TAG_COUNT" -ne 2 ]]; then
    error "Expected exactly two numeric newTag entries; found $TAG_COUNT."
fi

log "Both image tags validated."

# --------------------------------------------------
# Update image tags
# --------------------------------------------------

log "Updating backend and frontend image tags..."

sed -i -E \
    's/^([[:space:]]*newTag:[[:space:]]*")[0-9]+("[[:space:]]*)$/\1'"${BUILD_ID}"'\2/' \
    "$DEV_OVERLAY_FILE"

# --------------------------------------------------
# Verify updated image tags
# --------------------------------------------------

log "Verifying updated image tags..."

UPDATED_TAG_COUNT=$(grep -Ec "^[[:space:]]*newTag:[[:space:]]*\"${BUILD_ID}\"[[:space:]]*$" "$DEV_OVERLAY_FILE" || true)

if [[ "$UPDATED_TAG_COUNT" -ne 2 ]]; then
    error "Image tag verification failed. Expected two tags with Build ID: $BUILD_ID"
fi

log "Backend and frontend image tag verification passed."

# --------------------------------------------------
# Validate final Kustomize output
# --------------------------------------------------

log "Validating Kustomize build..."

if ! kubectl kustomize kubernetes/overlays/dev > /dev/null; then
    error "Kustomize validation failed."
fi

log "Kustomize validation passed."

# --------------------------------------------------
# Display final result
# --------------------------------------------------

log "Image update completed successfully."

echo
echo "Updated image tags:"

grep -E 'newTag:' "$DEV_OVERLAY_FILE"

echo
log "All validations passed."
