# Stock Balance Design Decision

## Context

The `stock_movements` table stores the complete history of inventory transactions.

To calculate the current stock of a component, the database executes:

```sql
SELECT SUM(quantity)
FROM stock_movements
WHERE component_id = 500;
```

An index on `component_id` with `INCLUDE (quantity)` improved the average execution time to approximately 0.407 ms.

However, as the number of movements grows, repeatedly calculating the balance may become more expensive.

## Options Considered

### Option 1: Stock on Read

Calculate the current balance directly from `stock_movements` whenever it is requested.

Advantages:
- Simple data model.
- Stock movements remain the single source of truth.
- No additional balance synchronization logic.

Disadvantages:
- Every balance request requires aggregation.
- Read cost increases as movement history grows.

### Option 2: Stored Stock Balance

Maintain a separate `stock_balances` table containing the current balance for each component.

Advantages:
- Very fast balance reads.
- Avoids repeatedly aggregating movement history.
- Suitable for read-heavy inventory workloads.

Disadvantages:
- Additional write complexity.
- Movement insertion and balance updates must happen in the same database transaction.
- Requires reconciliation to detect inconsistencies.

## Decision

For a high-volume, read-heavy inventory system, a separate `stock_balances` table is the preferred approach.

The `stock_movements` table remains the historical source of truth, while `stock_balances` provides fast access to current inventory quantities.

Both movement insertion and balance updates must be performed atomically within one database transaction.

## Important Consideration

The current performance experiment achieved an average execution time of approximately 0.407 ms for the indexed stock aggregation query.

Therefore, implementing a separate balance table is not currently justified by the measured performance alone.

It is documented as a future architectural optimization when workload measurements demonstrate a need for faster and more frequent balance reads.