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

# FASE EFÊMERA — só aplique quando for praticar CDC, e destrua ao final da
# mesma sessão. Custo: Cloud SQL ~US$0,01/h + Dataflow por vCPU-hora do job +
# Datastream (backfill grátis até 500GB/mês).
locals {
  apis = [
    "sqladmin.googleapis.com",
    "datastream.googleapis.com",
    "dataflow.googleapis.com",
  ]
}

resource "google_project_service" "apis" {
  for_each = toset(local.apis)
  project  = var.project_id
  service  = each.value

  disable_dependent_services = false
  disable_on_destroy         = false
}

resource "google_sql_database_instance" "source" {
  name             = "gcp-data-eng-lab-pg"
  project          = var.project_id
  region           = var.region
  database_version = "POSTGRES_15"

  settings {
    tier = "db-f1-micro" # menor tier disponível
    ip_configuration {
      ipv4_enabled = true
      # Datastream se conecta via IP público + allowlist nesta config mínima;
      # para uso além do lab, prefira Private Service Connect.
      authorized_networks {
        name  = "allow-all-lab-only"
        value = "0.0.0.0/0"
      }
    }
    backup_configuration {
      enabled = true # exigido pelo Datastream para logical replication
    }
  }

  deletion_protection = false

  depends_on = [google_project_service.apis]
}

resource "google_sql_database" "orders_db" {
  name     = "orders_source"
  instance = google_sql_database_instance.source.name
}

resource "google_datastream_connection_profile" "postgres_source" {
  display_name          = "gcp-data-eng-lab-pg-source"
  location              = var.region
  connection_profile_id = "gcp-data-eng-lab-pg-source"
  project               = var.project_id

  postgresql_profile {
    hostname = google_sql_database_instance.source.public_ip_address
    port     = 5432
    username = var.db_user
    password = var.db_password
    database = google_sql_database.orders_db.name
  }
}

resource "google_datastream_connection_profile" "bigquery_dest" {
  display_name          = "gcp-data-eng-lab-bq-dest"
  location              = var.region
  connection_profile_id = "gcp-data-eng-lab-bq-dest"
  project               = var.project_id

  bigquery_profile {}
}

resource "google_datastream_stream" "pg_to_bq" {
  display_name = "gcp-data-eng-lab-pg-to-bq"
  location     = var.region
  stream_id    = "gcp-data-eng-lab-pg-to-bq"
  project      = var.project_id

  source_config {
    source_connection_profile = google_datastream_connection_profile.postgres_source.id
    postgresql_source_config {
      publication      = "datastream_publication"
      replication_slot = "datastream_slot"
      include_objects {
        postgresql_schemas {
          schema = "public"
          postgresql_tables {
            table = "customers"
          }
        }
      }
    }
  }

  destination_config {
    destination_connection_profile = google_datastream_connection_profile.bigquery_dest.id
    bigquery_destination_config {
      data_freshness = "900s"
      single_target_dataset {
        dataset_id = "${var.project_id}:${var.dataset_id}"
      }
    }
  }

  backfill_all {}
}
