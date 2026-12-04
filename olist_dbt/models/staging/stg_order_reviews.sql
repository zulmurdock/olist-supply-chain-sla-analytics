SELECT
    order_id,
    review_score
FROM {{ source('olist_raw', 'raw_order_reviews') }}
QUALIFY ROW_NUMBER() OVER (PARTITION BY order_id ORDER BY review_creation_date DESC) = 1