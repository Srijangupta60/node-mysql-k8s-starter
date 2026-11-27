
#!/usr/bin/env bash

set -Eeuo pipefail

ACR="elitebookacr2026srijan.azurecr.io"
BUILD_ID="${1:-}"

DEPLOY_DEV="${2:-false}"
DEPLOY_QE="${3:-false}"
DEPLOY_PROD="${4:-false}"

BACKEND_IMAGE="${ACR}/backend"
FRONTEND_IMAGE="${ACR}/frontend"

log() {
    echo "[INFO] $*"
}

error() {
    echo "[ERROR] $*" >&2
    exit 1
}

# Validate Build ID
[[ "$BUILD_ID" =~ ^[0-9]+$ ]] ||
    error "Invalid or missing Build ID."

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

log "Processing Build ID: $BUILD_ID"

for ENV in dev qe prod; do

    case "$ENV" in
        dev)  SELECTED="$DEPLOY_DEV" ;;
        qe)   SELECTED="$DEPLOY_QE" ;;
        prod) SELECTED="$DEPLOY_PROD" ;;
    esac

    if [[ "$SELECTED" != "true" ]]; then
        log "Skipping $ENV environment."
        continue
    fi

    FILE="kubernetes/overlays/${ENV}/kustomization.yaml"
    TAG="${ENV}-${BUILD_ID}"

    log "Updating $ENV environment with tag $TAG"

    [[ -f "$FILE" ]] ||
        error "Overlay not found: $FILE"

    BACKEND_COUNT=$(grep -Fc "name: ${BACKEND_IMAGE}" "$FILE" || true)
    FRONTEND_COUNT=$(grep -Fc "name: ${FRONTEND_IMAGE}" "$FILE" || true)

    [[ "$BACKEND_COUNT" -eq 1 ]] ||
        error "Expected exactly one backend image definition in $FILE"

    [[ "$FRONTEND_COUNT" -eq 1 ]] ||
        error "Expected exactly one frontend image definition in $FILE"

    TAG_COUNT=$(grep -Ec '^[[:space:]]*newTag:[[:space:]]*"[^"]+"[[:space:]]*$' "$FILE" || true)

    [[ "$TAG_COUNT" -eq 2 ]] ||
        error "Expected exactly two image tags in $FILE"

    sed -i -E \
        's|^([[:space:]]*newTag:[[:space:]]*")[^"]+("[[:space:]]*)$|\1'"${TAG}"'\2|' \
        "$FILE"

    UPDATED_TAG_COUNT=$(grep -Fc "newTag: \"${TAG}\"" "$FILE" || true)

    [[ "$UPDATED_TAG_COUNT" -eq 2 ]] ||
        error "Tag verification failed in $FILE"

    kubectl kustomize "kubernetes/overlays/${ENV}" > /dev/null ||
        error "Kustomize validation failed for $ENV"

    log "$ENV overlay updated and validated successfully."

done

echo
log "Selected environment overlays updated successfully."
