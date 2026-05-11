#cd kustomize/autoscale
#kubectl apply -f hpa.yaml
#!/bin/bash
set -e

GREEN='\033[0;32m'
RED='\033[0;31m'
BLUE='\033[0;34m'
NC='\033[0m'

# Path to autoscale folder
AUTOSCALE_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../microservices-demo/autoscale" && pwd)"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deploying Horizontal Pod Autoscalers (HPA)${NC}"
echo -e "${GREEN}========================================${NC}"

# Check kubectl
if ! command -v kubectl &> /dev/null; then
  echo -e "${RED}ERROR: kubectl is not installed${NC}"
  exit 1
fi

echo -e "${BLUE}Applying HPA configuration from $AUTOSCALE_DIR/hpa.yaml...${NC}"
kubectl apply -f "$AUTOSCALE_DIR/hpa.yaml"

echo -e "${GREEN}✓ HPA successfully deployed${NC}"

echo -e "\n${BLUE}Current HPA status:${NC}"
kubectl get hpa
