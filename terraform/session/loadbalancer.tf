resource "google_compute_global_address" "lb" {
  name = "ticketforge-lb-ip"
}

resource "google_compute_health_check" "ingress" {
  name = "ticketforge-ingress-hc"

  tcp_health_check {
    port = 30080
  }
}

resource "google_compute_backend_service" "ingress" {
  name                  = "ticketforge-backend"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  protocol              = "HTTP"
  port_name             = "http"
  health_checks         = [google_compute_health_check.ingress.id]

  backend {
    group = google_compute_instance_group_manager.k3s_agents.instance_group
  }
}

resource "google_compute_url_map" "lb" {
  name            = "ticketforge-url-map"
  default_service = google_compute_backend_service.ingress.id
}

resource "google_compute_target_http_proxy" "lb" {
  name    = "ticketforge-http-proxy"
  url_map = google_compute_url_map.lb.id
}

resource "google_compute_global_forwarding_rule" "http" {
  name                  = "ticketforge-http-rule"
  load_balancing_scheme = "EXTERNAL_MANAGED"
  ip_address            = google_compute_global_address.lb.id
  port_range            = "80"
  target                = google_compute_target_http_proxy.lb.id
}
