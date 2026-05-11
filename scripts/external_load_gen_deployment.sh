#!/bin/bash
set -e

# ========================================
# External Load Generator Deployment
# (Headless / Stress Mode)
# ========================================

# Resolve paths
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
LOADGEN_DIR="$ROOT_DIR/microservices-demo/load-generator-deployment"

SETUP_SCRIPT="$LOADGEN_DIR/setup.sh"
DEPLOY_SCRIPT="$LOADGEN_DIR/deploy.sh"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deploying External Load Generator${NC}"
echo -e "${GREEN}========================================${NC}"

# Check scripts
if [ ! -f "$SETUP_SCRIPT" ] || [ ! -f "$DEPLOY_SCRIPT" ]; then
  echo -e "${RED}ERROR: setup.sh or deploy.sh not found${NC}"
  exit 1
fi

# Source setup
echo -e "${BLUE}Sourcing setup.sh...${NC}"
cd "$LOADGEN_DIR"
source ./setup.sh

# Load generator configuration (headless)
export HEADLESS=true
export LOADGEN_HEADLESS=true
export USERS=5000
export RATE=50

echo -e "${BLUE}Load Generator configuration:${NC}"
echo -e "  HEADLESS=true"
echo -e "  USERS=$USERS"
echo -e "  RATE=$RATE"

# Deploy
echo -e "${YELLOW}Launching deployment...${NC}"
./deploy.sh

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}External Load Generator deployed!${NC}"
echo -e "${GREEN}========================================${NC}"
