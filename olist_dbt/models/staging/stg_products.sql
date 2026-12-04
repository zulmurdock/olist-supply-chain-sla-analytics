WITH medians AS (
    SELECT
        MEDIAN(product_weight_g)  AS med_weight,
        MEDIAN(product_length_cm) AS med_length,
        MEDIAN(product_height_cm) AS med_height,
        MEDIAN(product_width_cm)  AS med_width
    FROM {{ source('olist_raw', 'raw_products') }}
)
SELECT
    p.product_id,
    COALESCE(p.product_category_name, 'uncategorized') AS category_name_pt,
    INITCAP(REPLACE(
        CASE
            WHEN p.product_category_name = 'pc_gamer' THEN 'pc_gamer'
            WHEN p.product_category_name = 'portateis_cozinha_e_preparadores_de_alimentos' THEN 'portable_kitchen_appliances'
            ELSE COALESCE(t.C2, 'uncategorized')
        END, '_', ' '
    )) AS category_name_en,
    COALESCE(p.product_weight_g, m.med_weight)   AS product_weight_g,
    COALESCE(p.product_length_cm, m.med_length)  AS product_length_cm,
    COALESCE(p.product_height_cm, m.med_height)  AS product_height_cm,
    COALESCE(p.product_width_cm, m.med_width)    AS product_width_cm
FROM {{ source('olist_raw', 'raw_products') }} p
CROSS JOIN medians m
LEFT JOIN {{ source('olist_raw', 'raw_category_translation') }} t
    ON p.product_category_name = t.C1