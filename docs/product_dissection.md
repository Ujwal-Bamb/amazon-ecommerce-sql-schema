# Amazon E-Commerce Marketplace: Product Dissection & Database Architecture Case Study

![Amazon E-Commerce Architecture](er_diagram.png)

---

## 1. Executive Summary & Company Overview

**Amazon** is one of the world's largest e-commerce and cloud technology platforms. Founded in 1994 as an online bookstore, Amazon rapidly evolved into a global multi-seller marketplace serving hundreds of millions of active customers and millions of third-party sellers worldwide. 

The cornerstone of Amazon's operational excellence is its relentless customer obsession (*Customer Obsession Leadership Principle*), ultra-scalable cloud infrastructure, and a robust relational data model capable of maintaining high-throughput transactional integrity (ACID) while resolving complex many-to-many market dynamics.

This case study presents a comprehensive product dissection and relational database architecture modeled in **PostgreSQL 18.7**. It covers the end-to-end marketplace lifecycle: customer identities, multi-seller catalog competition, hierarchical taxonomies, distributed multi-warehouse inventory, order checkout pipelines, payment settlement reconciliation, and verified product feedback loops.

---

## 2. Real-World E-Commerce Problems Solved by Amazon

Amazon's marketplace architecture was engineered to dismantle foundational barriers in traditional retail and distributed e-commerce:

| # | Real-World Challenge | Amazon's Algorithmic & Platform Solution | Business & Engineering Impact |
|---|---|---|---|
| **1** | **Limited Access to Products & Sellers**<br>Traditional brick-and-mortar retail restricts shoppers to local geographic inventory with limited pricing transparency and zero seller competition. | Operates a centralized multi-seller marketplace where multiple independent vendors list against a single standardized canonical Product Master (`product_id`). | Maximizes catalog selection, fosters price competition, and provides global market access to small and medium enterprises (SMEs). |
| **2** | **Product Discovery Friction at Scale**<br>Navigating tens of millions of items across disparate domains overwhelms buyers, causing cart abandonment and search fatigue. | Implements a self-referencing hierarchical category taxonomy (`category`) paired with keyword search, facet filtering, and behavioral recommendations. | Accelerates discovery velocity, boosts session engagement, and lifts search-to-cart conversion rates. |
| **3** | **Information Asymmetry & Trust Deficit**<br>Inability to physically inspect goods online creates risk aversion regarding counterfeit goods and deceptive merchants. | Integrates dual reputation systems: seller ratings (`seller.rating`) and verified buyer product reviews (`review.rating` with relational purchase verification). | Eliminates information asymmetry, builds buyer confidence, and mitigates astroturfing via verified purchase checks. |
| **4** | **Checkout Friction & Cart Drop-Off**<br>Repetitive manual address entry and cumbersome multi-step payment gateways create severe checkout drop-offs. | Centralized user address book (`address.is_default`), unified shopping carts spanning multiple vendors, and one-click purchasing flows. | Minimizes checkout latency, reduces cart abandonment, and drives repeat purchasing behavior. |
| **5** | **Fulfillment Delays & Inventory Latency**<br>Unpredictable delivery SLAs and scattered stock lead to stockouts, cancelled orders, and degraded customer trust. | Fulfillment by Amazon (FBA) logistics network backed by a distributed multi-warehouse inventory relational model (`inventory` linking `listing_id` and `warehouse_id`). | Enables guaranteed 1-day/2-day delivery SLAs, eliminates seller fulfillment overhead, and provides real-time stock visibility. |
| **6** | **Friction in Returns & Refunds**<br>Opaque return policies and delayed refund settlements disincentivize first-time and high-value online purchases. | Standardized return workflows, automated reverse-logistics tracking, and instantaneous credit/gateway refund settlements. | Transforms returns from a friction point into a trust-building retention driver. |
| **7** | **Seller Inventory & Supply Chain Overhead**<br>Individual merchants struggle with warehouse leasing, safety stock calculations, and nationwide distribution logistics. | Unified seller inventory management interfaces with programmatic reorder thresholds and automated stock allocation across regional fulfillment centers. | Lowers barrier to entry for merchant onboarding, prevents regional stockouts, and scales marketplace GMV. |

