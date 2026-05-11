#!/bin/bash

# extract the frontend-external IP
IP="$(kubectl get svc frontend-external | awk '{print $4}' | tail -n 1)"
echo "Service IP: $IP"
if [ -z "$IP" ]; then
  echo "Failed to get service IP from kubectl for service frontend-external"
  exit 1
fi
URL="http://$IP"

REQS=200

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
