variable "project" {
  description = "GCP Project ID"
}

variable "region" {
  description = "GCP Region"
  default     = "us-central1"
}

variable "zone" {
  description = "GCP Zone"
  default     = "us-central1-a"
}

variable "machine_type" {
  description = "Machine type"
  default     = "e2-medium"
}

variable "vm_count" {
  description = "Number of VMs"
  default     = 1
}

variable "ssh_user" {
  description = "User for SSH connection"
}

variable "ssh_key_path" {
  description = "Path to the private SSH key"
}

// ============================
// Provider Configuration
// ============================

provider "google" {
  project = var.project
  region  = var.region
  zone    = var.zone
}

// ============================
// VPC and Subnet for Load Generator
// ============================

resource "google_compute_network" "loadgen_vpc" {
  name                    = "loadgen-vpc"
  auto_create_subnetworks = false
  description             = "Separate VPC for load generator (external to GKE cluster)"
}

resource "google_compute_subnetwork" "loadgen_subnet" {
  name          = "loadgen-subnet"
  ip_cidr_range = "10.200.0.0/24"
  region        = var.region
  network       = google_compute_network.loadgen_vpc.id
  description   = "Subnet for load generator VM"
}

// ============================
// Firewall Rules
// ============================

resource "google_compute_firewall" "allow_ssh_loadgen_vpc" {
  name    = "allow-ssh-loadgen-vpc"
  network = google_compute_network.loadgen_vpc.name

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["loadgen"]
}

resource "google_compute_firewall" "allow_egress" {
  name      = "loadgen-allow-egress"
  network   = google_compute_network.loadgen_vpc.name
  direction = "EGRESS"

  allow {
    protocol = "tcp"
  }

  allow {
    protocol = "udp"
  }

  allow {
    protocol = "icmp"
  }

  destination_ranges = ["0.0.0.0/0"]
  priority           = 1000
}

// Allow Locust UI (Port 8089)
resource "google_compute_firewall" "allow_locust" {
  name    = "allow-locust-ui"
  network = google_compute_network.loadgen_vpc.name

  allow {
    protocol = "tcp"
    ports    = ["8089"]
  }

  source_ranges = ["0.0.0.0/0"]
  target_tags   = ["loadgen"]
}
resource "google_compute_firewall" "allow_internal" {
  name    = "loadgen-allow-internal"
  network = google_compute_network.loadgen_vpc.name

  allow {
    protocol = "tcp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "udp"
    ports    = ["0-65535"]
  }

  allow {
    protocol = "icmp"
  }

  source_ranges = ["10.200.0.0/24"]
  
  description = "Allow internal communication within load generator VPC"
}

// ============================
// VM Instance
// ============================

resource "google_compute_instance" "loadgen_vm" {
  count        = var.vm_count
  name         = "loadgen-vm-${count.index}"
  machine_type = var.machine_type
  zone         = var.zone

  tags = ["loadgen"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2204-lts"
      size  = 20
    }
  }

  network_interface {
    network = google_compute_network.loadgen_vpc.id
    subnetwork = google_compute_subnetwork.loadgen_subnet.id
    access_config {} // IP publique
  }

  // IMPORTANT: Injection de la clé SSH pour Ansible
  metadata = {
    ssh-keys = "${var.ssh_user}:${file("${var.ssh_key_path}.pub")}"
  }

  provisioner "local-exec" {
    command = "sleep 20"
  }
}


// ============================
// Outputs (For parse-tf-state.py)
// ============================

output "vm_names" {
  description = "Names of created VMs"
  value       = google_compute_instance.loadgen_vm[*].name
}

output "vm_public_ips" {
  description = "Public IP addresses"
  value       = google_compute_instance.loadgen_vm[*].network_interface[0].access_config[0].nat_ip
}

output "vm_private_ips" {
  description = "Private IP addresses"
  value       = google_compute_instance.loadgen_vm[*].network_interface[0].network_ip
}
