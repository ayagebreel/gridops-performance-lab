# GridOps Performance Lab

A hands-on PostgreSQL performance engineering project focused on understanding query execution plans, identifying performance bottlenecks, and optimizing database queries using appropriate indexing strategies.

The project simulates a utility operations system with a large generated dataset and evaluates query performance before and after indexing.

## Project Goals

The main objectives are:

- Build a PostgreSQL database using Docker.
- Generate realistic large-scale test data.
- Analyze query execution plans using `EXPLAIN (ANALYZE, BUFFERS)`.
- Measure query execution time before and after indexing.
- Understand Sequential Scans, Index Scans, Index Only Scans, and aggregation operations.
- Compare different indexing strategies.
- Understand how PostgreSQL determines whether an index is useful.
- Document database design decisions based on performance considerations.

## Tech Stack

- PostgreSQL 16
- Docker
- Docker Compose
- SQL
- Git

## Project Structure

```text
gridops-performance-lab/
│
├── compose.yaml
├── .env.example
├── .gitignore
├── README.md
│
├── sql/
│   ├── 01_schema.sql
│   ├── 02_seed.sql
│   ├── 03_queries.sql
│   └── 04_indexes.sql
│
├── plans/
│   ├── benchmark_summary.md
│   ├── q1_before.txt
│   ├── q1_after.txt
│   ├── q2_before.txt
│   ├── q2_after.txt
│   ├── q3_before.txt
│   └── q3_after.txt
│
└── docs/
    └── decisions.md
```

## Database Design

The database contains four main tables:

| Table | Description |
|---|---|
| components | Stores inventory component information. |
| work_orders | Stores maintenance work orders. |
| stock_movements | Records inventory receipts and issues. |
| faults | Stores reported electrical faults. |

### Dataset Size

The database contains approximately 1.4 million generated records.

| Table | Records |
|---|---:|
| components | 1,000 |
| work_orders | 300,000 |
| stock_movements | 1,000,000 |
| faults | 100,000 |
| **Total** | **1,401,000** |

The data is generated using PostgreSQL's `generate_series()` and `RANDOM()` functions.

## Setup and Installation

### 1. Clone the repository

```bash
git clone https://github.com/ayagebreel/gridops-performance-lab.git

cd gridops-performance-lab
```

### 2. Configure environment variables

Create a local `.env` file using the example:

```bash
cp .env.example .env
```

Update the values if necessary.

The `.env` file contains local database credentials and should never be committed to Git.

### 3. Start PostgreSQL

```bash
docker compose up -d
```

Check the container:

```bash
docker compose ps
```

PostgreSQL is exposed on host port `5434`.

### 4. Create the database schema

```bash
docker compose exec -T db psql -U gridops_user -d gridops_performance < sql/01_schema.sql
```

### 5. Generate test data

```bash
docker compose exec -T db psql -U gridops_user -d gridops_performance < sql/02_seed.sql
```

### 6. Update database statistics

```bash
docker compose exec db psql -U gridops_user -d gridops_performance -c "ANALYZE;"
```

**Important:** Run the baseline performance queries before creating the indexes. Then execute `sql/04_indexes.sql` to apply the optimization indexes and measure the queries again.

## Performance Testing

Three representative queries were selected to simulate common operational database workloads.

Each query was measured three times before and after indexing.

Execution plans were inspected using:

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT ...;
```

### Query 1: Open Work Orders by Region

**Scenario:**

Retrieve the latest 50 open work orders in a specific region.

```sql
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
```

#### Before Indexing

Average Execution Time: **28.921 ms**

| Trial | Execution Time |
|---|---:|
| 1 | 28.126 ms |
| 2 | 29.337 ms |
| 3 | 29.300 ms |

Execution Plan:

- Parallel Seq Scan
- Sort (top-N heapsort)
- Gather Merge
- Limit

Buffers: 2,685 shared hits.

#### Index Created

```sql
CREATE INDEX idx_wo_open_region
ON work_orders (region, opened_at DESC)
WHERE status = 'open';
```

This is a partial index because it includes only rows where `status = 'open'`.

The index also stores rows in the required ordering, helping PostgreSQL avoid an additional sorting operation.

#### After Indexing

Average Execution Time: **0.160 ms**

| Trial | Execution Time |
|---|---:|
| 1 | 0.143 ms |
| 2 | 0.166 ms |
| 3 | 0.170 ms |

Execution Plan:

- Index Scan using `idx_wo_open_region`
- Limit

Buffers:

- Trial 1: 50 shared hits, 4 reads.
- Trial 2: 54 shared hits.
- Trial 3: 54 shared hits.

**Result:**

Approximately 181x faster, with a 99.45% reduction in execution time.

---

### Query 2: Current Stock for a Component

**Scenario:**

Calculate the current inventory balance of a specific component by summing all its stock movements.

Positive quantities represent receipts, while negative quantities represent issues.

```sql
SELECT
    SUM(quantity) AS current_stock
