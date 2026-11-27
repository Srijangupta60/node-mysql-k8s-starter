
#!/usr/bin/env bash

set -Eeuo pipefail

# --------------------------------------------------
# Configuration
# --------------------------------------------------

ACR="elitebookacr2026srijan.azurecr.io"
BUILD_ID="${1:-}"

ENVIRONMENTS=("dev" "qe" "prod")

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
# Validate Build ID
# --------------------------------------------------

if [[ ! "$BUILD_ID" =~ ^[0-9]+$ ]]; then
    error "Invalid or missing Build ID."
fi

log "Processing Build ID: $BUILD_ID"

# --------------------------------------------------
# Update all environment overlays
# --------------------------------------------------

for ENV in "${ENVIRONMENTS[@]}"; do

    FILE="kubernetes/overlays/${ENV}/kustomization.yaml"
    TAG="${ENV}-${BUILD_ID}"

    log "Processing ${ENV} environment..."

    [[ -f "$FILE" ]] || error "Overlay not found: $FILE"

    BACKEND_COUNT=$(grep -Fc "name: ${BACKEND_IMAGE}" "$FILE" || true)
    FRONTEND_COUNT=$(grep -Fc "name: ${FRONTEND_IMAGE}" "$FILE" || true)

    [[ "$BACKEND_COUNT" -eq 1 ]] ||
        error "Expected exactly one backend image definition in $FILE"

    [[ "$FRONTEND_COUNT" -eq 1 ]] ||
        error "Expected exactly one frontend image definition in $FILE"

    TAG_COUNT=$(grep -Ec '^[[:space:]]*newTag:[[:space:]]*"[0-9]+"[[:space:]]*$' "$FILE" || true)

    [[ "$TAG_COUNT" -eq 2 ]] ||
        error "Expected exactly two numeric image tags in $FILE"

    # Update both image tags for this environment
    sed -i -E \
        's/^([[:space:]]*newTag:[[:space:]]*")[0-9]+("[[:space:]]*)$/\1'"${TAG}"'\2/' \
        "$FILE"

    # Verify updated tags
    UPDATED_TAG_COUNT=$(grep -Fc "newTag: \"${TAG}\"" "$FILE" || true)

    [[ "$UPDATED_TAG_COUNT" -eq 2 ]] ||
        error "Tag verification failed in $FILE"

    # Validate Kustomize output
    if ! kubectl kustomize "kubernetes/overlays/${ENV}" > /dev/null; then
        error "Kustomize validation failed for ${ENV}"
    fi

    log "${ENV} updated successfully with tag ${TAG}"

done

# --------------------------------------------------
# Final result
# --------------------------------------------------

echo
log "All environment image tags updated successfully."

for ENV in "${ENVIRONMENTS[@]}"; do
    echo
    echo "${ENV^^}:"
    grep -E 'newTag:' "kubernetes/overlays/${ENV}/kustomization.yaml"
done

echo
log "All Kustomize validations passed."
