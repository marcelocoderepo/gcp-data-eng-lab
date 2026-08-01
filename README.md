# GCP Data Engineering Lab

Ambiente de prática na GCP para preparação de entrevista de engenharia de
dados: BigQuery + BigLake (tabelas Iceberg gerenciadas), Dataform, dbt,
Cloud Composer (Airflow gerenciado) e Datastream+Dataflow (CDC). Roda no
crédito de Free Trial ($300 / 90 dias), com Terraform organizado por fases
para poder subir e destruir cada componente de forma isolada e controlar
custo. Irmão do [modern-data-stack-lab](https://github.com/marcelocoderepo/modern-data-stack-lab)
(o mesmo stack rodando 100% local via Docker Compose) — aqui o objetivo é
praticar os serviços gerenciados equivalentes na nuvem real.

## Como usar este repositório

Este repo **não provisiona nada sozinho**. Ele é o scaffold (Terraform +
dbt + docs) que fica versionado; a execução real (terraform plan/apply,
gcloud, confirmações de custo) acontece de forma interativa numa sessão do
Claude Code (ou outro agente) rodando dentro do seu projeto GCP.

1. Leia [`docs/PROMPT.md`](docs/PROMPT.md) — é o runbook com o prompt
   operacional e as regras de segurança/custo.
2. Cole o prompt de `docs/PROMPT.md` numa sessão do Claude Code autenticada
   no seu projeto GCP (`gcloud auth login` + `gcloud config set project`).
3. O agente vai usar os módulos em `terraform/` (um por fase) para
   aplicar/destruir cada fase isoladamente, sempre mostrando o `plan` antes
   e pedindo confirmação para qualquer recurso faturável.

## Arquitetura por fases

```
FASE 0  Billing Budget (guardrail, sempre ativo)
           │
FASE 1  GCS bucket ──▶ BigQuery dataset ──▶ tabela Iceberg (BigLake managed)
           │                                        │
FASE 2  Dataform (SQLX) ───────────────────┐        │
FASE 3  dbt local (Docker) ────────────────┴───▶ mesma tabela orders
           │
FASE 4  Cloud Composer (efêmera) ──▶ orquestra query BigQuery + trigger Dataflow
           │
FASE 5  Cloud SQL (Postgres) ──▶ Datastream (CDC) ──▶ Dataflow ──▶ BigQuery (efêmera)
```

Fases 0-3 podem ficar no ar a semana toda (custo desprezível). Fases 4 e 5
são efêmeras: sobem só quando pedido e devem ser destruídas na mesma sessão
de estudo — ver por quê na seção de custos abaixo.

## Ferramentas e o que cada uma substitui/pratica

| Fase | Ferramenta GCP | Equivalente no modern-data-stack-lab | Papel no lab |
|---|---|---|---|
| 0 | Cloud Billing Budget | — | Alerta de gasto em 25/50/75/90% do teto |
| 1 | Cloud Storage | MinIO | Storage do data lake |
| 1 | BigQuery + BigLake (Iceberg managed table) | Trino + Iceberg REST catalog | Lakehouse: DML, schema evolution, time travel |
| 2 | Dataform | dbt (Trino) | Transformação SQL declarativa, nativa da GCP |
| 3 | dbt (BigQuery, via Docker) | dbt (Trino) | Mesmo dbt, comparando com Dataform sobre o mesmo dataset |
| 4 | Cloud Composer (Airflow gerenciado) | Airflow standalone | Orquestração — DAGs, agendamento |
| 5 | Cloud SQL (Postgres) | Postgres (fonte CDC) | Sistema transacional de origem |
| 5 | Datastream | Debezium | Captura de mudanças (CDC) |
| 5 | Dataflow | Flink | Processamento do stream de CDC até o BigQuery |

## Estimativa de custo por componente

| Componente | Custo aproximado | Observação |
|---|---|---|
| BigQuery (storage + queries) | Centavos | 1 TiB de query grátis/mês, storage é barato |
| BigLake Iceberg table | Centavos | Cobra como storage GCS + queries BigQuery |
| Dataform | Grátis (serviço) | Só paga o compute do BigQuery usado nas transformações |
| dbt local (Docker) | Zero | Roda na sua máquina, só paga as queries no BigQuery |
| Cloud SQL (tier mais barato) | ~US$0,01/hora | Ainda soma storage à parte |
| Cloud Composer 3 (ambiente pequeno) | ~US$0,54/hora (~US$13/dia) | **O mais caro — não deixar ligado sem necessidade** |
| Dataflow | Por vCPU-hora do job | Baixo para um teste pontual e curto |
| Datastream | Backfill grátis até 500 GB/mês; stream ocioso não cobra | Barato para um teste pequeno |

Fontes: [Cloud Composer pricing](https://cloud.google.com/composer/pricing), [Cloud SQL pricing](https://cloud.google.com/sql/pricing), [Datastream pricing](https://cloud.google.com/datastream/pricing), [Dataflow pricing](https://cloud.google.com/dataflow/pricing).

Detalhamento completo e o prompt operacional estão em [`docs/PROMPT.md`](docs/PROMPT.md).

## Pré-requisitos

- [ ] `gcloud auth login` feito e `gcloud config set project <PROJECT_ID>` apontando para o projeto do Free Trial
- [ ] Free Trial ativo — confirmar no [console de billing](https://console.cloud.google.com/billing)
- [ ] Terraform >= 1.5 (`terraform -version`)
- [ ] Docker (usado só para o dbt local — Fase 3, zero custo de cloud)
- [ ] Teto de gasto definido (default US$100, ajustável em `terraform/phase0-budget/terraform.tfvars`)

## Regras de segurança e custo

- Nenhum recurso faturável é criado sem `terraform plan` revisado e confirmação explícita.
- Toda fase efêmera (4 e 5) é destruída ao final da mesma sessão de prática.
- Nenhuma credencial (service account key) é versionada — sempre geradas localmente e cobertas pelo `.gitignore`.
- Orçamento com teto e alertas configurado antes de qualquer outro recurso (Fase 0).

## Estrutura do repositório

```
docs/PROMPT.md                        runbook + prompt operacional para colar no Claude Code
terraform/phase0-budget/              guardrail de custo (billing budget + alertas)
terraform/phase1-bigquery-biglake/    bucket GCS + dataset + tabela Iceberg (BigLake)
terraform/phase2-dataform/            repositório Dataform + modelos SQLX
terraform/phase4-composer/            Cloud Composer (efêmera) + DAG de exemplo
terraform/phase5-datastream-dataflow/ Cloud SQL + Datastream + Dataflow (efêmera)
dbt-lab/                              dbt local via Docker (Fase 3), modelos espelhando o Dataform
scripts/seed_orders.py                gera pedidos fake para popular a tabela da Fase 1
```

## Limpeza rápida (se algo escapar do Terraform)

```bash
gcloud composer environments list --locations=us-central1
gcloud sql instances list
gcloud datastream streams list --location=us-central1
gcloud dataflow jobs list --region=us-central1
```

Comandos completos de destroy por serviço em [`docs/PROMPT.md`](docs/PROMPT.md#comandos-rápidos-de-limpeza-se-algo-escapar-do-terraform).

## Autor

Marcelo Santos ([@marcelocoderepo](https://github.com/marcelocoderepo))
