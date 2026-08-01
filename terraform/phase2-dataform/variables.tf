variable "project_id" {
  description = "ID do projeto GCP do Free Trial"
  type        = string
}

variable "region" {
  description = "Região (mesma da Fase 1)"
  type        = string
  default     = "us-central1"
}

variable "dataset_id" {
  description = "Dataset BigQuery criado na Fase 1"
  type        = string
  default     = "data_eng_lab"
}

variable "iceberg_table_name" {
  description = "Tabela Iceberg criada na Fase 1"
  type        = string
  default     = "orders"
}
