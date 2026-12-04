WITH date_spine AS (
    SELECT DATEADD('day', SEQ4(), '2016-09-01'::DATE) AS full_date
    FROM TABLE(GENERATOR(ROWCOUNT => 852))
)
SELECT
    TO_NUMBER(TO_CHAR(full_date, 'YYYYMMDD')) AS date_key,
    full_date,
    YEAR(full_date) AS year,
    QUARTER(full_date) AS quarter,
    YEAR(full_date) || '-Q' || QUARTER(full_date) AS year_quarter,
    MONTH(full_date) AS month_num,
    TO_CHAR(full_date, 'MMMM') AS month_name,
    TO_CHAR(full_date, 'YYYY-MM') AS year_month,
    DAYOFWEEKISO(full_date) AS day_of_week,
    DECODE(DAYOFWEEKISO(full_date),
        1, 'Monday', 2, 'Tuesday', 3, 'Wednesday',
        4, 'Thursday', 5, 'Friday', 6, 'Saturday', 7, 'Sunday'
    ) AS day_name,
    IFF(DAYOFWEEKISO(full_date) >= 5, 1, 0) AS is_weekend
FROM date_spine