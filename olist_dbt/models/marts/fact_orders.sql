{{ config(cluster_by=["DATE_TRUNC('MONTH', order_purchase_timestamp)"]) }}

WITH item_agg AS (
    SELECT
        order_id,
        COUNT(order_item_id) AS item_count,
        ROUND(SUM(price), 2) AS total_item_price,
        ROUND(SUM(freight_value), 2) AS total_freight_value
    FROM {{ ref('stg_order_items') }}
    GROUP BY 1
),
base_orders AS (
    SELECT
        o.order_id,
        o.customer_id,
        o.purchase_date_key,
        o.order_status,
        o.order_purchase_timestamp,
        o.order_approved_at,
        o.order_delivered_carrier_date,
        o.order_delivered_customer_date,
        o.order_estimated_delivery_date,
        o.purchase_hour,
        COALESCE(i.item_count, 0) AS item_count,
        COALESCE(i.total_item_price, 0.0) AS total_item_price,
        COALESCE(i.total_freight_value, 0.0) AS total_freight_value,
        COALESCE(p.total_payment_value, 0.0) AS total_payment_value,
        COALESCE(p.payment_installments_max, 1) AS payment_installments_max,
        p.primary_payment_type,
        r.review_score,
        DATEADD('second', 86399, DATE_TRUNC('day', o.order_estimated_delivery_date)) AS est_end_of_day,
        IFF(o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL, 1, 0) AS is_delivered_valid
    FROM {{ ref('stg_orders') }} o
    LEFT JOIN item_agg i ON o.order_id = i.order_id
    LEFT JOIN {{ ref('stg_order_payments') }} p ON o.order_id = p.order_id
    LEFT JOIN {{ ref('stg_order_reviews') }} r ON o.order_id = r.order_id
),
calc_orders AS (
    SELECT
        *,
        ROUND(GREATEST(0, DATEDIFF('second', order_purchase_timestamp, order_approved_at) / 3600.0), 2) AS approval_hrs,
        ROUND(GREATEST(0, DATEDIFF('second', order_approved_at, order_delivered_carrier_date) / 3600.0), 2) AS seller_handling_hrs,
        ROUND(GREATEST(0, DATEDIFF('second', order_delivered_carrier_date, order_delivered_customer_date) / 3600.0), 2) AS carrier_transit_hrs,
        ROUND(GREATEST(0, DATEDIFF('second', order_purchase_timestamp, order_delivered_customer_date) / 86400.0), 2) AS total_delivery_days,
        ROUND(GREATEST(0, DATEDIFF('second', order_purchase_timestamp, order_estimated_delivery_date) / 86400.0), 2) AS estimated_delivery_days,
        ROUND(DATEDIFF('second', est_end_of_day, order_delivered_customer_date) / 86400.0, 2) AS days_vs_estimate,
        IFF(is_delivered_valid = 1, IFF(order_delivered_customer_date <= est_end_of_day, 1, 0), NULL) AS is_on_time
    FROM base_orders
)
SELECT
    order_id, customer_id, purchase_date_key, order_status,
    order_purchase_timestamp, order_approved_at, order_delivered_carrier_date,
    order_delivered_customer_date, order_estimated_delivery_date, purchase_hour,
    item_count, total_item_price, total_freight_value, total_payment_value,
    payment_installments_max, primary_payment_type, review_score,
    approval_hrs, seller_handling_hrs, carrier_transit_hrs,
    total_delivery_days, estimated_delivery_days, days_vs_estimate,
    is_delivered_valid, is_on_time,
    CASE
        WHEN is_delivered_valid = 0 OR days_vs_estimate IS NULL THEN 'Not Delivered'
        WHEN days_vs_estimate <= -2.0 THEN 'Early (>2d)'
        WHEN days_vs_estimate <= 0.0  THEN 'On-Time (0-2d)'
        WHEN days_vs_estimate <= 3.0  THEN 'Late (1-3d)'
        WHEN days_vs_estimate <= 7.0  THEN 'Late (4-7d)'
        ELSE 'Severely Late (7+d)'
    END AS delay_bucket
FROM calc_orders