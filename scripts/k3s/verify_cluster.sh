#!/bin/bash

# Colors for output
GREEN='\033[0;32m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo -e "${GREEN}Starting Cluster Verification...${NC}"
echo "----------------------------------------"

# 1. NODE STATUS CHECK

echo -n "Checking Node Status... "
# We verify that we have at least 3 nodes in 'Ready' state
NODE_COUNT=$(sudo kubectl get nodes | grep -c "Ready")

if [ "$NODE_COUNT" -ge 3 ]; then
    echo -e "${GREEN}[PASS]${NC} Found $NODE_COUNT Active Nodes."
else
    echo -e "${RED}[FAIL]${NC} Found only $NODE_COUNT nodes. Expected 3."
    sudo kubectl get nodes
    exit 1
fi

# 2. DEPLOYMENT CONTROLLER TEST (Scheduler)

echo -n "Testing Deployment Controller (Creating Nginx)... "
# Create a deployment with 3 replicas
sudo kubectl create deployment nginx-test --image=nginx --replicas=3 > /dev/null 2>&1

# Wait for pods to be ready (Timeout 60s)
if sudo kubectl rollout status deployment/nginx-test --timeout=60s > /dev/null 2>&1; then
    echo -e "${GREEN}[PASS]${NC} 3 Nginx pods deployed successfully."
else
    echo -e "${RED}[FAIL]${NC} Pods failed to start."
    sudo kubectl get pods
    exit 1
fi
 (Fixed)
# 3. SERVICE DISCOVERY & DNS TEST

echo -n "Testing Service Discovery (Internal DNS)... "
sudo kubectl expose deployment nginx-test --port=80 --type=ClusterIP > /dev/null 2>&1

# Wait 5 seconds for the Service IP to propagate in CoreDNS
sleep 5

# Launch a temporary pod to curl the service name
# usage: kubectl run [NAME] -- [COMMAND] [ARGS...]
RESPONSE=$(sudo kubectl run curl-test --image=curlimages/curl --restart=Never --rm -i -- curl -s -o /dev/null -w "%{http_code}" http://nginx-test)

if [[ "$RESPONSE" == *"200"* ]]; then
    echo -e "${GREEN}[PASS]${NC} Internal DNS resolved 'nginx-test' to 200 OK."
else
    echo -e "${RED}[FAIL]${NC} Could not reach service internally. Output: $RESPONSE"
    exit 1
fi

# 4. INGRESS CONTROLLER TEST (External Access)

echo -n "Testing Ingress Controller (Traefik)... "

# Create Ingress YAML on the fly
cat <<YAML | sudo kubectl apply -f - > /dev/null 2>&1
apiVersion: networking.k8s.io/v1
kind: Ingress
metadata:
  name: nginx-ingress
  annotations:
    ingress.kubernetes.io/ssl-redirect: "false"
spec:
  rules:
  - http:
      paths:
      - path: /
        pathType: Prefix
        backend:
          service:
            name: nginx-test
            port:
              number: 80
YAML

# Give Traefik a moment to reload config
sleep 5

# Curl localhost on the Master node (where Traefik is listening on port 80)
INGRESS_CODE=$(curl -s -o /dev/null -w "%{http_code}" http://localhost)

if [ "$INGRESS_CODE" == "200" ]; then
    echo -e "${GREEN}[PASS]${NC} Ingress is routing traffic correctly."
else
    echo -e "${RED}[FAIL]${NC} Ingress test failed. HTTP Code: $INGRESS_CODE"
    exit 1
fi

# 5. SELF-HEALING TEST (Resilience)

echo -n "Testing Self-Healing (Killing a Pod)... "

# Get the name of the first pod
POD_NAME=$(sudo kubectl get pods -l app=nginx-test -o jsonpath="{.items[0].metadata.name}")

# Delete it
sudo kubectl delete pod $POD_NAME > /dev/null 2>&1

# Wait a moment for Kubernetes Controller Manager to react
sleep 5

# Check if we still have 3 Running pods
RUNNING_COUNT=$(sudo kubectl get pods -l app=nginx-test --no-headers | grep "Running" | wc -l)

if [ "$RUNNING_COUNT" -eq 3 ]; then
    echo -e "${GREEN}[PASS]${NC} Kubernetes restored the cluster to 3 replicas."
else
    echo -e "${RED}[FAIL]${NC} Healing failed. Found $RUNNING_COUNT pods."
    exit 1
fi

echo "----------------------------------------"
echo -e "${GREEN}All systems operational. Cleaning up...${NC}"

# Cleanup
sudo kubectl delete deployment nginx-test > /dev/null 2>&1
sudo kubectl delete service nginx-test > /dev/null 2>&1
sudo kubectl delete ingress nginx-ingress > /dev/null 2>&1

echo -e "${GREEN}Test Suite Completed Successfully!${NC}"
