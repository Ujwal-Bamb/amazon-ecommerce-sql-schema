# Amazon E-Commerce Relational Database & Product Dissection

[![PostgreSQL](https://img.shields.io/badge/PostgreSQL-18.7-336791?style=for-the-badge&logo=postgresql&logoColor=white)](https://www.postgresql.org/)
[![License](https://img.shields.io/badge/License-MIT-blue.svg?style=for-the-badge)](LICENSE)
[![Architecture](https://img.shields.io/badge/Schema-3NF%20Normalized-success?style=for-the-badge)](#relational-schema-architecture)
[![Build Status](https://img.shields.io/badge/Build-Verified%20on%20Postgres%2018-brightgreen?style=for-the-badge)](#database-execution--quickstart)

> An enterprise-grade relational database architecture and product engineering case study modeling Amazon's global multi-seller marketplace in **PostgreSQL 18.7**. Features 12 normalized entities in 3NF, recursive category trees, multi-seller Buy-Box resolution, distributed warehouse logistics, financial payment auditing, and 10 production-quality analytical queries.

---

## Visual Architecture (Entity-Relationship Diagram)

![Amazon E-Commerce ER Diagram](docs/er_diagram.png)

*The complete PostgreSQL 18.7 relational model visualized above illustrates primary/foreign key connections, multi-warehouse stock distribution, and transactional integrity constraints.*

---

## Architecture Highlights

1. **Third Normal Form (3NF) Relational Design:**  
   Eliminates update/insert anomalies across 12 decoupled entities, ensuring zero redundant data storage while accommodating high-concurrency transactional OLTP workloads.
2. **Decoupled Canonical Catalog vs. Commercial Listings ($M:N$):**  
   Standardizes catalog specifications in `product` while modeling real-time seller pricing, seller ratings, and competition in `product_listing`. This powers Amazon's algorithmic **Buy Box** pricing dynamics.
3. **Distributed Multi-Warehouse Logistics & Safety Stock ($M:N$):**  
   Resolves nationwide inventory across fulfillment centers (`warehouse`) via `inventory` with composite primary key `(listing_id, warehouse_id)` and engine-level `CHECK (stock_quantity >= 0)` constraints.
4. **Self-Referencing Hierarchical Category Taxonomy:**  
   Supports arbitrarily nested subcategory trees (`parent_category_id -> category_id`) queryable via recursive Common Table Expressions (`WITH RECURSIVE`).
5. **Point-in-Time Purchase Price Immutability:**  
   Captures snapshot unit prices in `order_item` at the exact second of purchase, insulating financial settlement from future vendor price changes.
6. **Financial Reconciliation & Idempotent Payment Auditing:**  
   Tracks transaction attempts (`payment`) linked to `orders`, supporting gateway retry patterns, failed transaction tracking, and conversion audits.

---

## Repository Structure

```text
amazon-ecommerce-sql-schema/
├── README.md                          # Senior-level project documentation & architecture guide
├── docs/
│   ├── er_diagram.png                 # Exported visual Entity-Relationship (ER) diagram
│   └── product_dissection.md          # Comprehensive Amazon product case study & entity breakdown
└── sql/
    ├── 01_create_tables.sql           # PostgreSQL 18.7 DDL export (12 tables, constraints, keys)
    ├── 02_seed_data.sql               # Realistic marketplace test dataset (Indian & Global context)
    └── 03_analytical_queries.sql      # 10 production SQL analytics scripts (CTEs, Window functions)
```

---

## Relational Entity Summary

| # | Entity Name | Table Identifier | Primary Key | Foreign Keys & References | Domain / Business Responsibility |
|---|---|---|---|---|---|
| **1** | **User** | `public.users` | `user_id` | *None* | Customer credentials, profile coordinates, and authentication hashes. |
| **2** | **Address** | `public.address` | `address_id` | `user_id` $\to$ `users(user_id)` | Delivery destinations per customer with `is_default` priority flags. |
| **3** | **Seller** | `public.seller` | `seller_id` | *None* | Third-party commercial merchants with verified platform `rating` (1–5). |
| **4** | **Category** | `public.category` | `category_id` | `parent_category_id` $\to$ `category(category_id)` | Self-referencing recursive catalog classification tree. |
| **5** | **Product** | `public.product` | `product_id` | `category_id` $\to$ `category(category_id)` | Seller-agnostic master product specifications (Brand, Title, Specs). |
| **6** | **Product Listing** | `public.product_listing` | `listing_id` | `product_id` $\to$ `product(product_id)`<br>`seller_id` $\to$ `seller(seller_id)` | Associative bridge resolving $M:N$; merchant pricing and Buy-Box competition. |
| **7** | **Orders** | `public.orders` | `order_id` | `user_id` $\to$ `users(user_id)`<br>`address_id` $\to$ `address(address_id)` | Customer order headers, gross total, and fulfillment lifecycle states. |
| **8** | **Order Item** | `public.order_item` | `order_item_id` | `order_id` $\to$ `orders(order_id)`<br>`listing_id` $\to$ `product_listing(listing_id)` | Granular order line items with locked purchase price and `quantity > 0`. |
| **9** | **Payment** | `public.payment` | `payment_id` | `order_id` $\to$ `orders(order_id)` | Multi-rail transaction audit log (`UPI`, `Cards`, `Net Banking`) with status tracking. |
| **10** | **Warehouse** | `public.warehouse` | `warehouse_id` | *None* | Physical regional fulfillment centers and logistics hubs. |
| **11** | **Inventory** | `public.inventory` | `(listing_id, warehouse_id)` | `listing_id` $\to$ `product_listing(listing_id)`<br>`warehouse_id` $\to$ `warehouse(warehouse_id)` | Associative stock matrix with engine `stock_quantity >= 0` check. |
| **12** | **Review** | `public.review` | `review_id` | `product_id` $\to$ `product(product_id)`<br>`user_id` $\to$ `users(user_id)` | Verified / unverified 1–5 star customer feedback and qualitative critique. |

---

## Database Execution & Quickstart

### Prerequisites
- **PostgreSQL 14+** (Developed and tested natively on **PostgreSQL 18.7**)
- Command-line tool `psql` or **pgAdmin 4**

### 1. Clone the Repository
```bash
git clone https://github.com/Ujwal-Bamb/amazon-ecommerce-sql-schema.git
cd amazon-ecommerce-sql-schema
```

### 2. Create the Database
```sql
CREATE DATABASE project_schema;
```

### 3. Execute Scripts in Topological Order
Run the SQL scripts in strict parent-to-child dependency order:

```bash
# Step 1: Create Schema (DDL)
psql -U postgres -d project_schema -f sql/01_create_tables.sql

# Step 2: Seed Realistic Test Data
psql -U postgres -d project_schema -f sql/02_seed_data.sql

# Step 3: Run the Analytical Query Suite
psql -U postgres -d project_schema -f sql/03_analytical_queries.sql
```

> **Note for Older `psql` Clients:** `sql/01_create_tables.sql` was generated via PostgreSQL 18.7 `pg_dump` and includes security session tokens (`\restrict` and `\unrestrict`). If executing in older client versions (< PostgreSQL 18), simply ignore or comment out those two directives; the underlying SQL DDL is 100% portable ANSI/PostgreSQL.

---

## Analytical Query Suite (Business Intelligence Use Cases)

The repository includes 10 production-quality SQL queries in [`sql/03_analytical_queries.sql`](sql/03_analytical_queries.sql) demonstrating advanced SQL techniques:

| Query | Business Problem Solved | Core SQL Concepts Used |
|---|---|---|
| **1. Multi-Seller Price & Buy-Box Comparison** | Identifies the winning seller for every product based on lowest price and highest merchant rating, calculating the price spread for competing vendors. | `RANK() OVER (PARTITION BY product_id ORDER BY price ASC, rating DESC)`, Window MIN() delta. |
| **2. Hierarchical Category Revenue Breakdown** | Aggregates revenue across deeply nested category hierarchies, rolling up leaf-level sales into top-level parent categories with percentage revenue share. | `WITH RECURSIVE`, Self-Referencing Joins, Window `SUM() OVER (PARTITION BY root_category_id)`. |
| **3. Order vs. Payment Reconciliation Audit** | Audits checkout conversion health, detecting clean settlements, recovery retries, gateway timeouts, and abandoned checkout flows. | Multi-table `LEFT JOIN`, Conditional `CASE` aggregation, `STRING_AGG()`. |
| **4. Top-Selling Products & GMV Contribution** | Analyzes Gross Merchandise Value (GMV), total units sold, and cumulative Pareto revenue share (80/20 distribution). | Common Table Expressions (CTEs), Running Totals via `SUM() OVER (ORDER BY ... ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)`. |
| **5. Warehouse Low-Stock & Restock Alert Report** | Monitors facility inventory levels against safety stock thresholds ($<15$ units per facility, $<25$ network-wide), triggering operational restock alerts. | Multi-table joins, Window Partitioning (`SUM(stock) OVER (PARTITION BY listing_id)`), Conditional Alert Rules. |
| **6. Customer Lifetime Value (CLV) & Segmentation** | Segments customer cohorts based on order frequency, delivered spend, and Average Order Value (AOV) into VIP, Active, and Prospect tiers. | `AVG()`, `COUNT(DISTINCT)`, `DENSE_RANK() OVER (ORDER BY total_spend DESC)`. |
| **7. Seller Performance Scorecard** | Evaluates vendor metrics: active catalog depth, units fulfilled, realized revenue, and catalog-weighted customer review averages. | Aggregation across multi-level joins, Correlated subqueries / CTEs, Window ranking. |
| **8. Verified Buyer Review Integrity Check** | Audits customer reviews by querying order history to distinguish verified purchasers from unverified third-party reviews, safeguarding marketplace trust. | Correlated Subquery with `EXISTS`, Conditional Flags, Relational Verification. |
| **9. Payment Method Mix & Gateway Success Rate** | Analyzes transaction volumes, success/failure rates, and total settled monetary volume across UPI, Credit Card, Debit Card, and Net Banking rails. | Pivot Aggregation, Ratio Math, Gateway Failure Auditing. |
| **10. Regional Delivery Demand by City & State** | Maps regional demand clusters across states and metropolitan areas to guide logistics expansion and new fulfillment center investments. | Geographic `GROUP BY`, Overall Spend Rollup, Window `SUM(SUM()) OVER ()` Share Calculations. |

---

## Detailed Product Dissection Case Study

For an in-depth breakdown of Amazon's platform architecture, business models (FBA, 3P marketplace), operational workflows, and cardinality mapping, read the full documentation in:  
**[docs/product_dissection.md](docs/product_dissection.md)**.

---

## Author & Project Metadata

- **Author:** Ujwal Bamb
- **Role:** Senior Database Architect & Data Engineer
- **Repository:** [https://github.com/Ujwal-Bamb/amazon-ecommerce-sql-schema](https://github.com/Ujwal-Bamb/amazon-ecommerce-sql-schema)
- **Target Engine:** PostgreSQL 18.7 (ANSI SQL Compatible)
- **License:** MIT License
