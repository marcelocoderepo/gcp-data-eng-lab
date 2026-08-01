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
  region  = var.region
}

locals {
  apis = [
    "bigquery.googleapis.com",
    "biglake.googleapis.com",
    "storage.googleapis.com",
  ]
}

resource "google_project_service" "apis" {
  for_each = toset(local.apis)
  project  = var.project_id
  service  = each.value

  disable_dependent_services = false
  disable_on_destroy         = false
}

# Bucket GCS que serve de storage para a tabela Iceberg (equivalente ao MinIO
# do lab local). Barato: cobra centavos de storage.
resource "google_storage_bucket" "iceberg_warehouse" {
  name                        = "${var.project_id}-iceberg-warehouse"
  location                    = var.region
  uniform_bucket_level_access = true
  force_destroy               = true

  depends_on = [google_project_service.apis]
}

resource "google_bigquery_dataset" "lab" {
  dataset_id  = var.dataset_id
  location    = var.region
  description = "Dataset do lab de prática para entrevista de eng. de dados"

  depends_on = [google_project_service.apis]
}

# Tabelas Iceberg gerenciadas pelo BigQuery (BigLake managed tables) ainda não
# têm suporte maduro no provider google/google-beta em todos os campos
# (ex.: WITH CONNECTION + file format ICEBERG via `bq mk`/API direto é mais
# estável hoje que via `google_bigquery_table`). Por isso usamos um
# null_resource com local-exec chamando `bq` diretamente, conforme a regra 2
# do prompt. Reavalie o suporte nativo do provider periodicamente.
resource "null_resource" "iceberg_table" {
  triggers = {
    dataset_id = google_bigquery_dataset.lab.dataset_id
    table_name = var.iceberg_table_name
    bucket     = google_storage_bucket.iceberg_warehouse.name
  }

  provisioner "local-exec" {
    command = <<-EOT
      bq mk --table \
        --project_id=${var.project_id} \
        --external_table_definition=@${path.module}/iceberg_table_def.json \
        ${var.project_id}:${google_bigquery_dataset.lab.dataset_id}.${var.iceberg_table_name}
    EOT
  }

  provisioner "local-exec" {
    when    = destroy
    command = "bq rm -f -t ${self.triggers.dataset_id}.${self.triggers.table_name}"
  }

  depends_on = [google_bigquery_dataset.lab, google_storage_bucket.iceberg_warehouse]
}
