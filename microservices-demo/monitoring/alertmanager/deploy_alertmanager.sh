#!/bin/bash

set -e

GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m'

echo -e "${GREEN}========================================${NC}"
echo -e "${GREEN}Deploy AlertManager with Email${NC}"
echo -e "${GREEN}========================================${NC}"

# Check if App Password is set
if [ -z "$GMAIL_APP_PASSWORD" ]; then
    echo -e "${RED}ERROR: Gmail App Password not set!${NC}"
    echo -e "\n${YELLOW}To set it:${NC}"
    echo -e "1. Generate App Password at: https://myaccount.google.com/apppasswords"
    echo -e "2. Run: export GMAIL_APP_PASSWORD='your-16-char-password'"
    echo -e "3. Run this script again"
    exit 1
fi

echo -e "\n${BLUE}Configuration:${NC}"
echo -e "  Email: quehlaoui02@gmail.com"
echo -e "  App Password: ${GMAIL_APP_PASSWORD:0:4}************"

# Create namespace if doesn't exist
echo -e "\n${YELLOW}[1/5] Creating namespace...${NC}"
kubectl create namespace monitoring --dry-run=client -o yaml | kubectl apply -f -

# Create temporary file with App Password
echo -e "\n${YELLOW}[2/5] Creating AlertManager configuration...${NC}"
TEMP_FILE=$(mktemp)

cat > $TEMP_FILE <<EOF
apiVersion: v1
kind: ConfigMap
metadata:
  name: alertmanager-config
  namespace: monitoring
data:
  alertmanager.yaml: |
    global:
      resolve_timeout: 5m
      smtp_smarthost: 'smtp.gmail.com:587'
      smtp_from: 'quehlaoui02@gmail.com'
      smtp_auth_username: 'quehlaoui02@gmail.com'
      smtp_auth_password: '${GMAIL_APP_PASSWORD}'
      smtp_require_tls: true

    route:
      receiver: 'default'
      group_by: ['alertname', 'severity']
      group_wait: 10s
      group_interval: 10s
      repeat_interval: 12h
      
      routes:
      - match:
          severity: critical
        receiver: 'critical-alerts'
        repeat_interval: 30m
      
      - match:
          severity: warning
        receiver: 'warning-alerts'
        repeat_interval: 2h

    receivers:
    - name: 'default'
      email_configs:
      - to: 'quehlaoui02@gmail.com'
        send_resolved: true
        headers:
          Subject: '[{{ .Status }}] {{ .GroupLabels.alertname }}'
        html: |
          <h2>Alert: {{ .GroupLabels.alertname }}</h2>
          {{ range .Alerts }}
          <p><strong>Status:</strong> {{ .Status }}</p>
          <p><strong>Summary:</strong> {{ .Annotations.summary }}</p>
          <p><strong>Description:</strong> {{ .Annotations.description }}</p>
          {{ end }}

    - name: 'critical-alerts'
      email_configs:
      - to: 'quehlaoui02@gmail.com'
        send_resolved: true
        headers:
          Subject: '🚨 CRITICAL: {{ .GroupLabels.alertname }}'

    - name: 'warning-alerts'
      email_configs:
      - to: 'quehlaoui02@gmail.com'
        send_resolved: true
        headers:
          Subject: '⚠️ WARNING: {{ .GroupLabels.alertname }}'
EOF

kubectl apply -f $TEMP_FILE
rm $TEMP_FILE

# Deploy AlertManager
echo -e "\n${YELLOW}[3/5] Deploying AlertManager...${NC}"
kubectl apply -f - <<EOF
apiVersion: apps/v1
kind: Deployment
metadata:
  name: alertmanager
  namespace: monitoring
spec:
  replicas: 1
  selector:
    matchLabels:
      app: alertmanager
  template:
    metadata:
      labels:
        app: alertmanager
    spec:
      containers:
      - name: alertmanager
        image: prom/alertmanager:v0.27.0
        args:
        - '--config.file=/etc/alertmanager/alertmanager.yaml'
        - '--storage.path=/alertmanager'
        ports:
        - containerPort: 9093
          name: web
        volumeMounts:
        - name: config
          mountPath: /etc/alertmanager
        - name: storage
          mountPath: /alertmanager
      volumes:
      - name: config
        configMap:
          name: alertmanager-config
          items:
          - key: alertmanager.yaml
            path: alertmanager.yaml
      - name: storage
        emptyDir: {}
EOF

# Force pod to reload config & secret
echo -e "\n${YELLOW}[3b/5] Restarting AlertManager pod to reload secret/config...${NC}"
kubectl delete pod -l app=alertmanager -n monitoring

# Wait for AlertManager
echo -e "\n${YELLOW}[4/5] Waiting for AlertManager to be ready...${NC}"
kubectl wait --for=condition=available --timeout=300s deployment/alertmanager -n monitoring



echo -e "\n${YELLOW}[5/5] Applying CPU alert rules...${NC}"
kubectl apply -f cpu-alert.yaml -n monitoring


# Get AlertManager URL
ALERTMANAGER_IP=$(kubectl get svc alertmanager-external -n monitoring -o jsonpath='{.status.loadBalancer.ingress[0].ip}')

echo -e "\n${GREEN}========================================${NC}"
echo -e "${GREEN}AlertManager Deployed Successfully!${NC}"
echo -e "${GREEN}========================================${NC}"

echo -e "\n${BLUE}Access Information:${NC}"
echo -e "  AlertManager UI: ${GREEN}http://${ALERTMANAGER_IP}:9093${NC}"
echo -e "  Email: ${GREEN}quehlaoui02@gmail.com${NC}"

echo -e "\n${BLUE}Test AlertManager:${NC}"
echo -e "  1. Access UI: http://${ALERTMANAGER_IP}:9093"
echo -e "  2. Check Status tab"
echo -e "  3. Trigger a test alert (see test_alert.sh)"

echo -e "\n${BLUE}Useful Commands:${NC}"
echo -e "  View logs:     ${YELLOW}kubectl logs -f deployment/alertmanager -n monitoring${NC}"
echo -e "  Port-forward:  ${YELLOW}kubectl port-forward svc/alertmanager 9093:9093 -n monitoring${NC}"
echo -e "  Check config:  ${YELLOW}kubectl get configmap alertmanager-config -n monitoring -o yaml${NC}"

# ----------------------------------------
# 6. Deploy CPU alerts
# ----------------------------------------
echo -e "\n${YELLOW}[6/6] Applying CPU alert rules...${NC}"

# Check if cpu-alert.yaml exists
CPU_ALERT_FILE="cpu-alert.yaml"
if [ -f "$CPU_ALERT_FILE" ]; then
    kubectl apply -f "$CPU_ALERT_FILE" -n monitoring
    echo -e "${GREEN}✓ CPU alert rules applied from ${CPU_ALERT_FILE}${NC}"
else
    echo -e "${RED}✗ cpu-alert.yaml not found at ${CPU_ALERT_FILE}, skipping...${NC}"
fi
