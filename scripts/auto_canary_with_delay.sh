#!/bin/bash

# Define variables
INGRESS_HOST="$(kubectl get svc -n istio-system istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)"
MAX_TIME=2.0 # Maximum allowed seconds
ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
REPO_ROOT="$ROOT_DIR/microservices-demo"
KUSTOMIZE_DIR="$REPO_ROOT/kustomize"

echo "Applying Canary configuration (75/25)..."
kubectl apply -f "$KUSTOMIZE_DIR/virtualservice-frontend.yaml"
echo "Waiting 5 seconds for rules to propagate..."
sleep 5

echo "Starting traffic test..."

# Loop 20 times to check latency
for i in {1..20}
do
  # curl -w "%{time_total}" prints the total time in seconds
  # -s hides the progress bar, -o /dev/null hides the HTML output
  RESPONSE_TIME=$(curl -s -o /dev/null -w "%{time_total}" http://$INGRESS_HOST/)

  echo "Request $i: $RESPONSE_TIME seconds"

  # Use python to compare floating point numbers (bash can't do decimals easily)
  IS_SLOW=$(python3 -c "print(1 if $RESPONSE_TIME > $MAX_TIME else 0)")

  if [ "$IS_SLOW" -eq 1 ]; then
    echo "High latency detected! ($RESPONSE_TIME > $MAX_TIME)"
    echo "Rolling back to stable version..."

    kubectl apply -f "$KUSTOMIZE_DIR/virtualservice-frontend-stable.yaml"
    echo "Rollback complete. Traffic is now 100% stable."

    kubectl scale deploy/frontend-canary --replicas=0
    
    exit 1
  fi
  
  sleep 1
done

echo "Test finished. No issues found."
