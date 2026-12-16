-- =========================================
-- Seed Components
-- =========================================

/*INSERT INTO components (
    component_code,
    component_name,
    unit
)
SELECT
    'COMP-' || LPAD(n::TEXT, 5, '0'),
    'Component ' || n,
    CASE
        WHEN n % 3 = 0 THEN 'Piece'
        WHEN n % 3 = 1 THEN 'Meter'
        ELSE 'Box'
    END
FROM generate_series(1, 1000) AS n;  */

-- =========================================
-- Seed Work Orders (300,000 rows)
-- =========================================

/* WITH generated AS MATERIALIZED (
    SELECT
        n,

        RANDOM() AS r_status,

        RANDOM() AS r_region,

        RANDOM() AS r_feeder,

        RANDOM() AS r_opened,

        RANDOM() AS r_closed

    FROM generate_series(1, 300000) AS n
),

work_order_data AS (
    SELECT
        CASE
            WHEN r_status < 0.60 THEN 'closed'
            WHEN r_status < 0.80 THEN 'in_progress'
            ELSE 'open'
        END AS status,

        CASE
            WHEN r_region < 0.20 THEN 'Aswan'
            WHEN r_region < 0.40 THEN 'Cairo'
            WHEN r_region < 0.60 THEN 'Giza'
            WHEN r_region < 0.80 THEN 'Luxor'
            ELSE 'Alexandria'
        END AS region,

        'F' || (101 + FLOOR(r_feeder * 20)::INT)::TEXT AS feeder,

        NOW() - r_opened * INTERVAL '2 years' AS opened_at,

        r_closed

    FROM generated
)

INSERT INTO work_orders (
    region,
    feeder,
    status,
    opened_at,
    closed_at
)
SELECT
    region,
    feeder,
    status,
    opened_at,

    CASE
        WHEN status = 'closed'
        THEN opened_at + r_closed * INTERVAL '10 days'
        ELSE NULL
    END AS closed_at

FROM work_order_data;  */

-- =========================================
-- Seed Stock Movements (1,000,000 rows)
-- =========================================

/* INSERT INTO stock_movements (
    component_id,
    quantity,
    moved_at
)
SELECT
    FLOOR(RANDOM() * 1000 + 1)::BIGINT AS component_id,

    CASE
        WHEN RANDOM() < 0.5
        THEN FLOOR(RANDOM() * 20 + 1)::INTEGER

        ELSE -FLOOR(RANDOM() * 20 + 1)::INTEGER
    END AS quantity,

    NOW() - RANDOM() * INTERVAL '2 years' AS moved_at

FROM generate_series(1, 1000000); */

-- =========================================
-- Seed Faults
-- =========================================

INSERT INTO faults (
    region,
    feeder,
    description,
    severity,
    reported_at
)
SELECT
    CASE
        WHEN r_region < 0.20 THEN 'Aswan'
        WHEN r_region < 0.40 THEN 'Cairo'
        WHEN r_region < 0.60 THEN 'Giza'
        WHEN r_region < 0.80 THEN 'Luxor'
        ELSE 'Alexandria'
    END AS region,

    'F' || (101 + FLOOR(r_feeder * 20)::INT)::TEXT AS feeder,

    'Generated fault #' || n::TEXT AS description,

    CASE
        WHEN r_severity < 0.25 THEN 'low'
        WHEN r_severity < 0.50 THEN 'medium'
        WHEN r_severity < 0.75 THEN 'high'
        ELSE 'critical'
    END AS severity,

    NOW() - r_date * INTERVAL '1 year' AS reported_at

FROM (
    SELECT
        n,
        RANDOM() AS r_region,
        RANDOM() AS r_feeder,
        RANDOM() AS r_severity,
        RANDOM() AS r_date
    FROM generate_series(1, 100000) AS n
) AS generated;