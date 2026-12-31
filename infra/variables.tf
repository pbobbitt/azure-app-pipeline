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
    phase   = "production"
  }
}
