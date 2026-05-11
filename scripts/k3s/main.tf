provider "google" {
  project = "m2mosig"
  region  = "europe-west6"
  zone    = "europe-west6-a"
}

# 1. Generate a random secure token for the cluster
resource "random_password" "k3s_token" {
  length  = 32
  special = false
}

# 2. Network & Firewall (Allow Internal traffic + External SSH/API)
resource "google_compute_network" "vpc_network" {
  name = "k3s-network"
}

resource "google_compute_firewall" "k3s_firewall" {
  name    = "k3s-firewall"
  network = google_compute_network.vpc_network.name

  allow {
    protocol = "tcp"
    ports    = ["22", "6443", "80", "443"] # SSH, K8s API, Http, Https
  }
  allow {
    protocol = "icmp"
  }
  # Allow internal communication between nodes (Flannel/VXLAN needs UDP 8472)
  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }
  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }
  source_ranges = ["0.0.0.0/0"]
}

# 3. Control Plane (Master) Node
resource "google_compute_instance" "k3s_master" {
  name         = "k3s-master"
  machine_type = "e2-medium"
  tags         = ["k3s"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
    }
  }

  network_interface {
    network = google_compute_network.vpc_network.name
    access_config {} # Gives it a Public IP
  }

  # Startup Script: Installs K3s in Server Mode using the generated token
  metadata_startup_script = <<-EOT
    #!/bin/bash
    curl -sfL https://get.k3s.io | K3S_TOKEN=${random_password.k3s_token.result} sh -s - server \
    --write-kubeconfig-mode 644 \
    --tls-san $(curl -s ifconfig.me) # Add Public IP to certs
  EOT
}

# 4. Worker Nodes
resource "google_compute_instance" "k3s_workers" {
  count        = 3
  name         = "k3s-worker-${count.index}"
  machine_type = "e2-medium"
  tags         = ["k3s"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
    }
  }

  network_interface {
    network = google_compute_network.vpc_network.name
    access_config {}
  }

  # Startup Script: Installs K3s Agent, pointing to the Master's Internal IP
  metadata_startup_script = <<-EOT
    #!/bin/bash
    # Wait for master to be ready (simple sleep, or loop check)
    sleep 30 
    curl -sfL https://get.k3s.io | K3S_URL=https://${google_compute_instance.k3s_master.network_interface.0.network_ip}:6443 K3S_TOKEN=${random_password.k3s_token.result} sh -
  EOT

  # Explicit dependency to ensure Master is created before Workers attempt to join
  depends_on = [google_compute_instance.k3s_master]
}
