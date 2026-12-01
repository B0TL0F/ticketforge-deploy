resource "google_compute_firewall" "iap_ssh" {
  name          = "ticketforge-allow-iap-ssh"
  network       = google_compute_network.vpc.id
  source_ranges = ["35.235.240.0/20"]
  target_tags   = ["ansible-control"]

  allow {
    protocol = "tcp"
    ports    = ["22"]
  }
}

resource "google_compute_firewall" "internal" {
  name          = "ticketforge-allow-internal"
  network       = google_compute_network.vpc.id
  source_ranges = [google_compute_subnetwork.subnet.ip_cidr_range]

  allow {
    protocol = "tcp"
  }

  allow {
    protocol = "udp"
  }

  allow {
    protocol = "icmp"
  }
}

resource "google_compute_firewall" "lb_to_nodes" {
  name          = "ticketforge-allow-lb"
  network       = google_compute_network.vpc.id
  source_ranges = ["130.211.0.0/22", "35.191.0.0/16"]
  target_tags   = ["k3s-node"]

  allow {
    protocol = "tcp"
    ports    = ["30080"]
  }
}