FROM stock_movements
WHERE component_id = 500;
```

#### Before Indexing

Average Execution Time: **33.036 ms**

| Trial | Execution Time |
|---|---:|
| 1 | ~32.602 ms |
| 2 | 34.056 ms |
| 3 | 32.449 ms |

Execution Plan:

- Parallel Seq Scan
- Partial Aggregate
- Gather
- Finalize Aggregate

Buffers: 7,353 shared hits.

#### Index Created

```sql
CREATE INDEX idx_moves_component
ON stock_movements (component_id)
INCLUDE (quantity);
```

The index uses `component_id` for filtering and includes `quantity` so PostgreSQL can retrieve the values needed for the aggregation directly from the index.

#### After Indexing

Average Execution Time: **0.407 ms**

| Trial | Execution Time |
|---|---:|
| 1 | 0.463 ms |
| 2 | 0.352 ms |
| 3 | 0.407 ms |

Execution Plan:

- Index Only Scan using `idx_moves_component`
- Aggregate

Important observations:

- Heap Fetches: 0
- Buffers: 8 shared hits in the last two trials.

**Result:**

Approximately 81x faster, with a 98.77% reduction in execution time.

The Index Only Scan allows PostgreSQL to calculate the sum without fetching the matching rows from the table itself.

---

### Query 3: Faults per Feeder in the Last 90 Days

**Scenario:**

Count reported faults for each feeder during the last 90 days and sort the results by the highest number of faults.

```sql
SELECT
    feeder,
    COUNT(*) AS faults_count
FROM faults
WHERE reported_at >= NOW() - INTERVAL '90 days'
GROUP BY feeder
ORDER BY faults_count DESC;
```

#### Before Indexing

Average Execution Time: **26.589 ms**

| Trial | Execution Time |
|---|---:|
| 1 | 29.110 ms |
| 2 | 23.010 ms |
| 3 | 27.648 ms |

Execution Plan:

- Seq Scan
- HashAggregate
- Sort

Buffers: 1,087 shared hits.

#### Index Created

```sql
CREATE INDEX idx_faults_reported_at
ON faults (reported_at)
INCLUDE (feeder);
```

The index uses `reported_at` to filter faults by date and includes `feeder` to support the grouping operation.

#### After Indexing

Average Execution Time: **9.927 ms**

| Trial | Execution Time |
|---|---:|
| 1 | 10.557 ms |
| 2 | 9.788 ms |
| 3 | 9.436 ms |

Execution Plan:

- Index Only Scan using `idx_faults_reported_at`
- HashAggregate
- Sort

Important observations:

- Heap Fetches: 0
- The index returned approximately 24,761 matching records.
- The aggregation and sorting operations were still required.

**Result:**

Approximately 2.68x faster, with a 62.66% reduction in execution time.

The index improved filtering performance, but PostgreSQL still needed to aggregate the matching faults by feeder and sort the final results.

---

## Performance Results Summary

| Query | Before | After | Speedup | Time Reduction |
|---|---:|---:|---:|---:|
| Q1 - Open Work Orders | 28.921 ms | 0.160 ms | ~181x | 99.45% |
| Q2 - Current Stock | 33.036 ms | 0.407 ms | ~81x | 98.77% |
| Q3 - Faults per Feeder | 26.589 ms | 9.927 ms | ~2.68x | 62.66% |

All benchmark measurements represent the average of three execution trials.

## Index Selectivity Experiment

To understand why PostgreSQL does not always use an index, an additional experiment was performed using the `status` column in the `work_orders` table.

### Experimental Index

```sql
CREATE INDEX idx_wo_status
ON work_orders (status);
```

The table contains approximately 300,000 work orders, with around 60% having a `closed` status.

### Experiment 1: SELECT *

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT *
FROM work_orders
WHERE status = 'closed';
```

**Execution Plan:** Sequential Scan

**Execution Time:** 31.138 ms

PostgreSQL ignored the index because the query needed all columns for approximately 180,000 matching rows. Fetching such a large number of rows through the index could be more expensive than scanning the table.

### Experiment 2: COUNT(*)

