


<div align="center">

# Olist E-Commerce Supply Chain & Logistics Analytics Warehouse
**Modern Cloud ELT Pipeline · Snowflake Data Warehouse · dbt Core · Executive Power BI**

[![Snowflake](https://img.shields.io/badge/Snowflake-Cloud_DW-29B5E8?style=for-the-badge&logo=snowflake&logoColor=white)](https://www.snowflake.com/)
[![dbt Core](https://img.shields.io/badge/dbt_Core-1.13-FF694B?style=for-the-badge&logo=dbt&logoColor=white)](https://www.getdbt.com/)
[![Power BI](https://img.shields.io/badge/Power_BI-Executive_BI-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)](https://powerbi.microsoft.com/)
[![Python](https://img.shields.io/badge/Python-Pandas_%26_SQLAlchemy-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org/)
[![MySQL](https://img.shields.io/badge/MySQL-8.0_Legacy_DW-4479A1?style=for-the-badge&logo=mysql&logoColor=white)](https://www.mysql.com/)
[![dbt CI/CD](https://img.shields.io/github/actions/workflow/status/zulmurdock/olist-supply-chain-sla-analytics/dbt_ci.yml?branch=main&style=for-the-badge&logo=githubactions&logoColor=white&label=DBT_CI%2FCD)](https://github.com/zulmurdock/olist-supply-chain-sla-analytics/actions/workflows/dbt_ci.yml)
[![Live Architecture Explorer](https://img.shields.io/badge/Interactive_DAG_%26_Architecture-Live_Demo-29B5E8?style=for-the-badge&logo=snowflake&logoColor=white)](https://zulmurdock.github.io/olist-supply-chain-sla-analytics/)

*Transforming **99,441 e-commerce orders** and **112,650 line items** into a tested, clustered dimensional star schema driving executive SLA & delivery bottleneck intelligence.*

</div>



## Project Summary

Supply chain delays directly erode customer retention in high-volume e-commerce marketplaces. This project engineers an end-to-end analytics platform on the **Brazilian E-Commerce Public Dataset by Olist**, bridging raw multi-table ingestion to executive decision-making.

Originally built as a Python-to-MySQL Star Schema warehouse, the pipeline was re-architected into a **production-grade cloud ELT stack** using **Snowflake** and **dbt Core**:

* **Cloud Warehousing (`Snowflake`):** Separated raw ingestion (`OLIST_DW.RAW`) from analytics consumption (`OLIST_DW.ANALYTICS`), leveraging micro-partition date clustering and native geospatial `HAVERSINE()` functions.
* **Analytics Engineering (`dbt Core`):** Replaced monolithic scripts with **14 modular SQL models** (`8 staging views → 6 dimensional & fact tables`) governed by **17 automated data quality tests**.
* **Executive Business Intelligence (`Power BI`):** Connected via sequential ODBC to power a dark-mode multi-page dashboard tracking stage-by-stage fulfillment SLAs, carrier transit delays, freight ratios, and what-if delivery speedup simulations.

---

## System Architecture

```mermaid
flowchart LR
    A[("Raw Olist CSVs\n(9 Relational Files)")] -->|Stage & Copy| B[("Snowflake RAW\n(OLIST_DW.RAW)")]
    B -->|dbt run| C["dbt Staging Layer\n(8 Cleaned Views)"]
    C -->|dbt run + test| D[("Snowflake Marts\n(Clustered Star Schema)")]
    D -->|ODBC Connector| E["Power BI Desktop\n(DAX SLAs & What-If)"]

    style B fill:#1b365d,stroke:#29B5E8,color:#fff
    style C fill:#3b231e,stroke:#FF694B,color:#fff
    style D fill:#1b365d,stroke:#29B5E8,color:#fff
    style E fill:#332b00,stroke:#F2C811,color:#fff
```

### Interactive dbt Lineage Graph (DAG)
> *All 9 raw sources flow through standardized staging views into tested star-schema marts with automated dependency resolution.*

![dbt Lineage DAG](assets/screenshots/dbt_lineage_dag.png)

---

## Star Schema Data Model (`OLIST_DW`)

| Table | Type & Grain | Snowflake Optimization | Engineered Business Logic |
| :--- | :--- | :--- | :--- |
| **`fact_orders`** | **Fact** · `order_id`<br>*(99,441 rows)* | Clustered by<br>`order_purchase_timestamp` | Stage-level SLA durations (`approval_hrs`, `seller_handling_hrs`, `carrier_transit_hrs`), `days_vs_estimate`, `is_delivered_valid`, `is_on_time`, and 6-tier `delay_bucket` classification. |
| **`fact_orderitems`** | **Fact** · `(order_id, order_item_id)`<br>*(112,650 rows)* | Clustered by<br>`shipping_limit_date` | Native Snowflake `HAVERSINE()` shipping distance (km), `freight_to_price_pct`, `is_cross_state`, and `seller_missed_cutoff` compliance flag. |
| **`dim_customer`** | **Dimension** · `customer_id`<br>*(99,441 rows)* | Materialized Table | Geolocation zip-code centroids (`customer_lat`, `customer_lng`), title-cased city names, and Brazilian macro-region classification (`Southeast`, `South`, `Northeast`, `Center-West`, `North`). |
| **`dim_seller`** | **Dimension** · `seller_id`<br>*(3,095 rows)* | Materialized Table | Seller zip-code coordinates (`seller_lat`, `seller_lng`) and macro-region mapping for cross-state route analysis. |
| **`dim_product`** | **Dimension** · `product_id`<br>*(32,951 rows)* | Materialized Table | English category translation, median-imputed physical dimensions, `product_volume_cm3`, and 4-tier `weight_tier` segmentation. |
| **`dim_date`** | **Dimension** · `date_key`<br>*(852 rows)* | Generated via `GENERATOR()` | Complete calendar spine (`2016-09-01` to `2018-12-31`) with fiscal quarters, ISO day-of-week indexing, and `is_weekend` flags. |


---


https://github.com/user-attachments/assets/366b2a63-20f6-4b8d-ac28-22377d5f5eb4

## Architecture & Data Model

<!-- Drag and drop your architecture-flow.mp4 directly onto GitHub's README editor here so GitHub inserts its native video player link -->

<details>
<summary><strong>Click to expand interactive clickable Mermaid architecture diagram</strong></summary>

```mermaid
%% Generated by https://gitdiagram.com/zulmurdock/olist-supply-chain-sla-analytics
flowchart TD

subgraph group_ingestion["Raw Ingestion"]
  node_raw_csvs(("Raw Olist CSVs"))
  node_snowflake_raw[("Snowflake RAW Schema")]
end

subgraph group_staging["dbt Staging"]
  node_stg_orders["Staging Orders<br/>[stg_orders.sql]"]
  node_stg_order_items["Staging Order Items"]
  node_stg_order_payments["Staging Payments"]
  node_stg_order_reviews["Staging Reviews"]
  node_stg_customers["Staging Customers<br/>[stg_customers.sql]"]
  node_stg_sellers["Staging Sellers<br/>[stg_sellers.sql]"]
  node_stg_products["Staging Products<br/>[stg_products.sql]"]
  node_stg_geolocation["Staging Geolocation"]
end

subgraph group_marts["Dimensional Marts"]
  node_fact_orders["Fact Orders<br/>[fact_orders.sql]"]
  node_fact_orderitems["Fact Order Items"]
  node_dim_customer["Dim Customer<br/>[dim_customer.sql]"]
  node_dim_seller["Dim Seller<br/>[dim_seller.sql]"]
  node_dim_product["Dim Product<br/>[dim_product.sql]"]
  node_dim_date["Dim Date<br/>[dim_date.sql]"]
  node_dbt_tests["dbt Schema Tests<br/>[schema.yml]"]
  node_snowflake_analytics[("Snowflake Analytics Schema")]
end

subgraph group_bi_reporting["Executive BI"]
  node_powerbi["Power BI Dashboards"]
  node_sla_analytics_sql["SLA Analytics SQL"]
end

subgraph group_legacy_pipeline["Legacy ETL"]
  node_legacy_etl["Legacy Python ETL"]
  node_mysql_dw[("MySQL Warehouse")]
end

node_executive(("Executive Analyst"))

node_executive -->|"uses dashboards"| node_powerbi
node_legacy_etl -->|"reads CSVs"| node_raw_csvs
node_legacy_etl -->|"loads tables"| node_mysql_dw
node_stg_orders -->|"reads raw"| node_snowflake_raw
node_stg_order_items -->|"reads raw"| node_snowflake_raw
node_stg_order_payments -->|"reads raw"| node_snowflake_raw
node_stg_order_reviews -->|"reads raw"| node_snowflake_raw
node_stg_customers -->|"reads raw"| node_snowflake_raw
node_stg_sellers -->|"reads raw"| node_snowflake_raw
node_stg_products -->|"reads raw"| node_snowflake_raw
node_stg_geolocation -->|"reads raw"| node_snowflake_raw
node_stg_orders -->|"feeds fact"| node_fact_orders
node_stg_order_payments -.->|"feeds fact"| node_fact_orders
node_stg_order_reviews -.->|"feeds fact"| node_fact_orders
node_stg_order_items -->|"feeds fact"| node_fact_orderitems
node_stg_customers -->|"feeds dimension"| node_dim_customer
node_stg_geolocation -.->|"feeds centroids"| node_dim_customer
node_stg_sellers -->|"feeds dimension"| node_dim_seller
node_stg_geolocation -.->|"feeds centroids"| node_dim_seller
node_stg_products -->|"feeds dimension"| node_dim_product
node_fact_orders -->|"materializes"| node_snowflake_analytics
node_fact_orderitems -->|"materializes"| node_snowflake_analytics
node_dim_customer -->|"materializes"| node_snowflake_analytics
node_dim_seller -->|"materializes"| node_snowflake_analytics
node_dim_product -->|"materializes"| node_snowflake_analytics
node_dim_date -->|"materializes"| node_snowflake_analytics
node_dbt_tests -->|"validates"| node_fact_orders
node_dbt_tests -->|"validates"| node_fact_orderitems
node_dbt_tests -->|"validates"| node_dim_customer
node_powerbi -->|"queries via ODBC"| node_snowflake_analytics
node_sla_analytics_sql -->|"analyzes marts"| node_snowflake_analytics

click node_stg_orders "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/staging/stg_orders.sql"
click node_stg_order_items "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/staging/stg_order_items.sql"
click node_stg_order_payments "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/staging/stg_order_payments.sql"
click node_stg_order_reviews "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/staging/stg_order_reviews.sql"
click node_stg_customers "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/staging/stg_customers.sql"
click node_stg_sellers "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/staging/stg_sellers.sql"
click node_stg_products "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/staging/stg_products.sql"
click node_stg_geolocation "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/staging/stg_geolocation.sql"
click node_fact_orders "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/marts/fact_orders.sql"
click node_fact_orderitems "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/marts/fact_orderitems.sql"
click node_dim_customer "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/marts/dim_customer.sql"
click node_dim_seller "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/marts/dim_seller.sql"
click node_dim_product "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/marts/dim_product.sql"
click node_dim_date "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/marts/dim_date.sql"
click node_dbt_tests "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/olist_dbt/models/marts/schema.yml"
click node_powerbi "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/powerbi/olist_supply_chain.pbix"
click node_sla_analytics_sql "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/sql/02_sla_analytics.sql"
click node_legacy_etl "https://github.com/zulmurdock/olist-supply-chain-sla-analytics/blob/main/scripts/etl_olist_warehouse.py"

classDef toneNeutral fill:#f8fafc,stroke:#334155,stroke-width:1.5px,color:#0f172a
classDef toneBlue fill:#dbeafe,stroke:#2563eb,stroke-width:1.5px,color:#172554
classDef toneAmber fill:#fef3c7,stroke:#d97706,stroke-width:1.5px,color:#78350f
classDef toneMint fill:#dcfce7,stroke:#16a34a,stroke-width:1.5px,color:#14532d
classDef toneRose fill:#ffe4e6,stroke:#e11d48,stroke-width:1.5px,color:#881337
classDef toneIndigo fill:#e0e7ff,stroke:#4f46e5,stroke-width:1.5px,color:#312e81
classDef toneTeal fill:#ccfbf1,stroke:#0f766e,stroke-width:1.5px,color:#134e4a
class node_raw_csvs,node_snowflake_raw toneBlue
class node_stg_orders,node_stg_order_items,node_stg_order_payments,node_stg_order_reviews,node_stg_customers,node_stg_sellers,node_stg_products,node_stg_geolocation toneAmber
class node_fact_orders,node_fact_orderitems,node_dim_customer,node_dim_seller,node_dim_product,node_dim_date,node_dbt_tests,node_snowflake_analytics toneMint
class node_powerbi,node_sla_analytics_sql toneRose
class node_legacy_etl,node_mysql_dw,node_executive toneIndigo
```

</details>

---

## Analytics Engineering & Data Quality (`olist_dbt/`)

The transformation layer follows dbt best practices to ensure reproducibility, lineage transparency, and zero silent data corruption:

1. **Staging Layer (`models/staging/` — Views):**
   * `stg_orders`, `stg_order_items`, `stg_order_payments`, `stg_order_reviews`, `stg_customers`, `stg_sellers`, `stg_products`, `stg_geolocation`
   * Handles source aliasing (`sources.yml`), review deduplication via `QUALIFY ROW_NUMBER()`, missing timestamp imputation, and median dimension filling.
2. **Marts Layer (`models/marts/` — Tables):**
   * `dim_customer`, `dim_seller`, `dim_product`, `dim_date`, `fact_orders`, `fact_orderitems`
   * Materializes query-ready dimensional tables with Snowflake clustering keys for fast Power BI imports.
3. **Automated Test Suite (`models/marts/schema.yml` — 17 Tests):**
   * **Entity Integrity:** `unique` and `not_null` assertions on every dimension and fact primary key.
   * **Domain Validation:** `accepted_values` enforcement on macro-region classifications.
   * **Referential Integrity:** Foreign-key `relationships` tests verifying every fact record resolves cleanly to `dim_customer`, `dim_seller`, `dim_product`, `dim_date`, and `fact_orders`.

---

## Repository Structure

```text
olist-supply-chain-analytics/
├── assets/                          # dbt DAG lineage & Power BI dashboard visuals
├── olist_dbt/                       # dbt Core Analytics Engineering project
│   ├── models/
│   │   ├── staging/                 # sources.yml + 8 staging SQL views
│   │   └── marts/                   # schema.yml (17 tests) + 6 star schema marts
│   └── dbt_project.yml              # Model materialization & folder configuration
├── etl_olist_warehouse.py           # Legacy Python/Pandas ETL pipeline (MySQL 8.0)
├── Olist_Snowflake.pbix             # Power BI executive report connected to Snowflake
├── .gitignore                       # Blocks credentials, profiles.yml, venv, and raw CSVs
└── README.md                        # Project documentation
```

---

## Quickstart & Local Reproduction

<details>
<summary><b>1. Configure Snowflake Connection Profile (<code>~/.dbt/profiles.yml</code>)</b></summary>

Create `profiles.yml` in your local user directory (`C:\Users\<user>\.dbt\profiles.yml` or `~/.dbt/profiles.yml`) outside the repository:

```yaml
olist_dbt:
  target: dev
  outputs:
    dev:
      type: snowflake
      account: <your_snowflake_account>
      user: <your_snowflake_username>
      password: <your_snowflake_password>
      role: ACCOUNTADMIN
      database: OLIST_DW
      warehouse: ANALYTICS_WH
      schema: DBT_DEV
      threads: 4
```
</details>

<details>
<summary><b>2. Execute dbt Models, Data Tests & Lineage Docs</b></summary>

```bash
# Navigate to the dbt project directory
cd olist_dbt

# Validate Snowflake connection & configuration
dbt debug

# Build all 14 models and execute all 17 data quality tests
dbt build

# Generate and launch interactive lineage documentation
dbt docs generate
dbt docs serve
```
</details>

<details>
<summary><b>3. Connect & Refresh Power BI Desktop</b></summary>

1. Open **`Olist_Snowflake.pbix`** in Power BI Desktop.
2. When prompted, authenticate with your Snowflake credentials (`Warehouse: ANALYTICS_WH`) using the standard ODBC driver (`Implementation="2.0"` disabled).
3. Click **Refresh** in the Home ribbon to load the latest Snowflake marts.
</details>
