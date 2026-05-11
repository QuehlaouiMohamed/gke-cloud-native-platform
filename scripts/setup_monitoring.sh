#kubectl create namespace monitoring
#helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
#helm repo update
#helm install prometheus \
#  prometheus-community/kube-prometheus-stack \
#  --namespace monitoring \
#  --set grafana.enabled=true \
#  --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false \
#  --set prom²etheus.prometheusSpec.ruleSelectorNilUsesHelmValues=false

#!/bin/bash
set -e

# ========================================
# Monitoring Stack Deployment
# Prometheus + Grafana
# ========================================


echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Monitoring Stack Deployment${NC}"
echo -e "${GREEN}========================================${NC}"

# Resolve paths
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# ----------------------------------------
# 1. Check kubectl
# ----------------------------------------
if ! command -v kubectl &> /dev/null; then
  echo -e "${RED}ERROR: kubectl is not installed${NC}"
  exit 1
fi

# ----------------------------------------
# 2. Install Helm if needed
# ----------------------------------------
if ! command -v helm &> /dev/null; then
  echo -e "${YELLOW}Helm not found. Installing Helm...${NC}"

  curl -fsSL https://raw.githubusercontent.com/helm/helm/main/scripts/get-helm-3 | bash

  echo -e "${GREEN}✓ Helm installed${NC}"
else
  echo -e "${GREEN}✓ Helm already installed${NC}"
fi

# ----------------------------------------
# 3. Create monitoring namespace
# ----------------------------------------
if ! kubectl get namespace monitoring &> /dev/null; then
  echo -e "${YELLOW}Creating namespace 'monitoring'...${NC}"
  kubectl create namespace monitoring
else
  echo -e "${GREEN}✓ Namespace 'monitoring' already exists${NC}"
fi

# ----------------------------------------
# 4. Add Prometheus Helm repo
# ----------------------------------------
echo -e "${YELLOW}Adding Prometheus community Helm repository...${NC}"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts
helm repo update

# ----------------------------------------
# 5. Install kube-prometheus-stack
# ----------------------------------------
if helm status prometheus -n monitoring &> /dev/null; then
  echo -e "${GREEN}✓ kube-prometheus-stack already installed${NC}"
else
  echo -e "${YELLOW}Installing kube-prometheus-stack...${NC}"

  helm install prometheus prometheus-community/kube-prometheus-stack \
    --namespace monitoring \
    --set grafana.enabled=true \
    --set prometheus.prometheusSpec.serviceMonitorSelectorNilUsesHelmValues=false \
    --set prometheus.prometheusSpec.ruleSelectorNilUsesHelmValues=false

  echo -e "${GREEN}✓ Monitoring stack installed${NC}"
fi

# ----------------------------------------
# 6. Display access instructions
# ----------------------------------------
echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}Monitoring Stack Ready${NC}"
echo -e "${GREEN}========================================${NC}"

echo -e "\n${BLUE}Grafana access:${NC}"
echo -e "  kubectl port-forward -n monitoring svc/prometheus-grafana 3000:80"

echo -e "\n${BLUE}Prometheus access:${NC}"
echo -e "  kubectl port-forward -n monitoring svc/prometheus-kube-prometheus-prometheus 9090:9090"

echo -e "\n${BLUE}Grafana credentials:${NC}"
echo -e "  Username: admin"
echo -e "  Password:"
echo -e "    kubectl get secret -n monitoring prometheus-grafana \\"
echo -e "      -o jsonpath='{.data.admin-password}' | base64 --decode"

echo -e "\n${YELLOW}NOTE:${NC}"
echo -e "Run the port-forward commands in separate terminals."
