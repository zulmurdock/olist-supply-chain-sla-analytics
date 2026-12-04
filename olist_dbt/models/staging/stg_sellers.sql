SELECT
    seller_id,
    seller_zip_code_prefix,
    INITCAP(seller_city) AS seller_city,
    seller_state,
    CASE
        WHEN seller_state IN ('SP','RJ','MG','ES') THEN 'Southeast'
        WHEN seller_state IN ('PR','SC','RS') THEN 'South'
        WHEN seller_state IN ('BA','PE','CE','MA','PB','RN','AL','SE','PI') THEN 'Northeast'
        WHEN seller_state IN ('DF','GO','MT','MS') THEN 'Center-West'
        WHEN seller_state IN ('AM','PA','RO','TO','AC','AP','RR') THEN 'North'
        ELSE 'Other'
    END AS seller_region
FROM {{ source('olist_raw', 'raw_sellers') }}