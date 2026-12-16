-- =====================================================
-- GridOps Performance Lab
-- Performance Testing Queries
-- =====================================================


-- =====================================================
-- Q1: Find the latest 50 open work orders in one region
-- =====================================================

SELECT
    work_order_id,
    region,
    feeder,
    opened_at
FROM work_orders
WHERE status = 'open'
  AND region = 'Aswan'
ORDER BY opened_at DESC
LIMIT 50;


-- =====================================================
-- Q2: Calculate current stock for one component
-- =====================================================

SELECT
    SUM(quantity) AS current_stock
FROM stock_movements
WHERE component_id = 500;


-- =====================================================
-- Q3: Count faults per feeder during the last 90 days
-- =====================================================

SELECT
    feeder,
    COUNT(*) AS faults_count
FROM faults
WHERE reported_at >= NOW() - INTERVAL '90 days'
GROUP BY feeder
ORDER BY faults_count DESC;