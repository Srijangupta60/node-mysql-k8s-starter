
#!/usr/bin/env bash

set -Eeuo pipefail

# --------------------------------------------------
# Configuration
# --------------------------------------------------

ACR="elitebookacr2026srijan.azurecr.io"
BUILD_ID="${1:-}"

BACKEND_FILE="kubernetes/backend/deployment.yml"
FRONTEND_FILE="kubernetes/frontend/deployment.yml"
DATABASE_FILE="kubernetes/database/statefulset.yml"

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

trap 'error "Script failed at line $LINENO."' ERR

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
# Validate required files
# --------------------------------------------------

log "Checking Kubernetes manifest files..."

for file in "$BACKEND_FILE" "$FRONTEND_FILE" "$DATABASE_FILE"; do
    [[ -f "$file" ]] || error "Required manifest not found: $file"
done

log "All required manifest files exist."

# --------------------------------------------------
# Validate image references
# --------------------------------------------------

validate_image() {
    local file="$1"
    local expected_image="$2"
    local count

    count=$(grep -Ec "^[[:space:]]*image:[[:space:]]*${expected_image//./\\.}:" "$file" || true)

    if [[ "$count" -ne 1 ]]; then
        error "Expected exactly one image reference for $expected_image in $file; found $count."
    fi
}

log "Validating frontend and backend image references..."

validate_image "$BACKEND_FILE" "$BACKEND_IMAGE"
validate_image "$FRONTEND_FILE" "$FRONTEND_IMAGE"

# --------------------------------------------------
# Validate database image remains unchanged
# --------------------------------------------------

log "Checking database image..."

if ! grep -Eq '^[[:space:]]*image:[[:space:]]*mysql:8\.0([[:space:]]|$)' "$DATABASE_FILE"; then
    error "Expected MySQL image mysql:8.0 was not found. Database manifest will not be modified."
fi

# --------------------------------------------------
# Update image tags
# --------------------------------------------------

log "Updating backend image tag..."

sed -i -E \
    "s|(${BACKEND_IMAGE//./\\.}:)[^[:space:]]+|\1${BUILD_ID}|" \
    "$BACKEND_FILE"

log "Updating frontend image tag..."

sed -i -E \
    "s|(${FRONTEND_IMAGE//./\\.}:)[^[:space:]]+|\1${BUILD_ID}|" \
    "$FRONTEND_FILE"

# --------------------------------------------------
# Verify updated image references
# --------------------------------------------------

log "Verifying updated image tags..."

EXPECTED_BACKEND="${BACKEND_IMAGE}:${BUILD_ID}"
EXPECTED_FRONTEND="${FRONTEND_IMAGE}:${BUILD_ID}"

grep -Fxq "          image: ${EXPECTED_BACKEND}" "$BACKEND_FILE" \
    || error "Backend image verification failed."

grep -Fxq "          image: ${EXPECTED_FRONTEND}" "$FRONTEND_FILE" \
    || error "Frontend image verification failed."

# Verify MySQL image was not modified
if ! grep -Eq '^[[:space:]]*image:[[:space:]]*mysql:8\.0([[:space:]]|$)' "$DATABASE_FILE"; then
    error "Database image changed unexpectedly."
fi

# --------------------------------------------------
# Display final result
# --------------------------------------------------

log "Image update completed successfully."

echo
echo "Updated image references:"
grep -E '^[[:space:]]*image:' "$BACKEND_FILE"
grep -E '^[[:space:]]*image:' "$FRONTEND_FILE"
grep -E '^[[:space:]]*image:' "$DATABASE_FILE"

echo
log "All validations passed."
