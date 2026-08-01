# Runbook — cole isto no Claude Code

Este é o prompt operacional do lab. Ele **não é executado automaticamente** por
nenhum script deste repositório — é para ser colado numa sessão do Claude Code
(ou outro agente com acesso a `gcloud`/Terraform) rodando dentro do projeto GCP
do seu Free Trial.

## Antes de rodar — checklist

- [ ] `gcloud auth login` feito e `gcloud config set project <PROJECT_ID>` apontando para o projeto do Free Trial
- [ ] Confirmar no [console de billing](https://console.cloud.google.com/billing) que o Free Trial ainda está ativo
- [ ] Terraform >= 1.5 instalado (`terraform -version`)
- [ ] Docker instalado (usado só para rodar dbt localmente — não gera custo de cloud)
- [ ] Definido um teto de gasto confortável (o prompt abaixo assume **US$100**, ajuste se quiser outro valor)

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

O ponto de atenção real é o **Cloud Composer**: é o único componente que
continua cobrando por hora mesmo parado sem uso. Por isso ele — e a dupla
Datastream+Dataflow — entram como fases efêmeras no prompt: sobem só quando
você pedir, e são destruídos na mesma sessão.

---

## O PROMPT (cole no Claude Code)

```
Você vai me ajudar a provisionar um ambiente de laboratório na GCP para eu
praticar para uma entrevista de engenheiro de dados. É um projeto de teste
usando crédito de Free Trial ($300 / 90 dias) — custo é uma preocupação
real. Siga estas regras à risca:

REGRAS GERAIS
1. Nunca crie um recurso faturável sem antes me mostrar o `terraform plan`
   (ou equivalente) e esperar minha confirmação explícita.
2. Priorize Terraform (provider google/google-beta) para tudo que ele
   suportar de forma madura. Se algum recurso ainda não tiver suporte
   maduro no provider (ex.: tabelas Iceberg gerenciadas pelo BigQuery via
   BigLake podem exigir `bq`/API direto), use um `null_resource` com
   `local-exec` chamando gcloud/bq, e comente no código por quê.
3. Organize os recursos em módulos Terraform separados por "fase" (uma
   pasta por fase), para eu poder aplicar e destruir cada fase
   isoladamente sem afetar as outras.
4. Toda fase marcada como EFÊMERA abaixo só deve ser aplicada quando eu
   pedir explicitamente "sobe a fase X agora". Ao final da sessão dessa
   fase, me lembre de rodar o destroy e confirme que os recursos
   sumiram antes de encerrarmos.
5. Antes de criar qualquer recurso faturável, configure um Cloud Billing
   Budget (google_billing_budget) com teto de US$100 e alertas em
   25%/50%/75%/90%, notificando meu e-mail cadastrado na conta.
6. Use a região us-central1 (ou a mais barata disponível) e sempre o
   menor tier/tamanho de máquina para cada serviço.
7. Nunca commitar credenciais (service account keys) em nenhum arquivo
   versionado — gere localmente e adicione ao .gitignore.
8. Ao final de cada fase aplicada, gere um resumo em markdown do que foi
   criado, custo estimado por hora do que ficou ativo, e o comando exato
   para destruir aquela fase.

PRÉ-REQUISITOS
- Confirme comigo que `gcloud auth login` e `gcloud config set project
  <PROJECT_ID>` já foram feitos antes de continuar.
- Habilite as APIs necessárias conforme a fase (liste quais antes de
  habilitar): bigquery.googleapis.com, biglake.googleapis.com,
  composer.googleapis.com, datastream.googleapis.com,
  dataflow.googleapis.com, dataform.googleapis.com, run.googleapis.com,
  sqladmin.googleapis.com, billingbudgets.googleapis.com,
  storage.googleapis.com

FASE 0 — Guardrail de custo (rodar primeiro, sempre ativo)
- Terraform: google_billing_budget com teto de US$100 e alertas por
  e-mail nos limiares citados acima.

FASE 1 — BigQuery + Iceberg via BigLake (barato, pode ficar no ar a
semana toda)
- Criar um bucket GCS para os dados Iceberg.
- Criar um dataset BigQuery.
- Criar uma tabela Iceberg gerenciada pelo BigQuery (managed BigLake
  Iceberg table) com colunas de exemplo tipo pedidos: order_id,
  customer_id, total_amount, region, updated_at.
- Popular com uns 500-1000 registros fake (script Python simples é ok).
- Depois de criada, me guie para eu praticar manualmente: DML
  (INSERT/UPDATE/MERGE), schema evolution (ADD COLUMN), time travel
  (SELECT ... FOR SYSTEM_TIME AS OF).

FASE 2 — Dataform sobre a mesma tabela (barato, sem compute extra)
- Criar um repositório Dataform (google_dataform_repository) apontando
  para o dataset da Fase 1.
- Criar 1-2 modelos SQLX simples de transformação (ex.: agregação de
  receita por região) para eu praticar a sintaxe.

FASE 3 — dbt local via Docker (zero custo de cloud)
- Não usar Terraform aqui. Gerar um docker-compose.yml com a imagem
  oficial dbt-bigquery.
- Criar uma service account com permissão mínima (BigQuery Data Editor +
  BigQuery Job User), gerar a key localmente (não commitar), e montar um
  profiles.yml usando essa key.
- Gerar um projeto dbt mínimo com 1-2 models equivalentes aos do
  Dataform (Fase 2), para eu comparar as duas ferramentas na prática.

FASE 4 — Cloud Composer (EFÊMERA — subir só quando eu pedir, destruir na
mesma sessão)
- Antes de aplicar, me avisar: "isso custa ~US$0,54/hora enquanto
  estiver no ar, confirma?"
- Criar o menor ambiente Cloud Composer 3 possível.
- Subir um DAG de exemplo orquestrando: 1) uma query no BigQuery,
  2) uma tarefa dummy simulando um trigger de Dataflow.
- Ao terminar a prática, rodar o destroy do módulo Composer imediatamente
  e confirmar com `gcloud composer environments list` que sumiu.

FASE 5 — Datastream + Dataflow (EFÊMERA — subir só quando eu pedir,
destruir na mesma sessão)
- Antes de aplicar, me avisar o custo estimado (Cloud SQL tier mais
  barato ~US$0,01/h + Dataflow cobrando por vCPU-hora só durante o teste
  + Datastream, que tem backfill grátis até 500GB/mês).
- Criar uma instância Cloud SQL (Postgres, tier mais barato) com uma
  tabela de exemplo.
- Configurar um stream Datastream replicando essa tabela para o
  BigQuery.
- Rodar o job Dataflow (template "Datastream to BigQuery") uma vez, em
  modo batch se possível.
- Ao terminar, destruir Cloud SQL, o stream Datastream, e parar/destruir
  o job Dataflow.

Comece pela Fase 0 e Fase 1. Me mostre o terraform plan antes de aplicar
qualquer coisa, e não avance de fase sem minha confirmação.
```

---

## Comandos rápidos de limpeza (se algo escapar do Terraform)

```bash
# Composer
gcloud composer environments list --locations=us-central1
gcloud composer environments delete <NOME> --location=us-central1

# Cloud SQL
gcloud sql instances list
gcloud sql instances delete <NOME>

# Datastream
gcloud datastream streams list --location=us-central1
gcloud datastream streams delete <NOME> --location=us-central1

# Dataflow (job em execução)
gcloud dataflow jobs list --region=us-central1
gcloud dataflow jobs cancel <JOB_ID> --region=us-central1

# Verificação geral de billing
# Acesse: https://console.cloud.google.com/billing/<BILLING_ACCOUNT_ID>/reports
```

## Ordem sugerida dado o prazo (<1 semana até a entrevista)

1. **Fase 0 + Fase 1** logo no início — fica no ar a semana toda, custo desprezível, cobre a maior parte do que a vaga pede (Iceberg + BigLake).
2. **Fase 2 + Fase 3** em seguida, no mesmo dia ou no seguinte — comparar Dataform vs. dbt na prática é um diferencial forte pra entrevista.
3. **Fase 4** (Composer) numa sessão dedicada de 1-2 horas, destruindo ao final — não precisa ficar no ar entre sessões de estudo.
4. **Fase 5** (Datastream + Dataflow) em outra sessão dedicada, também destruindo ao final.
