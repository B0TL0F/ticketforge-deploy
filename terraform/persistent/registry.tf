resource "google_artifact_registry_repository" "registry" {
  depends_on    = [google_project_service.apis]
  location      = var.region
  repository_id = "ticketforge"
  description   = "Docker Images registry"
  format        = "DOCKER"
}
