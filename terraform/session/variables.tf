variable "project_id" {
  type        = string
  description = "GCP project ID"
}

variable "region" {
  type        = string
  description = "Project region"
  default     = "asia-south1"
}

variable "zone" {
  type        = string
  description = "Zone for VMs"
  default     = "asia-south1-a"
}
