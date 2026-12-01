data "google_service_account" "ansible" {
  account_id = "sa-ansible"
}

resource "google_compute_instance" "ansible_control" {
  name         = "ansible-control"
  machine_type = "e2-medium"
  zone         = var.zone
  tags         = ["ansible-control"]

  boot_disk {
    initialize_params {
      image = "ubuntu-os-cloud/ubuntu-2404-lts-amd64"
      size  = 20
      type  = "pd-standard"
    }
  }

  network_interface {
    subnetwork = google_compute_subnetwork.subnet.id
  }

  service_account {
    email  = data.google_service_account.ansible.email
    scopes = ["cloud-platform"]
  }

  metadata = {
    enable-oslogin = "TRUE"
  }

  depends_on = [google_compute_router_nat.nat]
}
