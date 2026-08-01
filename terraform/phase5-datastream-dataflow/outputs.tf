output "cloud_sql_instance" {
  value = google_sql_database_instance.source.name
}

output "datastream_stream" {
  value = google_datastream_stream.pg_to_bq.stream_id
}
