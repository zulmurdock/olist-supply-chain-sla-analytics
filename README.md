# Olist Supply Chain Fulfillment & Delivery SLA Analytics

![Python](https://img.shields.io/badge/Python-3.12-3776AB?style=for-the-badge&logo=python&logoColor=white)
![Pandas](https://img.shields.io/badge/Pandas-2.2-150458?style=for-the-badge&logo=pandas&logoColor=white)
![MySQL](https://img.shields.io/badge/MySQL-8.0-4479A1?style=for-the-badge&logo=mysql&logoColor=white)
![Power BI](https://img.shields.io/badge/Power_BI-Desktop-F2C811?style=for-the-badge&logo=powerbi&logoColor=black)
![DAX](https://img.shields.io/badge/DAX-Star_Schema_%26_What--If-2E7D32?style=for-the-badge)


An end-to-end supply chain analytics pipeline and interactive 3-page Power BI executive dashboard evaluating **99,441 e-commerce orders** (`96,470` valid delivered orders, `112,650` line items, `R$ 13.59M` GMV) across Brazil from September 2016 to August 2018.

The solution uncovers the root causes behind Olist's **93.23% On-Time In-Full (OTIF)** performance (`-1.77 pp` below the `95.0%` SLA target), isolates high-friction interstate shipping corridors and bulky freight bottlenecks, quantifies how late deliveries trigger a **10× surge in 1-star customer complaints**, and provides a dynamic **What-If Carrier Transit Speedup simulator**.

---

## Dashboard Preview

### 1. Executive Fulfillment & SLA Overview
![Executive Fulfillment](assets/screenshots/01-executive-fulfillment.png)

### 2. Lane & Seller Bottlenecks
![Lane & Seller Bottlenecks](assets/screenshots/02-lane-seller-bottlenecks.png)

### 3. CSAT Impact & What-If SLA Simulator
![CSAT Impact & SLA Simulation](assets/screenshots/03-csat-impact-sla-sim.png)

---

## Key Analytical Findings & Business Impact

| Metric / Dimension | Observed Performance | Operational Insight |
| :--- | :--- | :--- |
| **Overall OTIF Rate** | **93.23%** (`89,936` on-time / `6,534` late) | Falls **1.77 pp** short of the 95.0% SLA benchmark, driven primarily by middle-mile carrier transit rather than seller handling. |
| **End-to-End Lead Time** | **12.56 Days** (`0.43d` approval · `2.81d` seller · `9.33d` transit) | Carrier transit accounts for **74.3%** of total order-to-door cycle time; seller handling remains consistent (`2.69d–2.89d`) across all regions. |
| **Regional SLA Disparity** | **Northeast: 87.28%** (`20.01d`) vs. **Southeast: 93.88%** (`10.75d`) | Northern and Northeastern deliveries take nearly **2× longer** due to Southeast-concentrated seller inventory (`SP`, `MG`, `RJ`). |
| **Top High-Friction Lanes** | **`SP -> MA`: 19.07% late** · **`SP -> PI`: 16.41%** · **`SP -> RJ`: 14.07%** | Interstate shipments originating in São Paulo (`SP`) to Maranhão (`MA`), Piauí (`PI`), and high-volume Rio de Janeiro (`RJ`) represent the highest SLA failure risk. |
| **Product Weight Impact** | **Bulky (`>10kg`): 9.52% late** vs. **Light (`<500g`): 6.39% late** | Bulky items experience a **+49% higher late-delivery rate** and longer average carrier transit (`9.94d` vs. `8.89d`), while light items carry the highest freight-to-GMV ratio (`19.71%`). |
| **CSAT & 1-Star Collapse** | **Early (`>2d`): 4.30 ★ (`6.5%` 1-star)** $\rightarrow$ **Late (`7+d`): 1.70 ★ (`67.9%` 1-star)** | Customer review scores drop sharply by **2.60 stars** once deliveries miss the promised window, with 1-star complaint rates surging more than **10-fold**. |
| **What-If Speedup (`+2.0d`)** | **OTIF rises to 94.65% (`+1,374` late orders recovered)** | Shaving just **2.0 days** off late-order carrier transit lifts national OTIF by **+1.42 pp** and boosts Northeast OTIF from **87.3%** to **89.3%**. |

---

## Architecture & Data Model

```text
Raw Olist CSVs (9 Tables)
       │
       ▼  Python (Pandas / NumPy / SQLAlchemy)
Data Cleaning, Timestamp Validation & Feature Engineering
       │
       ▼  MySQL Star Schema Warehouse (olist_dw)
┌─────────────────┐      ┌──────────────────────┐      ┌─────────────────┐
│  dim_customer   │◄────┐│     fact_orders      │┌────►│    dim_date     │
└─────────────────┘     ││  (99,441 orders)     ││     └─────────────────┘
                        ├──────────────────────┤┤
┌─────────────────┐     ││   fact_orderitems    ││     ┌─────────────────┐
│   dim_seller    │◄────┤│  (112,650 items)     │├────►│   dim_product   │
└─────────────────┘     └──────────────────────┘│     └─────────────────┘
                                                 │     ┌─────────────────┐
                                                 └────►│    _Measures    │
                                                       │ (DAX & What-If) │
                                                       └─────────────────┘
       │
       ▼  Power BI Desktop
3-Page Interactive Executive Report + What-If Parameter Simulation
```

### Warehouse Tables & Engineered Features
* **`fact_orders` (`99,441` rows):** Order-level lifecycle timestamps, `is_valid_delivered` flag (`96,470` valid delivered orders excluding canceled/unavailable/missing delivery timestamps), `days_vs_estimate`, `delay_bucket` (`Early (>2d)` through `Severely Late (7+d)`), `approval_days`, `seller_handling_days`, `carrier_transit_days`, `total_delivery_days`, `total_payment_value`, and `review_score`.
* **`fact_orderitems` (`112,650` rows):** Line-item grain linking sellers, products, and orders, enriched with origin-destination `Shipping Lane` (`seller_state -> customer_state`), `price` (Item GMV), and `freight_value`.
* **`dim_customer` & `dim_seller`:** Geolocation coordinates (`lat`/`lng`), standardized state codes, and Brazilian macro-regions (`Southeast`, `South`, `Northeast`, `Center-West`, `North`).
* **`dim_product`:** English category mappings, physical dimensions, and engineered `weight_tier` classifications (`Light (<500g)`, `Medium (500g-2kg)`, `Heavy (2-10kg)`, `Bulky (>10kg)`).
* **`dim_date`:** Continuous calendar dimension supporting chronological monthly volume vs. OTIF trend analysis.

---

## Dashboard Pages & Visual Design

1. **Page 1 — `Executive Fulfillment`:**
   * **Executive KPI Cards:** `OTIF %` (`93.23%`), `Delivered Orders` (`96,470`), `Avg Delivery Days` (`12.56d` stage breakdown), and `Avg Review Score` (`4.16 ★`) with dynamic variance subtitles.
   * **Monthly Trend Combo Chart:** Tracks monthly order scaling (`2017-01` to `2018-08`) against OTIF % dips during peak Q4/Q1 demand surges.
   * **Regional Lead-Time Stacked Bar & SLA Summary Matrix:** Isolates approval, seller handling, and carrier transit stages alongside conditional data bars.
2. **Page 2 — `Lane & Seller Bottlenecks`:**
   * **Geographic Order Footprint:** Offline coordinate-based regional scatter map plotting all 27 Brazilian states sized by delivered order volume.
   * **Top 10 High-Friction Shipping Corridors:** Ranks interstate lanes with $\ge 300$ delivered orders by late-delivery failure rate (`SP -> MA` at `19.07%`).
   * **Freight Economics & Transit Delay Matrix:** Evaluates line-item volume, GMV, freight cost, freight-to-GMV %, transit days, and late-delivery rates across product weight tiers and categories.
3. **Page 3 — `CSAT Impact & SLA Sim`:**
   * **What-If Carrier Transit Speedup Slicer (`0.0` to `7.0` days):** Dynamically recalculates `Projected OTIF %` and recovered late order counts in real time.
   * **CSAT & 1-Star Collapse Curve:** Dual-axis combo chart mapping review score erosion and 1-star complaint spikes across delivery variance buckets.
   * **Regional Baseline vs. Simulated OTIF Comparison:** Zoomed (`82%–100%`) clustered bar chart highlighting regional SLA recovery under simulated transit improvements.

---

## Repository Structure

```text
olist-supply-chain-sla-analytics/
├── assets/
│   └── screenshots/
│       ├── 01-executive-fulfillment.png
│       ├── 02-lane-seller-bottlenecks.png
│       └── 03-csat-impact-sla-sim.png
├── data/                        # Raw & processed dataset documentation
├── sql/
│   ├── 01_schema_ddl.sql        # MySQL star schema tables, keys & indexes
│   └── 02_sla_analytics.sql     # Analytical SQL queries (OTIF, corridors, CSAT)
├── src/
│   └── etl_olist_warehouse.py   # Python cleaning, deduplication & MySQL loader
├── powerbi/
│   └── Olist_Supply_Chain_SLA.pbix
└── README.md
```

---

## Strategic Recommendations

1. **Pre-Position Fast-Moving Inventory in Northeast Fulfillment Hubs:** Establishing regional cross-docking or 3PL fulfillment nodes in Bahia (`BA`) or Pernambuco (`PE`) for top Southeast sellers can cut `16.64d` Northeast carrier transit times by `3–5 days`, pushing regional OTIF above `92%`.
2. **Enforce Carrier SLA Penalties & Multi-Carrier Routing on Top 10 Corridors:** Re-bid carrier contracts on `SP -> MA` (`19.07%` late), `SP -> PI` (`16.41%`), and `SP -> RJ` (`14.07%`), routing high-risk parcels to alternative regional express carriers.
3. **Separate Freight SLA Buffers for Bulky (`>10kg`) SKUs:** Adjust estimated delivery promise windows and dedicated LTL (less-than-truckload) carrier SLAs for bulky goods (`9.52%` late rate) to prevent preventable 1-star review spikes.

---

## Tech Stack

* **Data Engineering & ETL:** Python (`Pandas`, `NumPy`, `SQLAlchemy`, `PyMySQL`)
* **Data Warehousing & Querying:** MySQL 8.0 (Star Schema Modeling, CTEs, Window Functions)
* **Business Intelligence & Simulation:** Power BI Desktop (DAX, What-If Parameters, Dynamic Reference Labels, Custom Dark-Pastel Theme)
