# dbt-lab — Fase 3 (zero custo de cloud)

dbt rodando localmente via Docker contra o mesmo dataset BigQuery da Fase 1,
com modelos equivalentes aos do Dataform (Fase 2) — serve para comparar as
duas ferramentas na prática.

## Pré-requisitos

- Docker instalado
- Dataset e tabela `orders` já criados (Fase 1 do Terraform)
- Uma service account com **BigQuery Data Editor** + **BigQuery Job User**
  (permissão mínima), com a key exportada localmente

## Setup

```bash
cd dbt-lab

# 1. Gere a key da service account (fora do Terraform, não versionar)
gcloud iam service-accounts keys create service-account.json \
  --iam-account=dbt-lab@<PROJECT_ID>.iam.gserviceaccount.com

# 2. Configure o profile
cp profiles.yml.example profiles.yml
# edite profiles.yml com o project_id e dataset corretos

# 3. Suba o dbt
docker compose run --rm dbt debug
```

## Uso

```bash
docker compose run --rm dbt run
docker compose run --rm dbt test
```

## Estrutura

```
meu_projeto/models/staging/   stg_orders — normaliza a tabela Iceberg orders (Fase 1)
meu_projeto/models/marts/     revenue_by_region — agregação de receita por região
```

Compare `revenue_by_region.sql` aqui com
`../terraform/phase2-dataform/models/revenue_by_region.sqlx` — mesma lógica,
sintaxe diferente.

## Segurança

`service-account.json` e `profiles.yml` estão no `.gitignore` — nunca commitar
a key real.
