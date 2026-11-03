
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

# Escape dots for use in regular expressions
BACKEND_IMAGE_REGEX="${BACKEND_IMAGE//./\\.}"
FRONTEND_IMAGE_REGEX="${FRONTEND_IMAGE//./\\.}"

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
    local image_regex="$2"
    local image_name="$3"
    local count

    count=$(grep -Ec \
        "^[[:space:]]*image:[[:space:]]*${image_regex}:[^[:space:]#]+" \
        "$file" || true)

    if [[ "$count" -ne 1 ]]; then
        error "Expected exactly one $image_name image reference in $file; found $count."
    fi

    log "$image_name image reference validated."
}

log "Validating frontend and backend image references..."

validate_image "$BACKEND_FILE" "$BACKEND_IMAGE_REGEX" "Backend"
validate_image "$FRONTEND_FILE" "$FRONTEND_IMAGE_REGEX" "Frontend"

# --------------------------------------------------
# Validate database image
# --------------------------------------------------

log "Checking database image..."

if ! grep -Eq \
    '^[[:space:]]*image:[[:space:]]*mysql:8\.0([[:space:]]|$|#)' \
    "$DATABASE_FILE"; then

    error "Expected MySQL image mysql:8.0 was not found."
fi

log "Database image validated."

# --------------------------------------------------
# Update image tags
# --------------------------------------------------

log "Updating backend image tag..."

sed -i -E \
    "s|(${BACKEND_IMAGE_REGEX}:)[^[:space:]#]+|\1${BUILD_ID}|" \
    "$BACKEND_FILE"

log "Updating frontend image tag..."

sed -i -E \
    "s|(${FRONTEND_IMAGE_REGEX}:)[^[:space:]#]+|\1${BUILD_ID}|" \
    "$FRONTEND_FILE"

# --------------------------------------------------
# Verify updated image references
# --------------------------------------------------

log "Verifying updated image tags..."

EXPECTED_BACKEND="${BACKEND_IMAGE}:${BUILD_ID}"
EXPECTED_FRONTEND="${FRONTEND_IMAGE}:${BUILD_ID}"

EXPECTED_BACKEND_REGEX="${EXPECTED_BACKEND//./\\.}"
EXPECTED_FRONTEND_REGEX="${EXPECTED_FRONTEND//./\\.}"

if ! grep -Eq \
    "^[[:space:]]*image:[[:space:]]*${EXPECTED_BACKEND_REGEX}[[:space:]]*(#.*)?$" \
    "$BACKEND_FILE"; then

    error "Backend image verification failed. Expected: $EXPECTED_BACKEND"
fi

log "Backend image verification passed."

if ! grep -Eq \
    "^[[:space:]]*image:[[:space:]]*${EXPECTED_FRONTEND_REGEX}[[:space:]]*(#.*)?$" \
    "$FRONTEND_FILE"; then

    error "Frontend image verification failed. Expected: $EXPECTED_FRONTEND"
fi

log "Frontend image verification passed."

# --------------------------------------------------
# Verify database image remains unchanged
# --------------------------------------------------

if ! grep -Eq \
    '^[[:space:]]*image:[[:space:]]*mysql:8\.0([[:space:]]|$|#)' \
    "$DATABASE_FILE"; then

    error "Database image changed unexpectedly."
fi

log "Database image remains unchanged."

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
