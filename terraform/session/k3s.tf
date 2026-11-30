data "google_service_account" "k3s_node" {
  account_id = "sa-k3s-node"
}

resource "google_compute_instance" "k3s_server" {
  name         = "k3s-server"
  machine_type = "e2-standard-2"
  zone         = var.zone
  tags         = ["k3s-node"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size  = 30
      type  = "pd-balanced"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet.id
  }

  service_account {
    email  = data.google_service_account.k3s_node.email
    scopes = ["cloud-platform"]
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  depends_on = [google_compute_router_nat.nat]
}

resource "google_compute_instance_template" "k3s_agent" {
  name_prefix  = "k3s-agent-"
  machine_type = "e2-standard-4"
  tags         = ["k3s-node"]

  disk {
    source_image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
    disk_size_gb = 30
    disk_type    = "pd-balanced"
    boot         = true
    auto_delete  = true
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet.id
  }

  service_account {
    email  = data.google_service_account.k3s_node.email
    scopes = ["cloud-platform"]
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  lifecycle {
    create_before_destroy = true
  }
}

resource "google_compute_instance_group_manager" "k3s_agents" {
  name               = "k3s-agents"
  base_instance_name = "k3s-agent"
  zone               = var.zone
  target_size        = 2

  version {
    instance_template = google_compute_instance_template.k3s_agent.self_link_unique
  }

  named_port {
    name = "http"
    port = 30080
  }

  update_policy {
    type                  = "OPPORTUNISTIC"
    minimal_action        = "REPLACE"
    max_surge_fixed       = 0
    max_unavailable_fixed = 1
  }

  depends_on = [google_compute_router_nat.nat]
}
