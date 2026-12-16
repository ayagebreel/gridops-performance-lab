-- =========================================
-- 1. Components
-- =========================================

CREATE TABLE components (
    component_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    component_code VARCHAR(30) NOT NULL UNIQUE,
    component_name VARCHAR(100) NOT NULL,
    unit VARCHAR(20) NOT NULL,
    created_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);


-- =========================================
-- 2. Work Orders
-- =========================================

CREATE TABLE work_orders (
    work_order_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    region VARCHAR(50) NOT NULL,
    feeder VARCHAR(20) NOT NULL,
    status VARCHAR(20) NOT NULL,
    opened_at TIMESTAMPTZ NOT NULL,
    closed_at TIMESTAMPTZ,

    CONSTRAINT chk_work_order_status
        CHECK (status IN ('open', 'in_progress', 'closed')),

    CONSTRAINT chk_work_order_dates
        CHECK (closed_at IS NULL OR closed_at >= opened_at),

    CONSTRAINT chk_work_order_closed
        CHECK (
            (status = 'closed' AND closed_at IS NOT NULL)
            OR
            (status <> 'closed' AND closed_at IS NULL)
        )
);


-- =========================================
-- 3. Stock Movements
-- =========================================

CREATE TABLE stock_movements (
    movement_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    component_id BIGINT NOT NULL,

    quantity INTEGER NOT NULL,

    moved_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),

    CONSTRAINT fk_movement_component
        FOREIGN KEY (component_id)
        REFERENCES components(component_id),

    CONSTRAINT chk_movement_quantity
        CHECK (quantity <> 0)
);


-- =========================================
-- 4. Faults
-- =========================================

CREATE TABLE faults (
    fault_id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,

    region VARCHAR(50) NOT NULL,

    feeder VARCHAR(20) NOT NULL,

    description TEXT,

    severity VARCHAR(20),

    reported_at TIMESTAMPTZ NOT NULL,

    CONSTRAINT chk_fault_severity
        CHECK (
            severity IS NULL
            OR severity IN ('low', 'medium', 'high', 'critical')
        )
);