```sql
EXPLAIN (ANALYZE, BUFFERS)
SELECT COUNT(*)
FROM work_orders
WHERE status = 'closed';
```

**Execution Plan:** Index Only Scan

**Execution Time:** 22.784 ms

**Heap Fetches:** 0

Because the query only needed to count matching rows, PostgreSQL could retrieve the required information directly from the index without accessing the table heap.

The experimental index was dropped after the test.

### Key Takeaway

Index usage depends on query requirements, data distribution, selectivity, and estimated execution cost.

An index is not automatically beneficial for every query. PostgreSQL's query planner chooses the execution plan it estimates to be the most efficient.

## Stock Balance Design Decision

### Context

The `stock_movements` table stores the complete history of inventory transactions.

To calculate the current stock of a component, the database executes:

```sql
SELECT SUM(quantity)
FROM stock_movements
WHERE component_id = 500;
```

An index on `component_id` with `INCLUDE (quantity)` improved the average execution time to approximately 0.407 ms.

However, as the number of movements grows, repeatedly calculating the balance may become more expensive.

### Options Considered

#### Option 1: Stock on Read

Calculate the current balance directly from `stock_movements` whenever it is requested.

Advantages:

- Simple data model.
- Stock movements remain the single source of truth.
- No additional balance synchronization logic.

Disadvantages:

- Every balance request requires aggregation.
- Read cost increases as movement history grows.

#### Option 2: Stored Stock Balance

Maintain a separate `stock_balances` table containing the current balance for each component.

Advantages:

- Very fast balance reads.
- Avoids repeatedly aggregating movement history.
- Suitable for read-heavy inventory workloads.

Disadvantages:

- Additional write complexity.
- Movement insertion and balance updates must happen in the same database transaction.
- Requires reconciliation to detect inconsistencies.

### Decision

For a high-volume, read-heavy inventory system, a separate `stock_balances` table is the preferred approach.

The `stock_movements` table remains the historical source of truth, while `stock_balances` provides fast access to current inventory quantities.

Both movement insertion and balance updates must be performed atomically within one database transaction.

### Important Consideration

The current performance experiment achieved an average execution time of approximately 0.407 ms for the indexed stock aggregation query.

Therefore, implementing a separate balance table is not currently justified by the measured performance alone.

It is documented as a future architectural optimization when workload measurements demonstrate a need for faster and more frequent balance reads.

The detailed decision is documented in `docs/decisions.md`.

## Execution Plan Files

The `plans/` directory contains the benchmark summary and execution plan documentation for the three queries.

- `benchmark_summary.md`: Consolidated benchmark results and key observations.
- `q1_before.txt`, `q2_before.txt`, `q3_before.txt`: Execution plan summaries before indexing.
- `q1_after.txt`: A captured raw execution plan after indexing.
- `q2_after.txt`, `q3_after.txt`: Execution plan summaries after indexing.

**Note:** The plan summary files document the original benchmark observations. They are not complete raw `EXPLAIN (ANALYZE, BUFFERS)` outputs.

The captured Q1 after-index plan is a separate execution from the three benchmark trials. Its execution time should not be used to replace the reported three-trial average.

## Key Technical Learnings

Through this project, I explored and practiced:

- Reading PostgreSQL execution plans.
- Understanding Sequential Scans versus Index Scans.
- Using partial indexes for filtered workloads.
- Using `INCLUDE` columns to support Index Only Scans.
- Understanding Heap Fetches and buffer activity.
- Using `ANALYZE` to update database statistics.
- Understanding the relationship between query filtering, sorting, and aggregation.
- Measuring performance improvements using repeatable experiments.
- Understanding why indexes do not always eliminate all query processing costs.
- Evaluating database design trade-offs using measured performance.

## Important Notes

Execution times can vary depending on:

- Database cache state.
- Operating system cache.
- Available CPU resources.
- PostgreSQL worker scheduling.
- Storage performance.

The reported results are measurements from this local Docker-based environment and should not be treated as universal performance guarantees.

## Project Status

**Completed.**

The project includes:

- PostgreSQL 16 environment using Docker Compose.
- Database schema design and integrity constraints.
- Generation of 1.4 million test records.
- Three representative SQL query benchmarks.
- Before-and-after performance measurements across three trials per query.
- Query optimization using partial and covering indexes.
- Execution plan analysis using `EXPLAIN (ANALYZE, BUFFERS)`.
- Index selectivity experiment comparing `SELECT *` and `COUNT(*)`.
- Stock balance architecture decision documented.
- Benchmark summaries and execution plan files saved under `plans/`.
- Project documentation and GitHub repository.