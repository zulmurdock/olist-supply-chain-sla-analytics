SELECT
    geolocation_zip_code_prefix,
    AVG(geolocation_lat) AS lat,
    AVG(geolocation_lng) AS lng
FROM {{ source('olist_raw', 'raw_geolocation') }}
GROUP BY 1