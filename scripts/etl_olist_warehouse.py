import os
import numpy as np
import pandas as pd
from sqlalchemy import create_engine, text
from urllib.parse import quote_plus

# --- CONFIGURATION ---
DB_USER = "root"
DB_PASS = "yourpassword"  # <-- Replace with your MySQL password
DB_HOST = "localhost"
DB_PORT = 3306
DB_NAME = "olist_supply_chain_dw"

RAW_DIR = os.path.join("data", "raw")

CONN_STR = f"mysql+pymysql://{DB_USER}:{quote_plus(DB_PASS)}@{DB_HOST}:{DB_PORT}/{DB_NAME}?charset=utf8mb4"
STATE_TO_REGION = {
    "SP": "Southeast", "RJ": "Southeast", "MG": "Southeast", "ES": "Southeast",
    "PR": "South", "SC": "South", "RS": "South",
    "BA": "Northeast", "PE": "Northeast", "CE": "Northeast", "MA": "Northeast",
    "PB": "Northeast", "RN": "Northeast", "AL": "Northeast", "SE": "Northeast", "PI": "Northeast",
    "DF": "Center-West", "GO": "Center-West", "MT": "Center-West", "MS": "Center-West",
    "AM": "North", "PA": "North", "RO": "North", "TO": "North", "AC": "North", "AP": "North", "RR": "North",
}


def haversine_km(lat1, lon1, lat2, lon2):
    r = 6371.0
    phi1, phi2 = np.radians(lat1), np.radians(lat2)
    dphi = np.radians(lat2 - lat1)
    dlambda = np.radians(lon2 - lon1)
    a = np.sin(dphi / 2.0) ** 2 + np.cos(phi1) * np.cos(phi2) * np.sin(dlambda / 2.0) ** 2
    return 2 * r * np.arctan2(np.sqrt(a), np.sqrt(1 - a))


