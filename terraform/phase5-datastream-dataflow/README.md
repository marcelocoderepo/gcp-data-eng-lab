# Fase 5 — Datastream + Dataflow (efêmera)

Cria uma instância Cloud SQL (Postgres) como fonte, um stream Datastream
replicando a tabela `customers` para o BigQuery, e serve de base para rodar o
job Dataflow (template "Datastream to BigQuery").

## Uso

```bash
export TF_VAR_db_password="defina-uma-senha-local"
terraform init
terraform plan
terraform apply
```

O job Dataflow em si (template do Google, "Datastream to BigQuery") não é
gerenciado por este módulo — rode manualmente uma vez, em modo batch, apontando
para o stream criado acima:

```bash
gcloud dataflow jobs run gcp-data-eng-lab-datastream-to-bq \
  --gcs-location gs://dataflow-templates-us-central1/latest/Cloud_Datastream_to_BigQuery \
  --region us-central1 \
  --parameters inputFilePattern=gs://<bucket-datastream>/,\
outputStagingDatasetTemplate=<dataset>,outputDatasetTemplate=<dataset>
```

## Destruir ao final da sessão

```bash
terraform destroy
gcloud sql instances list
gcloud datastream streams list --location=us-central1
gcloud dataflow jobs list --region=us-central1
```
