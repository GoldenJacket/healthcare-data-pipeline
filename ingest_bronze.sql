-- Rebuild bronze tables from the CSVs landed in the raw volume. Columns stay strings; dbt staging does the typing.
-- Runs as the first task of the Databricks job, and from load_bronze.py after a local upload.
create or replace table workspace.synthea.patients as
select * from read_files('/Volumes/workspace/synthea/raw/patients.csv', format => 'csv', header => true, inferSchema => false);

create or replace table workspace.synthea.encounters as
select * from read_files('/Volumes/workspace/synthea/raw/encounters.csv', format => 'csv', header => true, inferSchema => false);

create or replace table workspace.synthea.conditions as
select * from read_files('/Volumes/workspace/synthea/raw/conditions.csv', format => 'csv', header => true, inferSchema => false);

create or replace table workspace.synthea.payers as
select * from read_files('/Volumes/workspace/synthea/raw/payers.csv', format => 'csv', header => true, inferSchema => false);

create or replace table workspace.synthea.organizations as
select * from read_files('/Volumes/workspace/synthea/raw/organizations.csv', format => 'csv', header => true, inferSchema => false);