def main():
    print("1. Loading raw Olist CSVs...")
    orders = pd.read_csv(os.path.join(RAW_DIR, "olist_orders_dataset.csv"))
    items = pd.read_csv(os.path.join(RAW_DIR, "olist_order_items_dataset.csv"))
    payments = pd.read_csv(os.path.join(RAW_DIR, "olist_order_payments_dataset.csv"))
    reviews = pd.read_csv(os.path.join(RAW_DIR, "olist_order_reviews_dataset.csv"))
    products = pd.read_csv(os.path.join(RAW_DIR, "olist_products_dataset.csv"))
    customers = pd.read_csv(os.path.join(RAW_DIR, "olist_customers_dataset.csv"))
    sellers = pd.read_csv(os.path.join(RAW_DIR, "olist_sellers_dataset.csv"))
    geo = pd.read_csv(os.path.join(RAW_DIR, "olist_geolocation_dataset.csv"))
    trans = pd.read_csv(os.path.join(RAW_DIR, "product_category_name_translation.csv"))

    # --- 2. GEOLOCATION CENTROIDS ---
    print("2. Building Geolocation & Location Dimensions...")
    geo_clean = (
        geo.groupby("geolocation_zip_code_prefix", as_index=False)
        .agg(lat=("geolocation_lat", "mean"), lng=("geolocation_lng", "mean"))
    )

    dim_customer = customers.merge(
        geo_clean, left_on="customer_zip_code_prefix", right_on="geolocation_zip_code_prefix", how="left"
    )
    dim_customer["customer_city"] = dim_customer["customer_city"].str.title()
    dim_customer["customer_region"] = dim_customer["customer_state"].map(STATE_TO_REGION).fillna("Other")
    dim_customer = dim_customer[[
        "customer_id", "customer_unique_id", "customer_zip_code_prefix",
        "customer_city", "customer_state", "customer_region", "lat", "lng"
    ]].rename(columns={"lat": "customer_lat", "lng": "customer_lng"})

    dim_seller = sellers.merge(
        geo_clean, left_on="seller_zip_code_prefix", right_on="geolocation_zip_code_prefix", how="left"
    )
    dim_seller["seller_city"] = dim_seller["seller_city"].str.title()
    dim_seller["seller_region"] = dim_seller["seller_state"].map(STATE_TO_REGION).fillna("Other")
    dim_seller = dim_seller[[
        "seller_id", "seller_zip_code_prefix", "seller_city",
        "seller_state", "seller_region", "lat", "lng"
    ]].rename(columns={"lat": "seller_lat", "lng": "seller_lng"})

    # --- 3. DIM_PRODUCT ---
    print("3. Building Dim_Product...")
    extra_map = pd.DataFrame({
        "product_category_name": ["pc_gamer", "portateis_cozinha_e_preparadores_de_alimentos"],
        "product_category_name_english": ["pc_gamer", "portable_kitchen_appliances"],
    })
    trans_full = pd.concat([trans, extra_map], ignore_index=True).drop_duplicates("product_category_name")

    dim_product = products.merge(trans_full, on="product_category_name", how="left")
    dim_product["category_name_pt"] = dim_product["product_category_name"].fillna("uncategorized")
    dim_product["category_name_en"] = (
        dim_product["product_category_name_english"]
        .fillna("uncategorized")
        .str.replace("_", " ")
        .str.title()
    )
    for col in ["product_weight_g", "product_length_cm", "product_height_cm", "product_width_cm"]:
        dim_product[col] = dim_product[col].fillna(dim_product[col].median())

    dim_product["product_volume_cm3"] = (
        dim_product["product_length_cm"] * dim_product["product_height_cm"] * dim_product["product_width_cm"]
    )
    dim_product["weight_tier"] = pd.cut(
        dim_product["product_weight_g"],
        bins=[-1, 500, 2000, 10000, np.inf],
        labels=["Light (<500g)", "Medium (500g-2kg)", "Heavy (2-10kg)", "Bulky (>10kg)"],
    ).astype(str)

    dim_product = dim_product[[
        "product_id", "category_name_pt", "category_name_en",
        "product_weight_g", "product_length_cm", "product_height_cm",
        "product_width_cm", "product_volume_cm3", "weight_tier"
    ]]

    # --- 4. DIM_DATE ---
    print("4. Building Dim_Date...")
    dates = pd.date_range("2016-09-01", "2018-12-31", freq="D")
    dim_date = pd.DataFrame({
        "date_key": dates.strftime("%Y%m%d").astype(int),
        "full_date": dates.date,
        "year": dates.year,
        "quarter": dates.quarter,
        "year_quarter": dates.year.astype(str) + "-Q" + dates.quarter.astype(str),
        "month_num": dates.month,
        "month_name": dates.strftime("%B"),
        "year_month": dates.strftime("%Y-%m"),
        "day_of_week": dates.dayofweek + 1,
        "day_name": dates.strftime("%A"),
        "is_weekend": (dates.dayofweek >= 5).astype(int),
    })

    # --- 5. FACT_ORDERS ---
    print("5. Engineering Fact_Orders...")
    ts_cols = [
        "order_purchase_timestamp",
        "order_approved_at",
        "order_delivered_carrier_date",
        "order_delivered_customer_date",
        "order_estimated_delivery_date",
    ]
    for c in ts_cols:
        orders[c] = pd.to_datetime(orders[c], errors="coerce")

    # Impute 14 missing approval timestamps on delivered orders with purchase timestamp
    mask_imp_app = (orders["order_status"] == "delivered") & (orders["order_approved_at"].isna())
    orders.loc[mask_imp_app, "order_approved_at"] = orders.loc[mask_imp_app, "order_purchase_timestamp"]

    # Pre-aggregate items, payments, and reviews to 1 row per order_id
    item_agg = items.groupby("order_id", as_index=False).agg(
        item_count=("order_item_id", "count"),
        total_item_price=("price", "sum"),
        total_freight_value=("freight_value", "sum"),
    )

    pay_sorted = payments.sort_values(["order_id", "payment_value"], ascending=[True, False])
    pay_agg = pay_sorted.groupby("order_id", as_index=False).agg(
        total_payment_value=("payment_value", "sum"),
        payment_installments_max=("payment_installments", "max"),
        primary_payment_type=("payment_type", "first"),
    )

    reviews["review_creation_date"] = pd.to_datetime(reviews["review_creation_date"], errors="coerce")
    rev_agg = (
        reviews.sort_values("review_creation_date")
        .groupby("order_id", as_index=False)
        .agg(review_score=("review_score", "last"))
    )

    fact_orders = (
        orders.merge(item_agg, on="order_id", how="left")
        .merge(pay_agg, on="order_id", how="left")
        .merge(rev_agg, on="order_id", how="left")
    )

    fact_orders["purchase_date_key"] = fact_orders["order_purchase_timestamp"].dt.strftime("%Y%m%d").astype(int)
    fact_orders["purchase_hour"] = fact_orders["order_purchase_timestamp"].dt.hour
    fact_orders["item_count"] = fact_orders["item_count"].fillna(0).astype(int)
    for col in ["total_item_price", "total_freight_value", "total_payment_value"]:
        fact_orders[col] = fact_orders[col].fillna(0.0).round(2)
    fact_orders["payment_installments_max"] = fact_orders["payment_installments_max"].fillna(1).astype(int)

    # Lifecycle stage durations (clipped at 0 for clock skew anomalies)
    fact_orders["approval_hrs"] = (
        (fact_orders["order_approved_at"] - fact_orders["order_purchase_timestamp"]).dt.total_seconds() / 3600.0
    ).clip(lower=0).round(2)

    fact_orders["seller_handling_hrs"] = (
        (fact_orders["order_delivered_carrier_date"] - fact_orders["order_approved_at"]).dt.total_seconds() / 3600.0
    ).clip(lower=0).round(2)

    fact_orders["carrier_transit_hrs"] = (
        (fact_orders["order_delivered_customer_date"] - fact_orders["order_delivered_carrier_date"]).dt.total_seconds() / 3600.0
    ).clip(lower=0).round(2)

    fact_orders["total_delivery_days"] = (
        (fact_orders["order_delivered_customer_date"] - fact_orders["order_purchase_timestamp"]).dt.total_seconds() / 86400.0
    ).clip(lower=0).round(2)

    fact_orders["estimated_delivery_days"] = (
        (fact_orders["order_estimated_delivery_date"] - fact_orders["order_purchase_timestamp"]).dt.total_seconds() / 86400.0
    ).clip(lower=0).round(2)

    # Compare delivered date vs estimated delivery date (end of estimated day)
    est_end_of_day = fact_orders["order_estimated_delivery_date"].dt.normalize() + pd.Timedelta(hours=23, minutes=59, seconds=59)
    fact_orders["days_vs_estimate"] = (
        (fact_orders["order_delivered_customer_date"] - est_end_of_day).dt.total_seconds() / 86400.0
    ).round(2)

    valid_deliv = (fact_orders["order_status"] == "delivered") & (fact_orders["order_delivered_customer_date"].notna())
    fact_orders["is_delivered_valid"] = valid_deliv.astype(int)
    fact_orders["is_on_time"] = np.where(
        valid_deliv,
        (fact_orders["order_delivered_customer_date"] <= est_end_of_day).astype(int),
        np.nan,
    )

    def classify_delay(row):
        if row["is_delivered_valid"] == 0 or pd.isna(row["days_vs_estimate"]):
            return "Not Delivered"
        d = row["days_vs_estimate"]
        if d <= -2.0:
            return "Early (>2d)"
        elif d <= 0.0:
            return "On-Time (0-2d)"
        elif d <= 3.0:
            return "Late (1-3d)"
        elif d <= 7.0:
            return "Late (4-7d)"
        else:
            return "Severely Late (7+d)"

    fact_orders["delay_bucket"] = fact_orders.apply(classify_delay, axis=1)

    fact_orders_cols = [
        "order_id", "customer_id", "purchase_date_key", "order_status",
        "order_purchase_timestamp", "order_approved_at", "order_delivered_carrier_date",
        "order_delivered_customer_date", "order_estimated_delivery_date", "purchase_hour",
        "item_count", "total_item_price", "total_freight_value", "total_payment_value",
        "payment_installments_max", "primary_payment_type", "review_score",
        "approval_hrs", "seller_handling_hrs", "carrier_transit_hrs",
        "total_delivery_days", "estimated_delivery_days", "days_vs_estimate",
        "is_delivered_valid", "is_on_time", "delay_bucket"
    ]
    fact_orders = fact_orders[fact_orders_cols]

    # --- 6. FACT_ORDERITEMS ---
    print("6. Engineering Fact_OrderItems...")
    items["shipping_limit_date"] = pd.to_datetime(items["shipping_limit_date"], errors="coerce")
    order_bridge = fact_orders[["order_id", "customer_id", "purchase_date_key", "order_delivered_carrier_date"]]
    cust_geo = dim_customer[["customer_id", "customer_state", "customer_lat", "customer_lng"]]
    sell_geo = dim_seller[["seller_id", "seller_state", "seller_lat", "seller_lng"]]

    fact_items = (
        items.merge(order_bridge, on="order_id", how="inner")
        .merge(cust_geo, on="customer_id", how="left")
        .merge(sell_geo, on="seller_id", how="left")
    )

    fact_items["freight_to_price_pct"] = np.where(
        fact_items["price"] > 0,
        (fact_items["freight_value"] / fact_items["price"]).round(4),
        np.nan,
    )
    fact_items["shipping_distance_km"] = haversine_km(
        fact_items["seller_lat"], fact_items["seller_lng"],
        fact_items["customer_lat"], fact_items["customer_lng"],
    ).round(2)
    fact_items["is_cross_state"] = (fact_items["seller_state"] != fact_items["customer_state"]).astype(int)
    fact_items["seller_missed_cutoff"] = np.where(
        fact_items["order_delivered_carrier_date"].notna(),
        (fact_items["order_delivered_carrier_date"] > fact_items["shipping_limit_date"]).astype(int),
        np.nan,
    )

    fact_items_cols = [
        "order_id", "order_item_id", "product_id", "seller_id", "customer_id",
        "purchase_date_key", "shipping_limit_date", "price", "freight_value",
        "freight_to_price_pct", "shipping_distance_km", "is_cross_state", "seller_missed_cutoff"
    ]
    fact_items = fact_items[fact_items_cols]

    # --- 7. LOAD INTO MYSQL ---
    print("7. Bulk-loading Star Schema into MySQL...")
    engine = create_engine(CONN_STR)
    with engine.begin() as conn:
        conn.execute(text("SET FOREIGN_KEY_CHECKS = 0;"))
        for tbl in ["Fact_OrderItems", "Fact_Orders", "Dim_Date", "Dim_Product", "Dim_Seller", "Dim_Customer"]:
            conn.execute(text(f"TRUNCATE TABLE {tbl};"))
        conn.execute(text("SET FOREIGN_KEY_CHECKS = 1;"))

    loads = [
        ("Dim_Customer", dim_customer),
        ("Dim_Seller", dim_seller),
        ("Dim_Product", dim_product),
        ("Dim_Date", dim_date),
        ("Fact_Orders", fact_orders),
        ("Fact_OrderItems", fact_items),
    ]
    for tbl, df in loads:
        df.to_sql(tbl, con=engine, if_exists="append", index=False, chunksize=5000, method="multi")
        print(f"   Loaded {tbl}: {len(df):,} rows")

    print("\nETL Complete! Star Schema ready in `olist_supply_chain_dw`.")


if __name__ == "__main__":
    main()