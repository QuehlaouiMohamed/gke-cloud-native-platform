#!/usr/bin/env bash
set -euo pipefail

# Config
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$ROOT_DIR/microservices-demo"
TEMPLATE="$REPO_ROOT/src/frontend/templates/home.html"
DOCKERFILE="$REPO_ROOT/src/frontend/Dockerfile"
BUILD_CTX="$REPO_ROOT/src/frontend"

PROJECT="m2mosig"
REGION="europe-west6"
REPO="microservices-demo"
IMAGE="${REGION}-docker.pkg.dev/${PROJECT}/${REPO}/frontend:v2"

# Preconditions
command -v docker >/dev/null 2>&1 || { echo "docker not found"; exit 1; }
command -v gcloud >/dev/null 2>&1 || { echo "gcloud not found"; exit 1; }
[ -d "$REPO_ROOT" ] || { echo "repo root not found: $REPO_ROOT"; exit 1; }

echo "1/6 - Ensure Artifact Registry repository exists: ${REPO} in ${REGION} (project ${PROJECT})"
gcloud services enable artifactregistry.googleapis.com --project "${PROJECT}" --quiet || true

if gcloud artifacts repositories describe "${REPO}" --location="${REGION}" --project="${PROJECT}" >/dev/null 2>&1; then
  echo "  repository already exists"
else
  echo "  creating repository..."
  gcloud artifacts repositories create "${REPO}" \
    --repository-format=docker \
    --location="${REGION}" \
    --description="Docker repo for microservices-demo images" \
    --project="${PROJECT}"
fi

echo "2/6 - Patch home template (idempotent)"
if grep -Fq 'Hot Products [Canary Release]' "${TEMPLATE}"; then
  echo "  already contains Canary tag, skipping edit"
else
  sed -i '0,/Hot Products/s//Hot Products [Canary Release]/' "${TEMPLATE}"
  echo "  patched ${TEMPLATE}"
fi

echo "3/6 - Build Docker image: ${IMAGE}"
docker build --platform linux/amd64 -t "${IMAGE}" -f "${DOCKERFILE}" "${BUILD_CTX}"

echo "4/6 - Configure Docker auth for Artifact Registry"
gcloud auth configure-docker "${REGION}-docker.pkg.dev" --project "${PROJECT}" --quiet

echo "5/6 - Push image to Artifact Registry"
docker push "${IMAGE}"

echo "6/6 - Done. Image pushed: ${IMAGE}"
