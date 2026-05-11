#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$ROOT_DIR/microservices-demo"
KUSTOMIZE_DIR="$REPO_ROOT/kustomize"

# Config
PROJECT="${PROJECT:-online-boutique-478809}"
REGION="${REGION:-us-central1-a}"
CLUSTER_NAME="${CLUSTER_NAME:-online-boutique}"

# Preconditions
command -v gcloud >/dev/null 2>&1 || { echo "gcloud not found"; exit 1; }
command -v kubectl >/dev/null 2>&1 || { echo "kubectl not found"; exit 1; }
command -v kustomize >/dev/null 2>&1 || { echo "kustomize not found"; exit 1; }
[ -d "$KUSTOMIZE_DIR" ] || { echo "kustomize dir not found: $KUSTOMIZE_DIR"; exit 1; }

cd "$KUSTOMIZE_DIR"

echo "1/5 - Ensure GKE cluster '${CLUSTER_NAME}' exists"
if gcloud container clusters list --filter="name=${CLUSTER_NAME}" --format="value(name)" --project "${PROJECT}" | grep -q "^${CLUSTER_NAME}$"; then
  echo "  cluster already exists"
else
  echo "  creating cluster ${CLUSTER_NAME} (using gcloud defaults for zone/region)..."
  gcloud container clusters create "${CLUSTER_NAME}" --project "${PROJECT}" --quiet
fi

echo "2/5 - Get cluster credentials"
gcloud container clusters get-credentials "${CLUSTER_NAME}" --project "${PROJECT}" --quiet --zone "${REGION}"

echo "3/5 - Ensure kustomization has required patches"
add_patch_if_missing() {
  local p="$1"
  if grep -Fq "$p" kustomization.yaml; then
    echo "  patch $p already present"
  else
    echo "  adding patch $p"
    kustomize edit add patch --path "$p"
  fi
}

add_patch_if_missing "patch-remove-loadgenerator.yaml"
add_patch_if_missing "patch-remove-loadgenerator-sa.yaml"
add_patch_if_missing "patch-adservice-resources.yaml"
add_patch_if_missing "patch-recommendationservice-resources.yaml"

echo "4/5 - Apply kustomize overlay"
kubectl apply -k .

echo "5/5 - Show pods"
kubectl get pods

echo
