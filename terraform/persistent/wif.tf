resource "google_iam_workload_identity_pool" "github" {
  workload_identity_pool_id = "github-pool"
  display_name              = "Github Access"
  description               = "Github Access identity"
  depends_on                = [google_project_service.apis]
}

# Trust GitHub's tokens, but only from the application repo
resource "google_iam_workload_identity_pool_provider" "github" {
  workload_identity_pool_id          = google_iam_workload_identity_pool.github.workload_identity_pool_id
  workload_identity_pool_provider_id = "github-provider"

  attribute_mapping = {
    "google.subject"       = "assertion.sub"
    "attribute.repository" = "assertion.repository"
  }

  # Case-sensitive
  attribute_condition = "assertion.repository == 'B0TL0F/Ticketforge'"

  oidc {
    issuer_uri = "https://token.actions.githubusercontent.com"
  }
}

# GitHub Actions can act as the CI service account
resource "google_service_account_iam_member" "ci_build_github" {
  service_account_id = google_service_account.ci_build.name
  role               = "roles/iam.workloadIdentityUser"
  member             = "principalSet://iam.googleapis.com/${google_iam_workload_identity_pool.github.name}/attribute.repository/B0TL0F/Ticketforge"
}
