#!/bin/bash

# ========================================
# Load Generator Deployment
# ========================================

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Load Generator Deployment${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if setup.sh has been sourced
if [ -z "$GCP_userID" ] || [ -z "$TF_VAR_project" ]; then
    echo -e "${RED}ERROR: Environment variables not set${NC}"
    echo -e "${YELLOW}Please run: source ./setup.sh${NC}"
    exit 1
fi

echo -e "\n${BLUE}Configuration:${NC}"
echo -e "  Project: ${TF_VAR_project}"
echo -e "  Zone: ${TF_VAR_zone}"
echo -e "  User: ${GCP_userID}"
echo -e "  Machine Type: ${TF_VAR_machine_type}"

# Check prerequisites
echo -e "\n${YELLOW}[1/6] Checking prerequisites...${NC}"
for cmd in terraform ansible kubectl gcloud; do
    if ! command -v $cmd &> /dev/null; then
        echo -e "${RED}ERROR: $cmd is not installed${NC}"
        exit 1
    fi
done
echo -e "${GREEN}✓ All prerequisites met${NC}"

# Get frontend IP
echo -e "\n${YELLOW}[2/6] Getting frontend external IP...${NC}"
export FRONTEND_IP=$(kubectl get service frontend-external -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)

if [ -z "$FRONTEND_IP" ]; then
    echo -e "${RED}ERROR: Could not get frontend IP${NC}"
    echo -e "${YELLOW}Make sure the Online Boutique is deployed with service 'frontend-external'${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Frontend IP: $FRONTEND_IP${NC}"

# Generate SSH key if needed
if [ ! -f "$GCP_privateKeyFile" ]; then
    echo -e "\n${YELLOW}Generating SSH key...${NC}"
    ssh-keygen -t rsa -b 4096 -f "$GCP_privateKeyFile" -N ""
    echo -e "${GREEN}✓ SSH key generated${NC}"
fi

# Add SSH key to ssh-agent
echo -e "\n${YELLOW}[3/6] Configuring SSH...${NC}"
eval $(ssh-agent -s) > /dev/null
ssh-add "$GCP_privateKeyFile" 2>/dev/null
echo -e "${GREEN}✓ SSH configured${NC}"

# Deploy infrastructure with Terraform
echo -e "\n${YELLOW}[4/6] Deploying infrastructure with Terraform...${NC}"

# Check if Terraform is initialized
if [ ! -d ".terraform" ]; then
    echo -e "${YELLOW}Initializing Terraform...${NC}"
    terraform init
fi

terraform apply -auto-approve

if [ $? -ne 0 ]; then
    echo -e "${RED}ERROR: Terraform deployment failed${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Infrastructure deployed${NC}"

# Generate Ansible inventory
echo -e "\n${YELLOW}[5/6] Generating Ansible inventory...${NC}"
./parse-tf-state.py

if [ $? -ne 0 ]; then
    echo -e "${RED}ERROR: Failed to generate Ansible inventory${NC}"
    exit 1
fi

# Get VM IP for later use
VM_IP=$(terraform output -json vm_public_ips | jq -r '.[0]')
echo -e "${GREEN}✓ VM IP: $VM_IP${NC}"

# Wait for SSH to be ready
echo -e "\n${YELLOW}Waiting for SSH to be ready...${NC}"
max_attempts=20
attempt=0
while [ $attempt -lt $max_attempts ]; do
    if ssh -o StrictHostKeyChecking=no -o ConnectTimeout=5 -o BatchMode=yes \
       ${GCP_userID}@${VM_IP} "echo 'SSH ready'" &> /dev/null; then
        echo -e "${GREEN}✓ SSH is ready${NC}"
        break
    fi
    attempt=$((attempt + 1))
    echo -e "  Attempt $attempt/$max_attempts..."
    sleep 10
done

if [ $attempt -eq $max_attempts ]; then
    echo -e "${RED}ERROR: SSH connection timeout${NC}"
    echo -e "${YELLOW}Try connecting manually: ssh ${GCP_userID}@${VM_IP}${NC}"
    exit 1
fi

# Install Docker with Ansible
echo -e "\n${YELLOW}[6/6] Installing Docker...${NC}"
ansible-playbook -i ./hosts install_docker.yml

if [ $? -ne 0 ]; then
    echo -e "${RED}ERROR: Docker installation failed${NC}"
    exit 1
fi
echo -e "${GREEN}✓ Docker installed${NC}"

# Deploy load generator
echo -e "\n${YELLOW}Deploying load generator...${NC}"
ansible-playbook -i ./hosts deploy_loadgen.yml

if [ $? -ne 0 ]; then
    echo -e "${RED}ERROR: Load generator deployment failed${NC}"
    exit 1
fi

# Success
echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}Deployment Completed Successfully!${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "\n${BLUE}Access Information:${NC}"

if [ "${HEADLESS}" != "true" ]; then
    echo -e "  Locust UI:  ${GREEN}http://${VM_IP}:8089${NC}"
else
    echo -e "  Locust is running in headless mode."
fi

echo -e "  SSH:        ${GREEN}ssh ${GCP_userID}@${VM_IP}${NC}"
echo -e "  Frontend:   ${GREEN}http://${FRONTEND_IP}${NC}"

echo -e "\n${BLUE}Useful Commands:${NC}"
echo -e "  View logs:  ${YELLOW}ssh ${GCP_userID}@${VM_IP} 'docker logs -f load-generator'${NC}"
echo -e "  Restart:    ${YELLOW}ssh ${GCP_userID}@${VM_IP} 'docker restart load-generator'${NC}"
echo -e "  Destroy:    ${YELLOW}./destroy.sh${NC}"
echo ""
