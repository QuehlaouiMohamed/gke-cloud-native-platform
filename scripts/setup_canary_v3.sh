#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$ROOT_DIR/microservices-demo"
MODIFIED="$ROOT_DIR/scripts/delayed_main.go"
TARGET_MAIN="$REPO_ROOT/src/frontend/main.go"
CANARY_YAML="$REPO_ROOT/kustomize/frontend-canary.yaml"
DOCKERFILE="$REPO_ROOT/src/frontend/Dockerfile"
BUILD_CTX="$REPO_ROOT/src/frontend"

PROJECT="${PROJECT:-m2mosig}"
REGION="${REGION:-europe-west6}"
REPO="${REPO:-microservices-demo}"
IMAGE="${REGION}-docker.pkg.dev/${PROJECT}/${REPO}/frontend:v3"

for cmd in docker gcloud sed cp; do
  command -v "$cmd" >/dev/null 2>&1 || { echo "$cmd not found"; exit 1; }
done
[ -d "$REPO_ROOT" ] || { echo "repo root not found: $REPO_ROOT"; exit 1; }
[ -f "$MODIFIED" ] || { echo "modified file not found: $MODIFIED"; exit 1; }
[ -f "$TARGET_MAIN" ] || { echo "target main.go not found: $TARGET_MAIN"; exit 1; }
[ -f "$CANARY_YAML" ] || { echo "frontend-canary.yaml not found: $CANARY_YAML"; exit 1; }

TS="$(date +%s)"

# 1) Backup and replace main.go
if cmp -s "$MODIFIED" "$TARGET_MAIN"; then
  echo "main.go already matches delayed version; skipping copy"
else
  cp -p "$TARGET_MAIN" "${TARGET_MAIN}.bak.${TS}"
  cp -p "$MODIFIED" "$TARGET_MAIN"
  echo "Replaced main.go with delayed version (backup: ${TARGET_MAIN}.bak.${TS})"
fi

# 2) Update frontend-canary.yaml image tag (idempotent)
if grep -q "frontend:v3" "$CANARY_YAML"; then
  echo "frontend-canary.yaml already references frontend:v3"
else
  cp -p "$CANARY_YAML" "${CANARY_YAML}.bak.${TS}"
  # frontend:v2 -> frontend:v3
  sed -i "s|${REGION}-docker.pkg.dev/${PROJECT}/${REPO}/frontend:v2|${REGION}-docker.pkg.dev/${PROJECT}/${REPO}/frontend:v3|g" "$CANARY_YAML"
  if ! grep -q "frontend:v3" "$CANARY_YAML"; then
    sed -i 's|\(frontend\):v2|\1:v3|g' "$CANARY_YAML"
  fi
  if grep -q "frontend:v3" "$CANARY_YAML"; then
    echo "Updated frontend-canary.yaml -> frontend:v3 (backup: ${CANARY_YAML}.bak.${TS})"
  else
    echo "Failed to update frontend-canary.yaml" >&2
    exit 1
  fi
fi

# 3) Build image
echo "Building Docker image: $IMAGE"
docker build --platform linux/amd64 -t "$IMAGE" -f "$DOCKERFILE" "$BUILD_CTX"

# 4) Configure auth and push
echo "Configuring Docker auth for Artifact Registry (${REGION}-docker.pkg.dev)"
gcloud auth configure-docker "${REGION}-docker.pkg.dev" --project "${PROJECT}" --quiet

echo "Pushing image: $IMAGE"
docker push "$IMAGE"

echo "Done: image pushed as $IMAGE"
