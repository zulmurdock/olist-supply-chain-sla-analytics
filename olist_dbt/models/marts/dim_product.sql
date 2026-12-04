SELECT
    product_id,
    category_name_pt,
    category_name_en,
    product_weight_g,
    product_length_cm,
    product_height_cm,
    product_width_cm,
    (product_length_cm * product_height_cm * product_width_cm) AS product_volume_cm3,
    CASE
        WHEN product_weight_g <= 500   THEN 'Light (<500g)'
        WHEN product_weight_g <= 2000  THEN 'Medium (500g-2kg)'
        WHEN product_weight_g <= 10000 THEN 'Heavy (2-10kg)'
        ELSE 'Bulky (>10kg)'
    END AS weight_tier
FROM {{ ref('stg_products') }}