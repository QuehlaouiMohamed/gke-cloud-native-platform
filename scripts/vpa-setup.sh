#git clone https://github.com/kubernetes/autoscaler.git
#cd autoscaler/vertical-pod-autoscaler/
#cd hack/
#./vpa-up.sh
#cd kustomize/autoscale
#kubectl apply -f vpa.yaml
#!/bin/bash
set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

AUTOSCALE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../microservices-demo/autoscale" && pwd)"
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deploying Vertical Pod Autoscalers (VPA)${NC}"
echo -e "${GREEN}========================================${NC}"

# Check kubectl
if ! command -v kubectl &> /dev/null; then
  echo -e "${RED}ERROR: kubectl is not installed${NC}"
  exit 1
fi

# Check if VPA CRDs exist
if kubectl get crd verticalpodautoscalers.autoscaling.k8s.io &> /dev/null; then
  echo -e "${GREEN}✓ VPA already installed${NC}"
else
  echo -e "${YELLOW}VPA not found. Installing...${NC}"

  TMP_DIR=$(mktemp -d)
  cd "$TMP_DIR"

  git clone https://github.com/kubernetes/autoscaler.git
  cd autoscaler/vertical-pod-autoscaler/hack

  ./vpa-up.sh

  cd "$ROOT_DIR"
  rm -rf "$TMP_DIR"

  echo -e "${GREEN}✓ VPA installed successfully${NC}"
fi

echo -e "${BLUE}Applying VPA configuration from $AUTOSCALE_DIR/vpa.yaml...${NC}"
kubectl apply -f "$AUTOSCALE_DIR/vpa.yaml"

echo -e "${GREEN}✓ VPA successfully deployed${NC}"

echo -e "\n${BLUE}Current VPA status:${NC}"
kubectl get vpa
