resource "google_service_account" "k3s_node" {
  depends_on   = [google_project_service.apis]
  account_id   = "sa-k3s-node"
  display_name = "K3s Service Account"
}

resource "google_service_account" "ci_build" {
  depends_on   = [google_project_service.apis]
  account_id   = "sa-ci-build"
  display_name = "Github Actions Service Account"
}

resource "google_service_account" "ansible" {
  depends_on   = [google_project_service.apis]
  account_id   = "sa-ansible"
  display_name = "Ansible Service Account"
}

resource "google_service_account" "external_secrets" {
  depends_on   = [google_project_service.apis]
  account_id   = "sa-external-secrets"
  display_name = "External secrets sync Service Account"
}

resource "google_service_account" "backup" {
  depends_on   = [google_project_service.apis]
  account_id   = "sa-backup"
  display_name = "Backup Service Account"
}

resource "google_project_iam_member" "k3s_node_logging" {
  project = var.project_id
  role    = "roles/logging.logWriter"
  member  = "serviceAccount:${google_service_account.k3s_node.email}"
}

resource "google_project_iam_member" "k3s_node_metrics" {
  project = var.project_id
  role    = "roles/monitoring.metricWriter"
  member  = "serviceAccount:${google_service_account.k3s_node.email}"
}

resource "google_project_iam_member" "ansible_compute_viewer" {
  project = var.project_id
  role    = "roles/compute.viewer"
  member  = "serviceAccount:${google_service_account.ansible.email}"
}

resource "google_project_iam_member" "ansible_os_login" {
  project = var.project_id
  role    = "roles/compute.osAdminLogin"
  member  = "serviceAccount:${google_service_account.ansible.email}"
}

# k3s nodes can pull images
resource "google_artifact_registry_repository_iam_member" "k3s_node" {
  project    = var.project_id
  location   = var.region
  repository = google_artifact_registry_repository.registry.name
  role       = "roles/artifactregistry.reader"
  member     = "serviceAccount:${google_service_account.k3s_node.email}"
}

# GitHub Actions can push images
resource "google_artifact_registry_repository_iam_member" "ci_build" {
  project    = var.project_id
  location   = var.region
  repository = google_artifact_registry_repository.registry.name
  role       = "roles/artifactregistry.writer"
  member     = "serviceAccount:${google_service_account.ci_build.email}"
}

# Ansible can use the node service account (needed to SSH into the node VMs)
resource "google_service_account_iam_member" "ansible_use_k3s_node" {
  service_account_id = google_service_account.k3s_node.name
  role               = "roles/iam.serviceAccountUser"
  member             = "serviceAccount:${google_service_account.ansible.email}"
}