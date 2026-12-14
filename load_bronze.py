"""Land Synthea CSVs in Databricks as bronze tables: upload to a Unity Catalog volume, then CTAS each file.

Columns stay strings; the dbt staging models do the typing. Tables land in workspace.synthea, which is
the schema the `synthea` dbt source resolves to on the databricks target.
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
    sql(
        f"create or replace table {SCHEMA}.{t} as select * from read_files("
        f"'{VOLUME}/{t}.csv', format => 'csv', header => true, inferSchema => false)"
    )
    print(f"loaded {SCHEMA}.{t}")