---

## 3. Core Functional Modules & Platform Capabilities

The Amazon platform architecture decomposes into 10 decoupled functional modules:

```mermaid
flowchart TD
    subgraph Identity & Catalog
        U[1. User Account & Address Book]
        CAT[2. Hierarchical Category Taxonomy]
        P[3. Canonical Product Catalog]
        S[4. Multi-Seller Marketplace Engine]
    end

    subgraph Commerce & Fulfillment
        CART[5. Shopping Cart & Buy Box Engine]
        O[6. Order Lifecycle Management]
        PAY[7. Multi-Gateway Payment Settlement]
        FBA[8. Distributed Warehouse & FBA Logistics]
    end

    subgraph Trust & Post-Purchase
        REV[9. Verified Buyer Review System]
        RET[10. Returns, Refunds & Dispute Ops]
    end

    U --> O
    P --> S
    S --> CART
    CAT --> P
    CART --> O
    O --> PAY
    O --> FBA
    O --> REV
    O --> RET
```

1. **User Account & Identity Management (`public.users`)**  
   Manages customer authentication, cryptographic credential hashing (`password_hash`), contact coordinates, and persistent account profiles.
2. **Delivery Address Book (`public.address`)**  
   Supports 1-to-many delivery profiles per user (home, office, secondary residences) with a single active default shipping destination (`is_default = true`).
3. **Multi-Seller Marketplace Engine (`public.seller` & `public.product_listing`)**  
   Decouples the abstract item specification (`product`) from the commercial listing (`product_listing`), enabling multiple merchants to offer the same item at competitive price points with distinct seller ratings.
4. **Hierarchical Category Taxonomy (`public.category`)**  
   A self-referencing tree structure (`parent_category_id -> category_id`) allowing infinite subcategory nesting (e.g., *Electronics* $\to$ *Smartphones & Tablets* $\to$ *Flagship Smartphones*).
5. **Canonical Product Master (`public.product`)**  
   Stores seller-agnostic product specifications: title, brand, descriptive specifications, and classification hierarchy.
6. **Distributed Warehouse & Inventory Logistics (`public.warehouse` & `public.inventory`)**  
   Tracks physical SKU counts across geographically dispersed fulfillment centers via a composite primary key `(listing_id, warehouse_id)`, enforcing non-negative stock constraints (`CHECK (stock_quantity >= 0)`).
7. **Order Lifecycle Pipeline (`public.orders`)**  
   Tracks purchase headers, capturing buyer ID, destination shipping address ID, gross order amount, and state machine transitions (`placed` $\to$ `shipped` $\to$ `delivered` $\to$ `cancelled`).
8. **Granular Line-Item Fulfillment (`public.order_item`)**  
   Maintains line-level auditability for every item in an order, preserving historical purchase price and unit quantities with mandatory positive checks (`CHECK (quantity > 0)`).
9. **Financial Transaction & Payment Settlement (`public.payment`)**  
   Records transaction attempts across multiple payment rails (`UPI`, `Credit Card`, `Debit Card`, `Net Banking`), handling transaction states (`completed`, `pending`, `failed`) and supporting recovery retry flows.
10. **Customer Trust & Product Review Loop (`public.review`)**  
    Collects 1-to-5 star quantitative feedback and qualitative reviews, validated against order fulfillment history to distinguish verified purchasers from third-party commentary.

---

## 4. Complete 12-Entity Schema Breakdown

The relational schema is implemented in third normal form (3NF) within PostgreSQL 18.7. 

*(Note: The sequence below cleans the original numbering sequence 1 through 12, explicitly incorporating `seller.rating` as verified in the live PostgreSQL DDL.)*

