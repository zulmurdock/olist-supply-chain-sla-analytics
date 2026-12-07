<div align="center">

# Olist E-Commerce Supply Chain & Logistics Analytics Warehouse
**Modern Cloud ELT Pipeline · Snowflake Data Warehouse · dbt Core · Executive Power BI**

[![Snowflake](https://img.shields.io/badge/Snowflake-Cloud_DW-29B5E8?style=for-the-badge&logo=snowflake&logoColor=white)](https://www.snowflake.com/)
[![dbt Core](https://img.shields.io/badge/dbt_Core-1.13-FF694B?style=for-the-badge&logo=dbt&logoColor=white)](https://www.getdbt.com/)
[![Power BI](https://img.shields.io/badge/Power_BI-Executive_BI-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)](https://powerbi.microsoft.com/)
[![Python](https://img.shields.io/badge/Python-Pandas_%26_SQLAlchemy-3776AB?style=for-the-badge&logo=python&logoColor=white)](https://www.python.org/)
[![MySQL](https://img.shields.io/badge/MySQL-8.0_Legacy_DW-4479A1?style=for-the-badge&logo=mysql&logoColor=white)](https://www.mysql.com/)
[![dbt CI/CD](https://github.com/zulmurdock/olist-supply-chain-sla-analytics/actions/workflows/dbt_ci.yml/badge.svg?branch=main)](https://github.com/zulmurdock/olist-supply-chain-sla-analytics/actions/workflows/dbt_ci.yml)
[![Live Architecture Explorer](https://img.shields.io/badge/Interactive_DAG_%26_Architecture-Live_Demo-29B5E8?style=for-the-badge&logo=snowflake&logoColor=white)](https://zulmurdock.github.io/olist-supply-chain-sla-analytics/)

*Transforming **99,441 e-commerce orders** and **112,650 line items** into a tested, clustered dimensional star schema driving executive SLA & delivery bottleneck intelligence.*

</div>

[![Live Architecture Explorer](https://img.shields.io/badge/Interactive_DAG_%26_Architecture-Live_Demo-29B5E8?style=for-the-badge&logo=snowflake&logoColor=white)](https://zulmurdock.github.io/olist-supply-chain-sla-analytics/)
---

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
