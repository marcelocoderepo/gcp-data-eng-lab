terraform {
  required_version = ">= 1.5"
  required_providers {
    google-beta = {
      source  = "hashicorp/google-beta"
      version = "~> 5.0"
    }
  }
}

# google_dataform_repository ainda só está disponível no provider
# google-beta (não no google GA) — conforme a regra 2 do prompt, usamos
# google-beta especificamente para este recurso.
provider "google-beta" {
  project = var.project_id
  region  = var.region
}

resource "google_project_service" "dataform" {
  provider = google-beta
  project  = var.project_id
  service  = "dataform.googleapis.com"

  disable_dependent_services = false
  disable_on_destroy         = false
}

resource "google_dataform_repository" "lab" {
  provider = google-beta
  project  = var.project_id
  region   = var.region
  name     = "gcp-data-eng-lab-dataform"

  depends_on = [google_project_service.dataform]
}
