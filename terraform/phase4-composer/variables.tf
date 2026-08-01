variable "project_id" {
  description = "ID do projeto GCP do Free Trial"
  type        = string
}

variable "region" {
  description = "Região (mesma das outras fases)"
  type        = string
  default     = "us-central1"
}
