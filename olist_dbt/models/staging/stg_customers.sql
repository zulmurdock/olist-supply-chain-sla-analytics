SELECT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix,
    INITCAP(customer_city) AS customer_city,
    customer_state,
    CASE
        WHEN customer_state IN ('SP','RJ','MG','ES') THEN 'Southeast'
        WHEN customer_state IN ('PR','SC','RS') THEN 'South'
        WHEN customer_state IN ('BA','PE','CE','MA','PB','RN','AL','SE','PI') THEN 'Northeast'
        WHEN customer_state IN ('DF','GO','MT','MS') THEN 'Center-West'
        WHEN customer_state IN ('AM','PA','RO','TO','AC','AP','RR') THEN 'North'
        ELSE 'Other'
    END AS customer_region
FROM {{ source('olist_raw', 'raw_customers') }}