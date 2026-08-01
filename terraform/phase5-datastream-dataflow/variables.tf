variable "project_id" {
  description = "ID do projeto GCP do Free Trial"
  type        = string
}

variable "region" {
  description = "Região (mesma das outras fases)"
  type        = string
  default     = "us-central1"
}

variable "dataset_id" {
  description = "Dataset BigQuery de destino (Fase 1)"
  type        = string
  default     = "data_eng_lab"
}

variable "db_user" {
  description = "Usuário do Postgres de origem"
  type        = string
  default     = "postgres"
}

variable "db_password" {
  description = "Senha do Postgres de origem (não commitar valor real)"
  type        = string
  sensitive   = true
}