### 1. `public.users`
- **Role:** Primary customer account entity storing login credentials and contact points.
- **Columns:**
  - `user_id` (`bigint`, PK, NOT NULL) — Unique surrogate account identifier.
  - `name` (`varchar(50)`, NOT NULL) — Customer full name.
  - `email` (`varchar(255)`, UNIQUE, NOT NULL) — Authentication email.
  - `phone_number` (`varchar(20)`, UNIQUE) — Verified mobile contact.
  - `password_hash` (`varchar(255)`, NOT NULL) — Bcrypt/Argon2 encrypted password digest.
  - `created_at` (`timestamp`, DEFAULT CURRENT_TIMESTAMP) — Account registration timestamp.

### 2. `public.address`
- **Role:** Geolocation delivery endpoints associated with customer accounts.
- **Columns:**
  - `address_id` (`bigint`, PK, NOT NULL) — Unique address identifier.
  - `user_id` (`bigint`, FK $\to$ `users.user_id`, NOT NULL) — Owning customer.
  - `address_line` (`varchar(500)`, NOT NULL) — Street address, suite/apartment number.
  - `city` (`varchar(50)`, NOT NULL) — Municipality / City name.
  - `state` (`varchar(50)`, NOT NULL) — Administrative province / state.
  - `country` (`varchar(50)`, NOT NULL) — Sovereign nation.
  - `postal_code` (`varchar(20)`, NOT NULL) — ZIP / PIN code.
  - `is_default` (`boolean`, DEFAULT false) — Active primary delivery address flag.

### 3. `public.seller`
- **Role:** Registered commercial merchants and third-party fulfillment partners.
- **Columns:**
  - `seller_id` (`bigint`, PK, NOT NULL) — Unique merchant identifier.
  - `seller_name` (`varchar(100)`, NOT NULL) — Registered legal or trade business name.
  - `email` (`varchar(255)`, UNIQUE, NOT NULL) — Merchant corporate contact email.
  - `rating` (`integer`) — *Platform seller reputation score (1 to 5), implemented in PostgreSQL 18.7 DDL for Buy-Box evaluation.*
  - `created_at` (`timestamp`, DEFAULT CURRENT_TIMESTAMP) — Seller onboarding timestamp.

### 4. `public.category`
- **Role:** Hierarchical self-referencing taxonomy tree organizing marketplace goods.
- **Columns:**
  - `category_id` (`bigint`, PK, NOT NULL) — Unique category node identifier.
  - `category_name` (`varchar(100)`, NOT NULL) — Category display name.
  - `parent_category_id` (`bigint`, FK $\to$ `category.category_id`, NULLABLE) — Self-referencing pointer to parent category (NULL denotes top-level root).

### 5. `public.product`
- **Role:** Seller-independent canonical product definition (Catalog Master).
- **Columns:**
  - `product_id` (`bigint`, PK, NOT NULL) — Universal product catalog identifier.
  - `title` (`varchar(100)`, NOT NULL) — Canonical product title.
  - `product_description` (`varchar(500)`, NOT NULL) — Technical and marketing overview.
  - `brand` (`varchar(100)`, NOT NULL) — Manufacturing brand name.
  - `category_id` (`bigint`, FK $\to$ `category.category_id`, NOT NULL) — Leaf category node.
  - `created_at` (`timestamp`, DEFAULT CURRENT_TIMESTAMP) — Catalog inception timestamp.

### 6. `public.product_listing`
- **Role:** Associative entity resolving the $M:N$ relationship between `product` and `seller`, storing merchant-specific pricing.
- **Columns:**
  - `listing_id` (`bigint`, PK, NOT NULL) — Unique marketplace SKU listing identifier.
  - `product_id` (`bigint`, FK $\to$ `product.product_id`, NOT NULL) — Referenced product.
  - `seller_id` (`bigint`, FK $\to$ `seller.seller_id`, NOT NULL) — Offering merchant.
  - `price` (`numeric(10,2)`, NOT NULL) — Real-time selling price.

