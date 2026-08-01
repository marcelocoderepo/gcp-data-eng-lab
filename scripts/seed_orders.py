#!/usr/bin/env python3
"""Gera pedidos fake e popula a tabela Iceberg/BigLake criada na Fase 1.

Uso:
    pip install google-cloud-bigquery faker
    python scripts/seed_orders.py --project seu-projeto --dataset data_eng_lab \
        --table orders --rows 800
"""
import argparse
import random
import uuid
from datetime import datetime, timedelta, timezone

from google.cloud import bigquery

REGIONS = ["us-east1", "us-central1", "southamerica-east1", "europe-west1", "asia-southeast1"]


def build_rows(n: int) -> list[dict]:
    now = datetime.now(timezone.utc)
    rows = []
    for i in range(1, n + 1):
        rows.append(
            {
                "order_id": i,
                "customer_id": random.randint(1, max(1, n // 5)),
                "total_amount": round(random.uniform(10, 2000), 2),
                "region": random.choice(REGIONS),
                "updated_at": (now - timedelta(days=random.randint(0, 90))).isoformat(),
            }
        )
    return rows


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--project", required=True)
    parser.add_argument("--dataset", default="data_eng_lab")
    parser.add_argument("--table", default="orders")
    parser.add_argument("--rows", type=int, default=800)
    args = parser.parse_args()

    client = bigquery.Client(project=args.project)
    table_ref = f"{args.project}.{args.dataset}.{args.table}"

    rows = build_rows(args.rows)
    errors = client.insert_rows_json(table_ref, rows)
    if errors:
        raise SystemExit(f"Erro ao inserir linhas: {errors}")

    print(f"{len(rows)} registros inseridos em {table_ref}")


if __name__ == "__main__":
    main()
