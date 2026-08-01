"""DAG de exemplo para praticar orquestração no Cloud Composer (Fase 4, efêmera).

Orquestra: 1) uma query no BigQuery sobre a tabela orders (Fase 1),
2) uma tarefa dummy simulando um trigger de Dataflow.
"""
from datetime import datetime

from airflow import DAG
from airflow.operators.python import PythonOperator
from airflow.providers.google.cloud.operators.bigquery import BigQueryInsertJobOperator

PROJECT_ID = "{{ var.value.gcp_project_id }}"
DATASET_ID = "data_eng_lab"


def trigger_dataflow_dummy(**_):
    print("Simulando trigger de um job Dataflow (Fase 5) a partir do Composer.")


with DAG(
    dag_id="lab_smoke_test",
    start_date=datetime(2026, 1, 1),
    schedule=None,
    catchup=False,
    tags=["gcp-data-eng-lab", "fase4"],
) as dag:
    query_bigquery = BigQueryInsertJobOperator(
        task_id="query_orders_by_region",
        configuration={
            "query": {
                "query": f"""
                    SELECT region, COUNT(*) AS total_orders, SUM(total_amount) AS total_revenue
                    FROM `{PROJECT_ID}.{DATASET_ID}.orders`
                    GROUP BY region
                """,
                "useLegacySql": False,
            }
        },
    )

    trigger_dataflow = PythonOperator(
        task_id="trigger_dataflow_dummy",
        python_callable=trigger_dataflow_dummy,
    )

    query_bigquery >> trigger_dataflow
