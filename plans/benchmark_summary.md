# Performance Benchmark Summary

## Overview

This document summarizes the PostgreSQL performance experiments performed on a database containing approximately 1.4 million generated records.

Each query was measured three times before and after index optimization.

## Benchmark Results

| Query | Before (Avg) | After (Avg) | Speedup |
|---|---:|---:|---:|
| Q1 - Work Orders | 28.921 ms | 0.160 ms | 181x |
| Q2 - Stock Balance | 33.036 ms | 0.407 ms | 81x |
| Q3 - Faults | 26.589 ms | 9.927 ms | 2.68x |

## Indexes Used

### Q1 - Work Orders

```sql
CREATE INDEX idx_wo_open_region
ON work_orders (region, opened_at DESC)
WHERE status = 'open';
```

### Q2 - Stock Movements

```sql
CREATE INDEX idx_moves_component
ON stock_movements (component_id)
INCLUDE (quantity);
```

### Q3 - Faults

```sql
CREATE INDEX idx_faults_reported_at
ON faults (reported_at)
INCLUDE (feeder);
```

## Key Findings

1. Q1 improved significantly because the partial composite index reduced the amount of data scanned and eliminated the additional sorting step.

2. Q2 benefited from an Index Only Scan, allowing PostgreSQL to calculate the stock balance directly from the index.

3. Q3 improved because the index reduced the number of records scanned, although grouping and sorting were still required.

4. An additional low-selectivity experiment demonstrated that PostgreSQL does not always use an index. The query planner may prefer a Sequential Scan when a large percentage of table rows must be retrieved.

## Measurement Notes

- Each benchmark result represents the average of three original execution measurements.
- Execution times may vary depending on cache state and system conditions.
- The files in this directory contain plan summaries based on the recorded experiments, not complete raw EXPLAIN ANALYZE outputs.
- The original measurements are preserved for comparison.

## Conclusion

The experiments demonstrate that effective indexing depends on query patterns, data distribution, selectivity, and the columns required by each query.

Index selection should be based on actual execution plans and measurements rather than assumptions.