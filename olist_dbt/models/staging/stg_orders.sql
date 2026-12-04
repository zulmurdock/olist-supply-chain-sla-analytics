SELECT
    order_id,
    customer_id,
    TO_NUMBER(TO_CHAR(order_purchase_timestamp, 'YYYYMMDD')) AS purchase_date_key,
    order_status,
    order_purchase_timestamp,
    IFF(order_status = 'delivered' AND order_approved_at IS NULL,
        order_purchase_timestamp, order_approved_at) AS order_approved_at,
    order_delivered_carrier_date,
    order_delivered_customer_date,
    order_estimated_delivery_date,
    HOUR(order_purchase_timestamp) AS purchase_hour
FROM {{ source('olist_raw', 'raw_orders') }}