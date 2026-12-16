-- =====================================================
-- GridOps Performance Lab
-- Database Indexes
-- =====================================================


-- =====================================================
-- Index 1: Optimize Q1
-- Find open work orders by region, newest first
-- =====================================================

CREATE INDEX idx_wo_open_region
ON work_orders (region, opened_at DESC)
WHERE status = 'open';


-- =====================================================
-- Index 2: Optimize Q2
-- Calculate current stock for one component
-- =====================================================

CREATE INDEX idx_moves_component
ON stock_movements (component_id)
INCLUDE (quantity);

-- =====================================================
-- Index 3: Optimize Q3
-- Find faults reported during the last 90 days
-- =====================================================

CREATE INDEX idx_faults_reported_at
ON faults (reported_at)
INCLUDE (feeder);