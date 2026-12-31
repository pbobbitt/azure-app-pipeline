variable "app_name" {
  type        = string
  description = "Name of the web application"
  default     = "pipeline"
}

variable "tags" {
  type        = map(string)
  description = "Tags to apply to resources"
  default = {
    project = "pipeline"
    phase   = "bootstrap"
  }
}

variable "github_repo_subject" {
  type        = string
  description = "The subject for the federated identity (e.g., repo:owner/repo:ref:refs/heads/main)"
  default     = "repo:pbobbitt@267700743/azure-app-pipeline@1519921560:ref:refs/heads/main"
}
