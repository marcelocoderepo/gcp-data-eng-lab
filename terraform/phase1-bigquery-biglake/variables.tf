variable "project_id" {
  description = "ID do projeto GCP do Free Trial"
  type        = string
}

variable "region" {
  description = "Região (mais barata disponível)"
  type        = string
  default     = "us-central1"
}

variable "dataset_id" {
  description = "Nome do dataset BigQuery do lab"
  type        = string
  default     = "data_eng_lab"
}

variable "iceberg_table_name" {
  description = "Nome da tabela Iceberg gerenciada (BigLake)"
  type        = string
  default     = "orders"
}
