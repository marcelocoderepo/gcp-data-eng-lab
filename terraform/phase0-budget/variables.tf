variable "project_id" {
  description = "ID do projeto GCP do Free Trial"
  type        = string
}

variable "billing_account_id" {
  description = "ID da conta de billing (formato XXXXXX-XXXXXX-XXXXXX)"
  type        = string
}

variable "alert_email" {
  description = "E-mail que recebe os alertas de orçamento (25/50/75/90%)"
  type        = string
}

variable "budget_amount" {
  description = "Teto de gasto em USD"
  type        = number
  default     = 100
}
