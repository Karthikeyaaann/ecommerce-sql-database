# E-Commerce Order & Inventory SQL Database

A normalized (3NF) relational database schema and analytical query suite written in ANSI SQL / MySQL.

## Highlights
- **Schema Design (DDL):** Four interconnected tables (`customers`, `products`, `orders`, `order_items`) enforced with primary keys, foreign keys (`ON DELETE CASCADE`), `CHECK`, `UNIQUE`, and composite indexes.
- **Analytical Queries (DQL):** Multi-table `INNER JOIN` and `LEFT JOIN` reports, `GROUP BY` / `HAVING` revenue aggregations, correlated subqueries, and a reporting `VIEW` (`vw_category_revenue`).
- **Transactional Stored Procedure:** `sp_place_order` validates stock availability with row-level locking (`FOR UPDATE`), inserts order records, and updates inventory atomically using `START TRANSACTION` / `COMMIT` / `ROLLBACK`.
