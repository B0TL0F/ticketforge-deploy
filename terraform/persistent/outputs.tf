output "registry_url" {
  description = "Base URL for pushing and pulling images"
  value       = "${var.region}-docker.pkg.dev/${var.project_id}/${google_artifact_registry_repository.registry.repository_id}"
}

output "workload_identity_provider" {
  description = "Provider name used by GitHub Actions to sign in"
  value       = google_iam_workload_identity_pool_provider.github.name
}

output "service_account_emails" {
  description = "Service account emails"
  value = {
    k3s_node         = google_service_account.k3s_node.email
    ci_build         = google_service_account.ci_build.email
    ansible          = google_service_account.ansible.email
    external_secrets = google_service_account.external_secrets.email
    backup           = google_service_account.backup.email
  }
}

output "backup_bucket_name" {
  description = "Bucket for backups"
  value       = google_storage_bucket.backups.name
}