### 7. `public.orders`
- **Role:** Purchase order header storing transactional metadata, destination, and gross value.
- **Columns:**
  - `order_id` (`bigint`, PK, NOT NULL) — Unique purchase order identifier.
  - `user_id` (`bigint`, FK $\to$ `users.user_id`, NOT NULL) — Purchasing customer.
  - `address_id` (`bigint`, FK $\to$ `address.address_id`, NOT NULL) — Snapshot shipping address.
  - `order_status` (`varchar(50)`, NOT NULL) — Fulfillment state (`placed`, `shipped`, `delivered`, `cancelled`).
  - `total_amount` (`numeric(10,2)`, NOT NULL) — Reconciled gross order monetary total.
  - `created_at` (`timestamp`, DEFAULT CURRENT_TIMESTAMP) — Checkout completion timestamp.

### 8. `public.order_item`
- **Role:** Individual item line-entries within an order, capturing point-in-time price and volume.
- **Columns:**
  - `order_item_id` (`bigint`, PK, NOT NULL) — Unique order line identifier.
  - `order_id` (`bigint`, FK $\to$ `orders.order_id`, NOT NULL) — Parent purchase order.
  - `listing_id` (`bigint`, FK $\to$ `product_listing.listing_id`, NOT NULL) — Purchased listing SKU.
  - `quantity` (`integer`, NOT NULL, `CHECK (quantity > 0)`) — Quantity ordered.
  - `price` (`numeric(10,2)`, NOT NULL) — Locked-in purchase price per unit.

### 9. `public.payment`
- **Role:** Financial audit ledger recording payment attempts and settlements.
- **Columns:**
  - `payment_id` (`bigint`, PK, NOT NULL) — Unique transaction identifier.
  - `order_id` (`bigint`, FK $\to$ `orders.order_id`, NOT NULL) — Target purchase order.
  - `payment_method` (`varchar(50)`, NOT NULL) — Instrument (`UPI`, `Credit Card`, `Debit Card`, `Net Banking`).
  - `payment_status` (`varchar(50)`, NOT NULL) — Settlement outcome (`completed`, `pending`, `failed`).
  - `paid_at` (`timestamp`, DEFAULT CURRENT_TIMESTAMP) — Settlement execution timestamp.

### 10. `public.warehouse`
- **Role:** Physical regional fulfillment centers and sortation nodes.
- **Columns:**
  - `warehouse_id` (`bigint`, PK, NOT NULL) — Unique fulfillment center identifier.
  - `location` (`varchar(500)`, NOT NULL) — Full physical facility address and logistics hub code.

### 11. `public.inventory`
- **Role:** Multi-warehouse stock tracking resolving the $M:N$ relationship between `product_listing` and `warehouse`.
- **Columns:**
  - `listing_id` (`bigint`, FK $\to$ `product_listing.listing_id`, NOT NULL) — Merchant listing SKU.
  - `warehouse_id` (`bigint`, FK $\to$ `warehouse.warehouse_id`, NOT NULL) — Storage fulfillment center.
  - `stock_quantity` (`integer`, NOT NULL, `CHECK (stock_quantity >= 0)`) — Available inventory count.
  - **Primary Key:** `PRIMARY KEY (listing_id, warehouse_id)`.

### 12. `public.review`
- **Role:** Consumer product evaluation and ratings.
- **Columns:**
  - `review_id` (`bigint`, PK, NOT NULL) — Unique review record identifier.
  - `product_id` (`bigint`, FK $\to$ `product.product_id`, NOT NULL) — Evaluated product.
  - `user_id` (`bigint`, FK $\to$ `users.user_id`, NOT NULL) — Reviewing customer.
  - `rating` (`integer`, `CHECK (rating >= 1 AND rating <= 5)`) — Star rating.
  - `comment` (`varchar(500)`) — Qualitative critique / commentary.
  - `created_at` (`timestamp`, DEFAULT CURRENT_TIMESTAMP) — Review submission timestamp.

---

## 5. Entity-Relationship Cardinality Summary

