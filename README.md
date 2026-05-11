This documentation describes the structure and deployment instructions for the GKE application lab.

## 1. Prerequisites (Tools Needed)

Before running the scripts, ensure the following tools are installed and configured on your machine:

* **Google Cloud SDK** (`gcloud`): Authenticated with your GCP account.
* **Kubernetes CLI** (`kubectl`): Configured to interact with your cluster.
* **Bash**: A terminal to execute the `.sh` scripts.

---

## 2. Code Structure & Deployment

The table below describes where to find the code for each step and how to deploy it.

| Script Location | Lab Step | Covered Sections | Description | Command to Run |
| :--- | :--- | :--- | :--- | :--- |
| `scripts/excluding_halving.sh` | **Base Steps** | *GKE Configuration*, *Deploying the application*, *Reconfiguring the application* | Provisions GKE, deploys Online Boutique, and applies patches. | `bash scripts/excluding_halving.sh` |
| `scripts/external_load_gen_deployment.sh` | **Base Steps** | *Deploying automatically the load generator in Google Cloud* | Deploys the load generator automatically to generate traffic for performance evaluation. | `cd scripts && ./external_load_gen_deployment.sh` |
| `scripts/setup_monitoring.sh` | **Advanced Steps** | *Monitoring the application and the infrastructure* | Enables Prometheus and Grafana to monitor microservices and infrastructure metrics. | `cd scripts && ./setup_monitoring.sh` |
| `scripts/deploy_locust_ui.sh` | **Advanced Steps** | *Performance evaluation* | Deploys the Locust UI on a VM to manually manage and monitor load generation. | `cd scripts && ./deploy_locust_ui.sh` |
| `scripts/setup_canary.sh` | **Advanced Steps** | *Canary releases* | Updates frontend text to "Hot Products [Canary Release]", builds v2 image, and pushes to Artifact Registry. | `bash scripts/setup_canary.sh` |
| `scripts/test_canary_stats.sh` | **Advanced Steps** | *Canary releases* | Verifies traffic split by automatically retrieving the Load Balancer IP and sending requests to the frontend. | `bash scripts/test_canary_stats.sh` |
| `scripts/kiali_setup.sh` | **Advanced Steps** | *Canary releases* | Installs Istio, Kiali, Prometheus, and Grafana; enables automatic sidecar injection and recreates pods for traffic control. | `source scripts/kiali_setup.sh` |
| `scripts/test_canary_stats_istio.sh` | **Advanced Steps** | *Canary releases* | Simulates 50 HTTP requests to the frontend service via the Istio Ingress Gateway to verify traffic rules. | `bash scripts/test_canary_stats_istio.sh` |
| `scripts/setup_canary_v3.sh` | **Bonus Steps** | *Canary releases [Bonus]* | Modifies frontend to introduce a 3s delay (v3), builds/pushes the image, and updates the canary deployment. | `bash scripts/setup_canary_v3.sh` |
| `scripts/auto_canary_with_delay.sh` | **Bonus Steps** | *Canary releases [Bonus]* | Automated remediation script, which monitors latency; automatically shifts traffic 100% back to stable if defects are detected. | `bash scripts/auto_canary_with_delay.sh` |
| `scripts/k3s/main.tf` | **Bonus Steps** | *Deploying your own Kubernetes infrastructure [Bonus]* | Automates the provisioning of a self-managed k3s cluster (1 Master, 3 Workers) on GCP, including networking and firewall rules. | `cd scripts/k3s && terraform init && terraform apply` |
| `scripts/k3s/verify_cluster.sh` | **Bonus Steps** | *Deploying your own Kubernetes infrastructure [Bonus]* | Validates the new cluster by checking node status, deploying Nginx, and testing internal DNS, Ingress routing, and self-healing. | `gcloud compute scp scripts/k3s/verify_cluster.sh k3s-master:~ --zone=europe-west6-a && gcloud compute ssh k3s-master --zone=europe-west6-a --command "bash verify_cluster.sh"` |
| `microservices-demo/monitoring/alertmanager/deploy_alertmanager.sh` | **Bonus Steps** | *Monitoring the application and the infrastructure [Bonus]* | Deploys AlertManager and CPU alert rules in Prometheus to enable automated alerting via email. | `cd microservices-demo/monitoring/alertmanager && ./deploy_alertmanager.sh` |
| `scripts/hpa-setup.sh` | **Bonus Steps** | *Autoscaling* | Configures Horizontal Pod Autoscaler (HPA) for services to scale automatically based on CPU/memory usage. | `cd scripts && ./hpa-setup.sh` |
| `scripts/vpa-setup.sh` | **Bonus Steps** | *Autoscaling* | Configures Vertical Pod Autoscaler (VPA) for services to automatically adjust pod resource requests/limits. | `cd scripts && ./vpa-setup.sh` |
