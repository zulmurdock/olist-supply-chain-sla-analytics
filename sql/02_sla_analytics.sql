USE olist_supply_chain_dw;

-- =========================================================================
-- Q1: Executive Fulfillment & SLA Summary (Overall KPI Baseline)
-- =========================================================================
SELECT
    COUNT(*) AS total_orders,
    SUM(is_delivered_valid) AS delivered_orders,
    SUM(CASE WHEN is_on_time = 1 THEN 1 ELSE 0 END) AS on_time_orders,
    SUM(CASE WHEN is_on_time = 0 THEN 1 ELSE 0 END) AS late_orders,
    ROUND(AVG(CASE WHEN is_delivered_valid = 1 THEN is_on_time END) * 100, 2) AS on_time_delivery_pct,
    ROUND(AVG(CASE WHEN is_delivered_valid = 1 THEN approval_hrs END), 2) AS avg_approval_hrs,
    ROUND(AVG(CASE WHEN is_delivered_valid = 1 THEN seller_handling_hrs END), 2) AS avg_seller_handling_hrs,
    ROUND(AVG(CASE WHEN is_delivered_valid = 1 THEN carrier_transit_hrs END), 2) AS avg_carrier_transit_hrs,
    ROUND(AVG(CASE WHEN is_delivered_valid = 1 THEN total_delivery_days END), 2) AS avg_total_delivery_days,
    ROUND(AVG(CASE WHEN is_delivered_valid = 1 THEN review_score END), 2) AS avg_review_score
FROM Fact_Orders;

-- =========================================================================
-- Q2: Monthly Order Volume, GMV & On-Time Delivery Trend (with MoM Delta)
-- =========================================================================
WITH monthly_metrics AS (
    SELECT
        d.`year_month`,
        COUNT(o.order_id) AS total_orders,
        SUM(o.is_delivered_valid) AS delivered_orders,
        ROUND(SUM(o.total_payment_value), 2) AS total_gmv,
        ROUND(AVG(CASE WHEN o.is_delivered_valid = 1 THEN o.is_on_time END) * 100, 2) AS otif_pct,
        ROUND(AVG(CASE WHEN o.is_delivered_valid = 1 THEN o.total_delivery_days END), 2) AS avg_lead_days
    FROM Fact_Orders o
    JOIN Dim_Date d ON o.purchase_date_key = d.date_key
    GROUP BY d.`year_month`
)
SELECT
    `year_month`,
    total_orders,
    delivered_orders,
    total_gmv,
    otif_pct,
    ROUND(otif_pct - LAG(otif_pct) OVER (ORDER BY `year_month`), 2) AS mom_otif_diff_pp,
    avg_lead_days
FROM monthly_metrics
ORDER BY `year_month`;

-- =========================================================================
-- Q3: Customer Satisfaction (CSAT) & 1-Star Rate by Delivery Delay Bucket
-- =========================================================================
SELECT
    delay_bucket,
    COUNT(*) AS order_count,
    ROUND(COUNT(*) * 100.0 / SUM(COUNT(*)) OVER (), 2) AS share_pct,
    ROUND(AVG(review_score), 2) AS avg_review_score,
    ROUND(AVG(CASE WHEN review_score = 1 THEN 1.0 ELSE 0.0 END) * 100, 2) AS one_star_rate_pct,
    ROUND(AVG(CASE WHEN review_score = 5 THEN 1.0 ELSE 0.0 END) * 100, 2) AS five_star_rate_pct
FROM Fact_Orders
WHERE is_delivered_valid = 1
GROUP BY delay_bucket
ORDER BY FIELD(delay_bucket, 'Early (>2d)', 'On-Time (0-2d)', 'Late (1-3d)', 'Late (4-7d)', 'Severely Late (7+d)');

-- =========================================================================
-- Q4: Top 15 State-to-State Shipping Corridors (Volume, Distance & Late Rate)
-- =========================================================================
SELECT
    s.seller_state,
    c.customer_state,
    CONCAT(s.seller_state, ' -> ', c.customer_state) AS shipping_lane,
    COUNT(DISTINCT i.order_id) AS delivered_orders,
    ROUND(AVG(i.shipping_distance_km), 1) AS avg_distance_km,
    ROUND(AVG(o.total_delivery_days), 2) AS avg_delivery_days,
    ROUND(AVG(CASE WHEN o.is_on_time = 0 THEN 1.0 ELSE 0.0 END) * 100, 2) AS late_delivery_pct,
    ROUND(AVG(o.review_score), 2) AS avg_review_score
