output "dataset_id" {
  value = google_bigquery_dataset.lab.dataset_id
}

output "warehouse_bucket" {
  value = google_storage_bucket.iceberg_warehouse.name
}

output "iceberg_table" {
  value = "${var.project_id}.${var.dataset_id}.${var.iceberg_table_name}"
}
