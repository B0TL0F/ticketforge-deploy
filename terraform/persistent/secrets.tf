locals {
  # Read by External Secrets and synced into the cluster
  app_secrets = [
    "jwt-signing-key",
    "postgres-admin-password",
    "auth-db-password",
    "project-db-password",
    "ticket-db-password",
    "notification-db-password",
    "rabbitmq-password",
    "grafana-admin-password",
  ]

  all_secrets = concat(local.app_secrets, ["k3s-token"])
}

# No special characters, so values are safe inside connection strings
resource "random_password" "secrets" {
  for_each = toset(local.all_secrets)

  length  = 48
  special = false
}

resource "google_secret_manager_secret" "secrets" {
  for_each = toset(local.all_secrets)

  secret_id = "ticketforge-${each.key}"

  replication {
    auto {}
  }

  depends_on = [google_project_service.apis]
}

resource "google_secret_manager_secret_version" "secrets" {
  for_each = toset(local.all_secrets)

  secret      = google_secret_manager_secret.secrets[each.key].id
  secret_data = random_password.secrets[each.key].result
}

# External Secrets can read the app secrets only
resource "google_secret_manager_secret_iam_member" "external_secrets" {
  for_each = toset(local.app_secrets)

  secret_id = google_secret_manager_secret.secrets[each.key].id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.external_secrets.email}"
}

# Ansible can read the k3s token only
resource "google_secret_manager_secret_iam_member" "ansible_k3s_token" {
  secret_id = google_secret_manager_secret.secrets["k3s-token"].id
  role      = "roles/secretmanager.secretAccessor"
  member    = "serviceAccount:${google_service_account.ansible.email}"
}
