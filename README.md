# ticketforge-deploy

Infrastructure and GitOps code for **TicketForge**, running on a self-managed **k3s** cluster on Google Compute Engine.

* Application code and Dockerfiles: [B0TL0F/Ticketforge](https://github.com/B0TL0F/Ticketforge)
* Architecture and file guides: [docs/architecture](https://github.com/B0TL0F/Ticketforge/tree/main/docs/architecture) in the application repo

---

## ⏸️ Checkpoint: 1 December 2026

**`terraform/persistent/` is complete and applied. Resume at: `terraform/session/`** (not created yet).

| Phase | Status |
|---|---|
| 0. Prepare GCP (project, quotas, budget alert, sign-in) | ✅ Done |
| 1. Push application code to GitHub | ✅ Done |
| Terraform state bucket (created in the GCP console) | ✅ Done |
| 2. Terraform `persistent/` | ✅ Done |
| **2b. Terraform `session/`** | ⬜ **Next** |
| 3. Ansible and k3s | ⬜ |
| 4. Cluster add-ons (storage, ingress, secrets, Argo CD) | ⬜ |
| 5. Helm charts, database and apps | ⬜ |
| 6. CI/CD (GitHub Actions + Argo CD) | ⬜ |
| 7. Monitoring, security and backups | ⬜ |

| `terraform/persistent/` file | Contents |
|---|---|
| `versions.tf`, `backend.tf`, `providers.tf`, `variables.tf` | Providers (`google`, `random`), GCS backend and inputs |
| `apis.tf` | 12 APIs |
| `registry.tf` | Artifact Registry repository |
| `iam.tf` | 5 service accounts, 7 role grants |
| `wif.tf` | GitHub sign-in without keys |
| `secrets.tf` | 9 generated secrets and per-secret access |
| `storage.tf` | Backup bucket (files are deleted 30 days after creation) |
| `outputs.tf` | Registry URL, Workload Identity provider, service account emails, backup bucket name |

**Expected `terraform plan` in `persistent/`:** `No changes`.

**Cloud cost at this checkpoint:** no VMs, disks, NAT or load balancer have been created. The persistent resources, including the registry, secrets and buckets, remain between sessions and can incur charges as they are used.

---

## 🖥️ Continue on another device

### 1. Install the tools

| Tool | Notes |
|---|---|
| Git and [GitHub CLI](https://cli.github.com/) | |
| [Google Cloud CLI](https://cloud.google.com/sdk/docs/install) | |
| [Terraform](https://developer.hashicorp.com/terraform/install) | 1.16 or newer |
| kubectl and Helm | Needed from phase 4 |
| Docker | Only needed to run the app locally |

Ansible is **not** installed on your computer. It runs on the `ansible-control` VM in GCP.

### 2. Clone both repositories

```bash
gh auth login
gh auth setup-git                        # lets git push use your GitHub CLI sign-in
git clone https://github.com/B0TL0F/Ticketforge.git
git clone https://github.com/B0TL0F/ticketforge-deploy.git
cd ticketforge-deploy
```

Work from an up-to-date `main`.

### 3. Set your Git identity for each repository

Git settings are not copied by `git clone`. Run this inside **both** repos so your private email is never published:

```bash
git config user.name "Shubham"
git config user.email "121419078+B0TL0F@users.noreply.github.com"
```

### 4. Sign in to Google Cloud

```bash
gcloud init                              # choose your TicketForge project, region asia-south1
gcloud auth application-default login    # lets Terraform use your sign-in
gcloud projects list                     # shows your project ID
```

### 5. Recreate the two files that Git ignores

These are deliberately not in the repo. Create both in `terraform/persistent/`, replacing `<PROJECT_ID>`.

`terraform.tfvars`

```hcl
project_id = "<PROJECT_ID>"
```

`backend.hcl`

```hcl
bucket = "ticketforge-tfstate-<PROJECT_ID>"
```

Check the bucket name with `gcloud storage buckets list --format="value(name)"`.

Your Terraform state lives in that bucket, so a new device sees the same infrastructure. **No state files need copying.**

### 6. Verify

```bash
cd terraform/persistent
terraform init -backend-config="backend.hcl"
terraform validate
terraform plan
```

Don't apply from two devices at the same time, and always `git pull` before you start.

---

## 🧭 Design decisions

| Topic | Decision |
|---|---|
| Region | `asia-south1` (Mumbai) |
| `ansible-control` VM | `e2-medium`, 20 GB `pd-standard`, no public IP, reached over IAP SSH |
| k3s server | 1 × `e2-standard-2` |
| k3s agents | 2 × `e2-standard-4`, managed instance group |
| Traffic | **HTTP** (no domain yet): external HTTP load balancer → NodePort 30080 → ingress-nginx |
| Access control | IP allowlist in ingress-nginx. Cloud Armor is unavailable (quota is 0) |
| Routing | Separate `ticketforge-api` and `ticketforge-web` Helm umbrella charts, each with its own Ingress |
| Data disks | PostgreSQL 20 GB, RabbitMQ 10 GB, Prometheus 10 GB, Loki 10 GB; 7-day retention |
| Secrets | Secret Manager + External Secrets Operator |
| CI sign-in | Workload Identity Federation, limited to `B0TL0F/Ticketforge` (**capital T, case-sensitive**) |

### Quota limits (GCP free trial)

| Quota | Limit | Effect |
|---|---|---|
| `CPUS_ALL_REGIONS` | 12 | The design uses exactly 12. Agent group needs `max_surge = 0` |
| `SSD_TOTAL_GB` | 250 | About 200 GB planned |
| `INSTANCES` (region) | 8 | 4 used |
| `SECURITY_POLICIES` | 0 | No Cloud Armor |

### Two Terraform stacks

| `terraform/persistent/` (keep) | `terraform/session/` (destroy after each session) |
|---|---|
| APIs, Artifact Registry | VPC, subnet, firewall rules, Cloud NAT |
| Service accounts, IAM, GitHub sign-in | `ansible-control`, k3s server and agents |
| Secrets, backup bucket | HTTP load balancer and static IP |
| Backend prefix `persistent` | Backend prefix `session` |

The state bucket is outside both stacks. **Never delete it between sessions.**

> The Terraform guide image still shows a single folder. The two-stack layout above is the current plan.

---

## 📝 Next steps

### `terraform/session/`

Create it as a separate stack with backend prefix `session`, following the design decisions above:

1. VPC and subnet
2. Firewall rules and Cloud NAT
3. `ansible-control`, the k3s server and the agent instance group
4. External HTTP load balancer and static IP

It needs its own `terraform.tfvars` and `backend.hcl`, which Git ignores. Check each plan carefully: this is where VM and networking costs start.

### To solve in later phases (k3s is not GKE)

* The persistent disk CSI driver needs credentials and permission to manage disks.
* containerd on the k3s nodes needs a way to sign in to Artifact Registry.
* External Secrets and the backup job need a way to authenticate to Google APIs.
* Restoring a backup needs read access. The `backup` account can only create objects, so use a unique name for each backup.

---

## 🔁 Session routine (once `session/` exists)

**Start:** `git pull` → `terraform apply` in `session/` → run Ansible → Argo CD deploys the apps → restore the database if needed.

**End:**

1. Back up the database, if you want to keep the data.
2. Stop Argo CD auto-sync, then delete the apps **and their persistent volume claims** while the cluster is running. Terraform doesn't manage those disks.
3. `terraform destroy` in `session/` only.
4. Check for leftovers (all should be empty, apart from snapshots you keep):

```bash
gcloud compute instances list
gcloud compute disks list
gcloud compute snapshots list
gcloud compute addresses list
gcloud compute forwarding-rules list
gcloud compute routers list
```

5. Commit, push, update this checkpoint and tag it, e.g. `git tag session-02 && git push --tags`.

**Cost control:** check Billing → Reports the day after a session. A budget alert only warns; it doesn't stop spending. The free trial's 90 days keep counting between sessions. Don't enable `containerscanning.googleapis.com` (it charges per image scanned).

---

## 🤖 Resuming with an AI assistant

Assistant memory stays on the original computer, so paste this on the new one:

> Read README.md in ticketforge-deploy and resume from the checkpoint. I know Azure but I'm new to GCP, so explain with Azure comparisons. I write the infrastructure files myself to learn them: guide me one step at a time with documentation links, and only write or fix a file when I ask. Keep it efficient.

---

## Rules for this public repository

* Never commit `terraform.tfvars`, `backend.hcl`, state files, plan files, keys or passwords.
* Keep the project ID, billing details and personal IP address out of committed files.
* Check `git status` before every commit.
