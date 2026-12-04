SELECT
    order_id,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    MAX(payment_installments) AS payment_installments_max,
    MAX_BY(payment_type, payment_value) AS primary_payment_type
FROM {{ source('olist_raw', 'raw_order_payments') }}
GROUP BY 1