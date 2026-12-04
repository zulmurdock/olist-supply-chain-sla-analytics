{{ config(cluster_by=["DATE_TRUNC('MONTH', shipping_limit_date)"]) }}

SELECT
    oi.order_id,
    oi.order_item_id,
    oi.product_id,
    oi.seller_id,
    o.customer_id,
    o.purchase_date_key,
    oi.shipping_limit_date,
    oi.price,
    oi.freight_value,
    IFF(oi.price > 0, ROUND(oi.freight_value / oi.price, 4), NULL) AS freight_to_price_pct,
    ROUND(HAVERSINE(s.seller_lat, s.seller_lng, c.customer_lat, c.customer_lng), 2) AS shipping_distance_km,
    IFF(s.seller_state != c.customer_state, 1, 0) AS is_cross_state,
    IFF(o.order_delivered_carrier_date IS NOT NULL,
        IFF(o.order_delivered_carrier_date > oi.shipping_limit_date, 1, 0), NULL) AS seller_missed_cutoff
FROM {{ ref('stg_order_items') }} oi
INNER JOIN {{ ref('fact_orders') }} o ON oi.order_id = o.order_id
LEFT JOIN {{ ref('dim_customer') }} c ON o.customer_id = c.customer_id
LEFT JOIN {{ ref('dim_seller') }} s   ON oi.seller_id = s.seller_id