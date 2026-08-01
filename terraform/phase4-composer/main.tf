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

# FASE EFÊMERA — só aplique quando for praticar orquestração, e destrua ao
# final da mesma sessão. Custa ~US$0,54/hora enquanto estiver no ar (o
# componente mais caro do lab inteiro).
resource "google_project_service" "composer" {
  project = var.project_id
  service = "composer.googleapis.com"

  disable_dependent_services = false
  disable_on_destroy         = false
}

resource "google_composer_environment" "lab" {
  name    = "gcp-data-eng-lab-composer"
  project = var.project_id
  region  = var.region

  config {
    software_config {
      image_version = "composer-3-airflow-2"
    }

    # Menor ambiente possível (Composer 3 usa workloads em vez de node pool
    # fixo; ajuste scheduler/worker/webserver ao mínimo para reduzir custo).
    workloads_config {
      scheduler {
        cpu        = 0.5
        memory_gb  = 1.875
        storage_gb = 1
        count      = 1
      }
      web_server {
        cpu        = 0.5
        memory_gb  = 1.875
        storage_gb = 1
      }
      worker {
        cpu        = 0.5
        memory_gb  = 1.875
        storage_gb = 1
        min_count  = 1
        max_count  = 1
      }
    }

    environment_size = "ENVIRONMENT_SIZE_SMALL"
  }

  depends_on = [google_project_service.composer]
}
