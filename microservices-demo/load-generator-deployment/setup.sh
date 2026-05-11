#!/bin/bash


# GCP Configuration


export GCP_userID="quehlaoui02_gmail_com"   

export GCP_privateKeyFile="$HOME/.ssh/gcp_key"

export TF_VAR_project="online-boutique-478809"

export TF_VAR_region="us-central1"
export TF_VAR_zone="us-central1-a"

export TF_VAR_ssh_user=$GCP_userID
export TF_VAR_ssh_key_path=$GCP_privateKeyFile

export SERVICE_NAME="deployment-key"
export GOOGLE_APPLICATION_CREDENTIALS="./${SERVICE_NAME}.json"

export TF_VAR_machine_type="e2-medium"

export TF_VAR_vm_count=1

export LOADGEN_SOURCE_PATH="../src/loadgenerator"

export FRONTEND_IP=$(kubectl get svc frontend-external -o jsonpath='{.status.loadBalancer.ingress[0].ip}')


export LOCUST_USERS=5000
export LOCUST_SPAWN_RATE=1


echo "Configuration loaded:"
echo "  - Project ID: ${TF_VAR_project}"
echo "  - Region: ${TF_VAR_region}"
echo "  - Zone: ${TF_VAR_zone}"
echo "  - User ID: ${GCP_userID}"
echo "  - Machine Type: ${TF_VAR_machine_type}"