FROM Fact_OrderItems i
JOIN Fact_Orders o ON i.order_id = o.order_id
JOIN Dim_Seller s ON i.seller_id = s.seller_id
JOIN Dim_Customer c ON i.customer_id = c.customer_id
WHERE o.is_delivered_valid = 1
GROUP BY s.seller_state, c.customer_state
HAVING COUNT(DISTINCT i.order_id) >= 300
ORDER BY late_delivery_pct DESC
LIMIT 15;

-- =========================================================================
-- Q5: Customer State SLA & Transit Breakdown (Regional Bottleneck Audit)
-- =========================================================================
SELECT
    c.customer_state,
    c.customer_region,
    COUNT(o.order_id) AS delivered_orders,
    ROUND(AVG(o.seller_handling_hrs) / 24.0, 2) AS avg_seller_days,
    ROUND(AVG(o.carrier_transit_hrs) / 24.0, 2) AS avg_carrier_days,
    ROUND(AVG(o.total_delivery_days), 2) AS avg_total_days,
    ROUND(AVG(o.is_on_time) * 100, 2) AS otif_pct,
    ROUND(AVG(o.review_score), 2) AS avg_review_score
FROM Fact_Orders o
JOIN Dim_Customer c ON o.customer_id = c.customer_id
WHERE o.is_delivered_valid = 1
GROUP BY c.customer_state, c.customer_region
ORDER BY otif_pct ASC;

-- =========================================================================
-- Q6: Freight Economics & Transit Delay by Product Weight Tier
-- =========================================================================
SELECT
    p.weight_tier,
    COUNT(*) AS line_items,
    ROUND(AVG(p.product_weight_g) / 1000.0, 2) AS avg_weight_kg,
    ROUND(AVG(i.price), 2) AS avg_item_price,
    ROUND(AVG(i.freight_value), 2) AS avg_freight_cost,
    ROUND(SUM(i.freight_value) * 100.0 / NULLIF(SUM(i.price), 0), 2) AS freight_to_gmv_pct,
    ROUND(AVG(o.carrier_transit_hrs) / 24.0, 2) AS avg_carrier_days,
    ROUND(AVG(CASE WHEN o.is_on_time = 0 THEN 1.0 ELSE 0.0 END) * 100, 2) AS late_rate_pct
FROM Fact_OrderItems i
JOIN Dim_Product p ON i.product_id = p.product_id
JOIN Fact_Orders o ON i.order_id = o.order_id
WHERE o.is_delivered_valid = 1
GROUP BY p.weight_tier
ORDER BY avg_weight_kg ASC;

-- =========================================================================
-- Q7: Seller Cutoff Compliance Impact (Did Missing Dispatch Cutoff Cause Late Delivery?)
-- =========================================================================
SELECT
    CASE WHEN i.seller_missed_cutoff = 1 THEN 'Missed Seller Dispatch Cutoff' ELSE 'Dispatched Within Cutoff' END AS dispatch_status,
    COUNT(DISTINCT i.order_id) AS orders,
    ROUND(AVG(o.seller_handling_hrs), 2) AS avg_handling_hrs,
    ROUND(AVG(o.is_on_time) * 100, 2) AS otif_pct,
    ROUND(AVG(o.review_score), 2) AS avg_review_score
FROM Fact_OrderItems i
JOIN Fact_Orders o ON i.order_id = o.order_id
WHERE o.is_delivered_valid = 1 AND i.seller_missed_cutoff IS NOT NULL
GROUP BY dispatch_status;

-- =========================================================================
-- Q8: What-If Simulation Baseline — Recoverable Late Orders via Faster Dispatch
-- =========================================================================
SELECT
    COUNT(*) AS total_delivered,
    SUM(CASE WHEN is_on_time = 1 THEN 1 ELSE 0 END) AS current_on_time,
    SUM(CASE WHEN is_on_time = 0 THEN 1 ELSE 0 END) AS current_late,
    SUM(CASE WHEN is_on_time = 0 AND days_vs_estimate <= 2.0 THEN 1 ELSE 0 END) AS late_by_1_to_2_days,
    ROUND((SUM(CASE WHEN is_on_time = 1 THEN 1 ELSE 0 END) + SUM(CASE WHEN is_on_time = 0 AND days_vs_estimate <= 2.0 THEN 1 ELSE 0 END)) * 100.0 / COUNT(*), 2) AS projected_otif_2day_speedup_pct
FROM Fact_Orders
WHERE is_delivered_valid = 1;