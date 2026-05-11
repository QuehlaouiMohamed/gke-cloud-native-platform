#!/bin/bash
set -e

# ========================================
# Locust UI Deployment (Interactive Mode)
# ========================================

# Resolve paths
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"
LOADGEN_DIR="$ROOT_DIR/microservices-demo/load-generator-deployment"

SETUP_SCRIPT="$LOADGEN_DIR/setup.sh"
DEPLOY_SCRIPT="$LOADGEN_DIR/deploy.sh"

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deploying Locust UI (Non-Headless)${NC}"
echo -e "${GREEN}========================================${NC}"

# Check required files
if [ ! -f "$SETUP_SCRIPT" ] || [ ! -f "$DEPLOY_SCRIPT" ]; then
  echo -e "${RED}ERROR: setup.sh or deploy.sh not found${NC}"
  exit 1
fi

# Move to load generator directory
cd "$LOADGEN_DIR"

echo -e "${BLUE}Sourcing setup.sh...${NC}"
source ./setup.sh

# Locust UI configuration
export HEADLESS=false
export USERS=50
export RATE=1

echo -e "${BLUE}Locust configuration:${NC}"
echo -e "  HEADLESS=false"
echo -e "  USERS=$USERS"
echo -e "  RATE=$RATE"

echo -e "${YELLOW}Starting deployment...${NC}"
./deploy.sh

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Locust UI deployed successfully!${NC}"
echo -e "${GREEN}========================================${NC}"
