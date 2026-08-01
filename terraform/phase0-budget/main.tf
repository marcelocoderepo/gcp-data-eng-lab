terraform {
  required_version = ">= 1.5"
  required_providers {
    google = {
      source  = "hashicorp/google"
      version = "~> 5.0"
    }
  }
}

provider "google" {
  project = var.project_id
}

# Fase 0 — guardrail de custo. Deve ser a primeira coisa aplicada no projeto
# e fica ativa durante todo o lab (não é efêmera).
resource "google_billing_budget" "lab_budget" {
  billing_account = var.billing_account_id
  display_name    = "gcp-data-eng-lab-budget"

  budget_filter {
    projects = ["projects/${var.project_id}"]
  }

  amount {
    specified_amount {
      currency_code = "USD"
      units         = var.budget_amount
    }
  }

  dynamic "threshold_rules" {
    for_each = [0.25, 0.5, 0.75, 0.9]
    content {
      threshold_percent = threshold_rules.value
      spend_basis       = "CURRENT_SPEND"
    }
  }

  all_updates_rule {
    monitoring_notification_channels = [google_monitoring_notification_channel.email.id]
    disable_default_iam_recipients   = false
  }
}

resource "google_monitoring_notification_channel" "email" {
  project      = var.project_id
  display_name = "gcp-data-eng-lab-budget-alert-email"
  type         = "email"

  labels = {
    email_address = var.alert_email
  }
}
