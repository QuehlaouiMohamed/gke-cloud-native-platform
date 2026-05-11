#!/bin/bash

# extract the frontend-external IP
IP="$(kubectl get svc -n istio-system istio-ingressgateway -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null || true)"

URL="http://$IP"

REQS=50

count_canary=0
count_stable=0

for i in $(seq 1 $REQS); do
    if curl -s -H "Connection: close" "$URL" | grep -q "Canary"; then
        ((count_canary++))
    else
        ((count_stable++))
    fi
done

echo "URL: $URL"
echo "Requests: $REQS"
echo "Stable:  $count_stable"
echo "Canary:  $count_canary"