```mermaid
erDiagram
    users ||--o{ address : "1 : N (saves delivery locations)"
    users ||--o{ orders : "1 : N (places purchases)"
    users ||--o{ review : "1 : N (writes feedback)"
    address ||--o{ orders : "1 : N (ships to destination)"
    category ||--o{ category : "1 : N (self-referencing subcategories)"
    category ||--o{ product : "1 : N (classifies)"
    product ||--o{ product_listing : "1 : N (listed by multiple sellers)"
    seller ||--o{ product_listing : "1 : N (offers items at price points)"
    product_listing ||--o{ order_item : "1 : N (purchased in orders)"
    product_listing ||--o{ inventory : "1 : N (stocked across warehouses)"
    warehouse ||--o{ inventory : "1 : N (holds stock of listings)"
    orders ||--|{ order_item : "1 : N (contains line items)"
    orders ||--o{ payment : "1 : N (settled via transactions/retries)"
    product ||--o{ review : "1 : N (receives customer ratings)"
```

| Relationship Pair | Cardinality | Associative Bridge Entity | Architectural Rationale |
|---|:---:|---|---|
| **User $\to$ Address** | `1 : N` | Direct Foreign Key | A user maintains multiple home, office, or gift delivery locations. |
| **User $\to$ Order** | `1 : N` | Direct Foreign Key | A customer creates multiple historical orders over their customer lifetime. |
| **Address $\to$ Order** | `1 : N` | Direct Foreign Key | A single address can be reused across hundreds of orders over time. |
| **Category $\to$ Category** | `1 : N` | Self-Referencing Foreign Key | Models arbitrary hierarchical depth without requiring static schema migrations. |
| **Category $\to$ Product** | `1 : N` | Direct Foreign Key | Each product is assigned to exactly one granular leaf category node. |
| **Product $\leftrightarrow$ Seller** | `M : N` | `product_listing` | A product is offered by multiple competing merchants; a merchant sells thousands of products. |
| **Product Listing $\leftrightarrow$ Warehouse** | `M : N` | `inventory` (Composite PK) | A seller's listing is stocked across regional fulfillment centers to minimize last-mile latency. |
| **Order $\to$ Order Item** | `1 : N` | Direct Foreign Key | An order contains 1 or more distinct product items. |
| **Product Listing $\to$ Order Item** | `1 : N` | Direct Foreign Key | A specific seller listing appears across multiple orders placed by different customers. |
| **Order $\to$ Payment** | `1 : N` | Direct Foreign Key | An order can experience transient payment gateway failures before successful retry settlement. |
| **Product $\to$ Review** | `1 : N` | Direct Foreign Key | Products collect hundreds of customer ratings and qualitative comments. |
| **User $\to$ Review** | `1 : N` | Direct Foreign Key | A user contributes product feedback over time across diverse purchases. |

---

## 6. Key Database Design Patterns & Best Practices

1. **Surrogate Keys for High-Concurrency OLTP:**  
   All tables utilize `bigint` surrogate primary keys (`user_id`, `order_id`, `listing_id`), preventing cascading updates from natural keys while accommodating hyper-scale table growth exceeding $2^{31}-1$ rows.
2. **Defensive Domain Integrity Checks:**  
   - `order_item.quantity > 0`: Prevents invalid zero or negative quantity orders.
   - `inventory.stock_quantity >= 0`: Enforces physical inventory conservation at the database engine level, preventing phantom backorders.
   - `review.rating BETWEEN 1 AND 5`: Restricts feedback strictly to the standard 5-star scale.
3. **Point-in-Time Price Immutability:**  
   `order_item` explicitly duplicates `price` at time of purchase rather than joining dynamically to `product_listing.price`. This protects financial records against subsequent price fluctuations made by merchants.
4. **Referential Integrity & Cascading Rules:**  
   Foreign keys link every downstream transaction to verified parent entities. Seed scripts and maintenance jobs leverage strict topological dependency ordering.
5. **Decoupled Canonical Catalog vs. Commercial Listings:**  
   Separating `product` from `product_listing` is the foundational architectural pattern powering Amazon's Buy Box, enabling multiple sellers to compete on price, shipping speed, and seller rating without duplicating catalog metadata.
