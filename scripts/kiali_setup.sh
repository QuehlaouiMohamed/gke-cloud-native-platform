#!/usr/bin/env bash
set -euo pipefail

ISTIO_VERSION="1.28.2"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$ROOT_DIR/microservices-demo"
KUSTOMIZE_DIR="$REPO_ROOT/kustomize"

# Download Istio
echo "Downloading Istio $ISTIO_VERSION..."
curl -L https://istio.io/downloadIstio | ISTIO_VERSION=${ISTIO_VERSION} sh -

ISTIO_DIR="$PWD/istio-${ISTIO_VERSION}"
ISTIOCTL="$ISTIO_DIR/bin/istioctl"

# Make sure istioctl is executable
chmod +x "$ISTIOCTL"

echo "Installing Istio using istioctl..."
"$ISTIOCTL" install --set profile=demo -y

echo "Waiting for Istio pods to become ready..."
kubectl -n istio-system rollout status deployment/istiod
kubectl -n istio-system rollout status deployment/istio-ingressgateway

# Label default namespace for automatic sidecar injection
echo "Labeling 'default' namespace for Istio sidecar injection..."
kubectl label namespace default istio-injection=enabled --overwrite

# Install Kiali
echo "Installing Kiali from Istio addons..."
kubectl apply -f "$ISTIO_DIR/samples/addons/kiali.yaml"

# Install Prometheus and Grafana
kubectl apply -f "$ISTIO_DIR/samples/addons/prometheus.yaml"
kubectl apply -f "$ISTIO_DIR/samples/addons/grafana.yaml"

echo "Waiting for Kiali to roll out..."
kubectl -n istio-system rollout status deployment/kiali

echo "Waiting for Prometheus to roll out..."
kubectl -n istio-system rollout status deployment/prometheus

echo "Waiting for Grafana to roll out..."
kubectl -n istio-system rollout status deployment/grafana

echo "Recreating pods..."
kubectl delete -k "$KUSTOMIZE_DIR"
kubectl apply -k "$KUSTOMIZE_DIR"

echo ""
echo "=============================================="
echo "Istio + Kiali installation complete!"
echo ""
echo "You can now run Kiali dashboard with:"
echo "  istioctl dashboard kiali"
echo ""
echo "Or manually port-forward:"
echo "  kubectl -n istio-system port-forward svc/kiali 20001:20001"
echo "  https://localhost:20001/"
echo "=============================================="
