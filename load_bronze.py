"""Land Synthea CSVs in a Unity Catalog volume, then rebuild the bronze tables with ingest_bronze.sql.

Run this from a laptop when there is new data; the scheduled Databricks job (databricks.yml) re-runs only the
ingest and dbt steps. Tables land in workspace.synthea, the schema the `synthea` dbt source resolves to.
"""

import os
import sys

from databricks.sdk import WorkspaceClient
from databricks.sdk.service.sql import StatementState

HOST = "https://dbc-309a27fe-3ec4.cloud.databricks.com"
WAREHOUSE_ID = "525d6cfe72546efc"
SCHEMA = "workspace.synthea"
VOLUME = "/Volumes/workspace/synthea/raw"
TABLES = ["patients", "encounters", "conditions", "payers", "organizations"]

w = WorkspaceClient(host=HOST, auth_type="external-browser")


def sql(statement):
    r = w.statement_execution.execute_statement(statement=statement, warehouse_id=WAREHOUSE_ID, wait_timeout="50s")
    while r.status.state in (StatementState.PENDING, StatementState.RUNNING):
        r = w.statement_execution.get_statement(r.statement_id)
    if r.status.state != StatementState.SUCCEEDED:
        sys.exit(f"{statement}\n-> {r.status.error.message if r.status.error else r.status.state}")


src = os.environ.get("SYNTHEA_DIR", "data/synthea/csv")
sql(f"create schema if not exists {SCHEMA}")
sql(f"create volume if not exists {SCHEMA}.raw")
for t in TABLES:
    with open(f"{src}/{t}.csv", "rb") as f:
        w.files.upload(f"{VOLUME}/{t}.csv", f, overwrite=True)
    print(f"landed {VOLUME}/{t}.csv")

# Same SQL the Databricks job's ingest_bronze task runs.
with open("ingest_bronze.sql") as f:
    body = "\n".join(line for line in f if not line.lstrip().startswith("--"))
for statement in filter(str.strip, body.split(";")):
    sql(statement)
print(f"rebuilt bronze tables in {SCHEMA}")
