#!/bin/bash

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

echo -e "${YELLOW}========================================${NC}"
echo -e "${YELLOW}Destroying Load Generator Infrastructure${NC}"
echo -e "${YELLOW}========================================${NC}"

# Check if setup.sh has been sourced
if [ -z "$TF_VAR_project" ]; then
    echo -e "${RED}ERROR: Environment variables not set${NC}"
    echo -e "${YELLOW}Please run: source ./setup.sh${NC}"
    exit 1
fi

# Confirm destruction
echo -e "\n${RED}WARNING: This will destroy all created resources!${NC}"
echo -e "Project: ${TF_VAR_project}"
echo -e "Zone: ${TF_VAR_zone}"
read -p "Are you sure? (yes/no): " confirm

if [ "$confirm" != "yes" ]; then
    echo -e "${YELLOW}Destruction cancelled${NC}"
    exit 0
fi

# Destroy with Terraform
echo -e "\n${YELLOW}Running Terraform destroy...${NC}"
terraform destroy -auto-approve

if [ $? -eq 0 ]; then
    echo -e "${GREEN}✓ Infrastructure destroyed${NC}"
else
    echo -e "${RED}ERROR: Failed to destroy infrastructure${NC}"
    echo -e "${YELLOW}You may need to manually check and delete resources in GCP Console${NC}"
    exit 1
fi

# Clean up generated files
echo -e "\n${YELLOW}Cleaning up generated files...${NC}"

if [ -f hosts ]; then
    rm hosts
    echo -e "${GREEN}✓ Removed hosts file${NC}"
fi

if [ -f terraform.tfstate.backup ]; then
    rm terraform.tfstate.backup
    echo -e "${GREEN}✓ Removed Terraform backup${NC}"
fi

# Verify no instances remain
echo -e "\n${YELLOW}Verifying cleanup...${NC}"
remaining=$(gcloud compute instances list --filter="name~loadgen-vm" --format="value(name)" 2>/dev/null | wc -l)

if [ "$remaining" -eq 0 ]; then
    echo -e "${GREEN}✓ No load generator VMs found${NC}"
else
    echo -e "${RED}WARNING: Found $remaining VM(s) still running:${NC}"
    gcloud compute instances list --filter="name~loadgen-vm"
    echo -e "${YELLOW}You may want to delete them manually${NC}"
fi

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}Cleanup Complete!${NC}"
echo -e "${GREEN}========================================${NC}"
echo -e "\n${BLUE}Resources freed:${NC}"
echo -e "  ✓ Virtual Machines"
echo -e "  ✓ Firewall Rules"
echo -e "  ✓ Generated Files"
echo ""
```

### 9. **.gitignore**
```
# Terraform
.terraform/
*.tfstate
*.tfstate.backup
*.tfvars
.terraform.lock.hcl
terraform.tfstate.d/

# Ansible
hosts
*.retry

# SSH Keys
*.pem
*.key
id_rsa
id_rsa.pub

# Service Account Keys
*.json
deployment-key.json

# Python
__pycache__/
*.py[cod]
*$py.class
.Python

# OS
.DS_Store
Thumbs.db

# Logs
*.log

# Editor
.vscode/
.idea/
*.swp
*.swo
*~