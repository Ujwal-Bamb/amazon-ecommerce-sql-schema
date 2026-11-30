-- ============================================================================
-- SCRIPT: 03_analytical_queries.sql
-- DESCRIPTION: 10 Production-Quality Analytical Queries for Amazon E-Commerce Database.
-- TARGET: PostgreSQL 18.7 (Relational Database & Product Dissection)
-- FEATURES DEMONSTRATED:
--   Multi-table JOINs, Self-referencing Recursive CTEs, Window Functions,
--   Pareto / Running Totals, Conditional Aggregation, Reconciliation Logic,
--   and E-Commerce Business Intelligence KPIs.
-- ============================================================================

-- ============================================================================
-- QUERY 1: Multi-Seller Price & Buy-Box Comparison
-- Business Problem: In a multi-seller marketplace like Amazon, multiple sellers list
-- the same SKU at different price points. Amazon's algorithmic 'Buy Box' awards the
-- prime CTA button based on competitive pricing and high seller ratings.
-- Concept: Window Functions (RANK() OVER PARTITION BY)
-- ============================================================================
SELECT 
    p.product_id,
    p.title AS product_title,
    s.seller_id,
    s.seller_name,
    s.rating AS seller_rating,
    pl.listing_id,
    pl.price AS listing_price,
    RANK() OVER (
        PARTITION BY p.product_id 
        ORDER BY pl.price ASC, s.rating DESC
    ) AS buy_box_rank,
    CASE 
        WHEN RANK() OVER (
            PARTITION BY p.product_id 
            ORDER BY pl.price ASC, s.rating DESC
        ) = 1 THEN 'WINNER'
        ELSE 'COMPETING'
    END AS buy_box_status,
    ROUND(pl.price - MIN(pl.price) OVER (PARTITION BY p.product_id), 2) AS price_delta_from_lowest
FROM public.product p
JOIN public.product_listing pl ON p.product_id = pl.product_id
JOIN public.seller s ON pl.seller_id = s.seller_id
ORDER BY p.product_id, buy_box_rank;


-- ============================================================================
-- QUERY 2: Hierarchical Category Revenue Breakdown
-- Business Problem: Categories form a multi-level tree hierarchy (e.g., Electronics -> 
-- Smartphones & Tablets -> Flagship Smartphones). Leadership requires revenue 
-- aggregated at the top-level root category as well as granular subcategories.
-- Concept: Recursive Common Table Expressions (WITH RECURSIVE)
-- ============================================================================
WITH RECURSIVE category_tree AS (
    -- Anchor member: select top-level root categories (parent_category_id IS NULL)
    SELECT 
        c.category_id,
        c.category_name,
        c.parent_category_id,
        c.category_id AS root_category_id,
        c.category_name AS root_category_name,
        1 AS depth,
        c.category_name::text AS path
    FROM public.category c
    WHERE c.parent_category_id IS NULL

    UNION ALL

    -- Recursive member: traverse down child subcategories
    SELECT 
        child.category_id,
        child.category_name,
        child.parent_category_id,
        parent.root_category_id,
        parent.root_category_name,
        parent.depth + 1,
        (parent.path || ' > ' || child.category_name)::text
    FROM public.category child
    JOIN category_tree parent ON child.parent_category_id = parent.category_id
),
category_sales AS (
    SELECT 
        p.category_id,
        COUNT(DISTINCT oi.order_item_id) AS total_items_sold,
        COALESCE(SUM(oi.quantity), 0) AS total_units_sold,
        COALESCE(SUM(oi.quantity * oi.price), 0.00) AS total_revenue
    FROM public.order_item oi
    JOIN public.product_listing pl ON oi.listing_id = pl.listing_id
    JOIN public.product p ON pl.product_id = p.product_id
    JOIN public.orders o ON oi.order_id = o.order_id
    WHERE o.order_status IN ('shipped', 'delivered')
    GROUP BY p.category_id
)
SELECT 
    ct.root_category_name,
    ct.category_name AS leaf_category_name,
    ct.path AS category_hierarchy,
    ct.depth,
    COALESCE(cs.total_units_sold, 0) AS units_sold,
    COALESCE(cs.total_revenue, 0.00) AS subcategory_revenue,
    SUM(COALESCE(cs.total_revenue, 0.00)) OVER (PARTITION BY ct.root_category_id) AS total_root_category_revenue,
    CASE 
        WHEN SUM(COALESCE(cs.total_revenue, 0.00)) OVER (PARTITION BY ct.root_category_id) > 0 THEN
            ROUND((COALESCE(cs.total_revenue, 0.00) / SUM(COALESCE(cs.total_revenue, 0.00)) OVER (PARTITION BY ct.root_category_id) * 100), 2)
        ELSE 0.00
    END AS revenue_share_percentage
FROM category_tree ct
LEFT JOIN category_sales cs ON ct.category_id = cs.category_id
ORDER BY ct.root_category_id, ct.depth, subcategory_revenue DESC;


-- ============================================================================
-- QUERY 3: Order vs. Payment Reconciliation Audit
-- Business Problem: Financial reconciliation requires identifying orders where payment
-- attempts failed, multiple payment attempts occurred (retries), or where payment is
-- pending, flagging potential discrepancies in checkout conversions.
-- Concept: Aggregation, Conditional CASE Statements, Left Outer Join
-- ============================================================================
SELECT 
    o.order_id,
    o.user_id,
    u.name AS customer_name,
    o.order_status,
    o.total_amount AS order_amount,
    COUNT(p.payment_id) AS total_payment_attempts,
    COUNT(CASE WHEN p.payment_status = 'completed' THEN 1 END) AS successful_payments,
    COUNT(CASE WHEN p.payment_status = 'failed' THEN 1 END) AS failed_attempts,
    COUNT(CASE WHEN p.payment_status = 'pending' THEN 1 END) AS pending_attempts,
    STRING_AGG(DISTINCT p.payment_method, ', ') AS payment_methods_used,
    CASE 
        WHEN COUNT(p.payment_id) = 0 THEN 'FLAG: No Payment Record'
        WHEN COUNT(CASE WHEN p.payment_status = 'completed' THEN 1 END) = 1 
             AND COUNT(CASE WHEN p.payment_status = 'failed' THEN 1 END) = 0 THEN 'Clean Settlement'
        WHEN COUNT(CASE WHEN p.payment_status = 'completed' THEN 1 END) = 1 
             AND COUNT(CASE WHEN p.payment_status = 'failed' THEN 1 END) > 0 THEN 'Recovered After Failure (Retry)'
        WHEN COUNT(CASE WHEN p.payment_status = 'completed' THEN 1 END) = 0 
             AND COUNT(CASE WHEN p.payment_status = 'failed' THEN 1 END) > 0 THEN 'FLAG: Abandoned / Unresolved Failure'
        WHEN COUNT(CASE WHEN p.payment_status = 'pending' THEN 1 END) > 0 THEN 'FLAG: Gateway Pending'
        ELSE 'Review Discrepancy'
    END AS audit_status
FROM public.orders o
JOIN public.users u ON o.user_id = u.user_id
LEFT JOIN public.payment p ON o.order_id = p.order_id
GROUP BY o.order_id, o.user_id, u.name, o.order_status, o.total_amount
ORDER BY o.order_id;


-- ============================================================================
-- QUERY 4: Top-Selling Products & GMV Contribution
-- Business Problem: Product managers need to analyze Gross Merchandise Value (GMV),
-- units sold, and cumulative Pareto revenue share (80/20 rule) across the catalog.
-- Concept: Window Functions (Running Totals via SUM() OVER (...))
-- ============================================================================
WITH product_revenue AS (
    SELECT 
        p.product_id,
        p.title AS product_name,
        p.brand,
        c.category_name,
        COALESCE(SUM(oi.quantity), 0) AS total_units_sold,
        COALESCE(SUM(oi.quantity * oi.price), 0.00) AS product_gmv
    FROM public.product p
    JOIN public.category c ON p.category_id = c.category_id
    JOIN public.product_listing pl ON p.product_id = pl.product_id
    JOIN public.order_item oi ON pl.listing_id = oi.listing_id
    JOIN public.orders o ON oi.order_id = o.order_id
    WHERE o.order_status IN ('shipped', 'delivered')
    GROUP BY p.product_id, p.title, p.brand, c.category_name
),
total_marketplace_revenue AS (
    SELECT SUM(product_gmv) AS total_gmv FROM product_revenue
)
SELECT 
    pr.product_id,
    pr.product_name,
    pr.brand,
    pr.category_name,
    pr.total_units_sold,
    pr.product_gmv,
    ROUND((pr.product_gmv / tm.total_gmv * 100), 2) AS gmv_percentage,
    ROUND(
        SUM(pr.product_gmv) OVER (
            ORDER BY pr.product_gmv DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
        ) / tm.total_gmv * 100, 
        2
    ) AS cumulative_gmv_share_percentage,
    DENSE_RANK() OVER (ORDER BY pr.product_gmv DESC) AS revenue_rank
FROM product_revenue pr
CROSS JOIN total_marketplace_revenue tm
ORDER BY pr.product_gmv DESC;


-- ============================================================================
-- QUERY 5: Warehouse Low-Stock & Restock Alert Report
-- Business Problem: Supply chain managers need real-time alerts when inventory
-- at specific fulfillment centers or across the entire network falls below safe
-- reorder thresholds (e.g., <= 15 units), preventing stockouts on high-demand items.
-- Concept: Multi-table JOINs, Aggregation, Conditional CASE alerts
-- ============================================================================
WITH listing_stock_summary AS (
    SELECT 
        i.listing_id,
        pl.product_id,
        p.title AS product_name,
        s.seller_name,
        w.warehouse_id,
        w.location AS warehouse_location,
        i.stock_quantity,
        SUM(i.stock_quantity) OVER (PARTITION BY i.listing_id) AS total_network_stock
    FROM public.inventory i
    JOIN public.product_listing pl ON i.listing_id = pl.listing_id
    JOIN public.product p ON pl.product_id = p.product_id
    JOIN public.seller s ON pl.seller_id = s.seller_id
    JOIN public.warehouse w ON i.warehouse_id = w.warehouse_id
)
SELECT 
    listing_id,
    product_name,
    seller_name,
    warehouse_id,
    warehouse_location,
    stock_quantity AS warehouse_stock,
    total_network_stock,
    CASE 
        WHEN stock_quantity <= 5 THEN 'CRITICAL: Immediate Restock Required'
        WHEN stock_quantity <= 15 THEN 'WARNING: Low Warehouse Stock'
        ELSE 'HEALTHY'
    END AS warehouse_alert_level,
    CASE 
        WHEN total_network_stock <= 10 THEN 'NETWORK CRITICAL'
        WHEN total_network_stock <= 25 THEN 'NETWORK REORDER NEEDED'
        ELSE 'NETWORK HEALTHY'
    END AS network_alert_level
FROM listing_stock_summary
WHERE stock_quantity <= 15 OR total_network_stock <= 25
ORDER BY stock_quantity ASC, total_network_stock ASC;


-- ============================================================================
-- QUERY 6: Customer Lifetime Value (CLV) & Repeat Buyer Segmentation
-- Business Problem: Marketing and retention teams need to segment customers by order
-- frequency, average order value (AOV), and total monetary spend to identify VIPs.
-- Concept: Customer Segmentation, Aggregation, Ranking
-- ============================================================================
WITH customer_metrics AS (
    SELECT 
        u.user_id,
        u.name AS customer_name,
        u.email,
        COUNT(o.order_id) AS total_orders,
        COUNT(CASE WHEN o.order_status = 'delivered' THEN 1 END) AS completed_orders,
        COALESCE(SUM(CASE WHEN o.order_status = 'delivered' THEN o.total_amount ELSE 0 END), 0.00) AS total_spend,
        COALESCE(ROUND(AVG(CASE WHEN o.order_status = 'delivered' THEN o.total_amount END), 2), 0.00) AS average_order_value,
        MIN(o.created_at) AS first_order_date,
        MAX(o.created_at) AS latest_order_date
    FROM public.users u
    LEFT JOIN public.orders o ON u.user_id = o.user_id
    GROUP BY u.user_id, u.name, u.email
)
SELECT 
    user_id,
    customer_name,
    email,
    total_orders,
    completed_orders,
    total_spend,
    average_order_value,
    CASE 
        WHEN total_orders = 0 THEN 'Prospect / Inactive'
        WHEN total_orders = 1 AND total_spend >= 100000 THEN 'High-Value One-Time Buyer'
        WHEN total_orders = 1 THEN 'New One-Time Buyer'
        WHEN total_orders >= 2 AND total_spend >= 100000 THEN 'VIP Repeat Buyer'
        ELSE 'Active Repeat Buyer'
    END AS customer_tier,
    DENSE_RANK() OVER (ORDER BY total_spend DESC) AS spend_rank
FROM customer_metrics
ORDER BY total_spend DESC, total_orders DESC;


-- ============================================================================
-- QUERY 7: Seller Scorecard (GMV, Fulfilled Units & Product Rating)
-- Business Problem: Merchant performance evaluation requires auditing sellers based
-- on active listings, delivered units, realized GMV, and customer review scores.
-- Concept: Multi-table Aggregation, Left Joins, Ranking
-- ============================================================================
WITH seller_sales AS (
    SELECT 
        s.seller_id,
        s.seller_name,
        s.rating AS declared_seller_rating,
        COUNT(DISTINCT pl.listing_id) AS active_catalog_listings,
        COUNT(DISTINCT o.order_id) AS total_orders_fulfilled,
        COALESCE(SUM(oi.quantity), 0) AS total_units_sold,
        COALESCE(SUM(oi.quantity * oi.price), 0.00) AS realized_gmv
    FROM public.seller s
    LEFT JOIN public.product_listing pl ON s.seller_id = pl.seller_id
    LEFT JOIN public.order_item oi ON pl.listing_id = oi.listing_id
    LEFT JOIN public.orders o ON oi.order_id = o.order_id AND o.order_status IN ('shipped', 'delivered')
    GROUP BY s.seller_id, s.seller_name, s.rating
),
seller_reviews AS (
    SELECT 
        pl.seller_id,
        ROUND(AVG(r.rating)::numeric, 2) AS avg_product_rating,
        COUNT(r.review_id) AS review_count
    FROM public.product_listing pl
    JOIN public.review r ON pl.product_id = r.product_id
    GROUP BY pl.seller_id
)
SELECT 
    ss.seller_id,
    ss.seller_name,
    ss.declared_seller_rating,
    ss.active_catalog_listings,
    ss.total_orders_fulfilled,
    ss.total_units_sold,
    ss.realized_gmv,
    COALESCE(sr.avg_product_rating, 0.00) AS avg_catalog_review_rating,
    COALESCE(sr.review_count, 0) AS total_reviews_received,
    DENSE_RANK() OVER (ORDER BY ss.realized_gmv DESC) AS gmv_rank
FROM seller_sales ss
LEFT JOIN seller_reviews sr ON ss.seller_id = sr.seller_id
ORDER BY ss.realized_gmv DESC, ss.total_units_sold DESC;


-- ============================================================================
-- QUERY 8: Verified Buyer Review Integrity Check
-- Business Problem: Marketplace trust relies on authentic customer feedback. Amazon
-- differentiates between verified purchasers and unverified third-party reviews to
-- combat astroturfing and fake review manipulation.
-- Concept: Correlated Subquery / EXISTS Check, Categorical Aggregation
-- ============================================================================
WITH review_verification AS (
    SELECT 
        r.review_id,
        r.product_id,
        p.title AS product_name,
        r.user_id,
        u.name AS reviewer_name,
        r.rating,
        r.comment,
        r.created_at AS review_date,
        CASE 
            WHEN EXISTS (
                SELECT 1 
                FROM public.orders o
                JOIN public.order_item oi ON o.order_id = oi.order_id
                JOIN public.product_listing pl ON oi.listing_id = pl.listing_id
                WHERE o.user_id = r.user_id 
                  AND pl.product_id = r.product_id
                  AND o.order_status IN ('delivered', 'shipped')
            ) THEN 'VERIFIED PURCHASE'
            ELSE 'UNVERIFIED REVIEW'
        END AS verification_status
    FROM public.review r
    JOIN public.product p ON r.product_id = p.product_id
    JOIN public.users u ON r.user_id = u.user_id
)
SELECT 
    review_id,
    product_name,
    reviewer_name,
    rating,
    verification_status,
    comment,
    review_date
FROM review_verification
ORDER BY verification_status DESC, rating DESC, review_id ASC;


-- ============================================================================
-- QUERY 9: Payment Method Mix & Success Rate
-- Business Problem: Payment gateway orchestration teams analyze checkout friction,
-- comparing success vs. failure rates across UPI, Cards, and Net Banking to optimize
-- checkout routing.
-- Concept: Pivot Aggregations, Percentage Calculation, Conditional SUM()
-- ============================================================================
SELECT 
    p.payment_method,
    COUNT(p.payment_id) AS total_transactions,
    COUNT(CASE WHEN p.payment_status = 'completed' THEN 1 END) AS successful_transactions,
    COUNT(CASE WHEN p.payment_status = 'failed' THEN 1 END) AS failed_transactions,
    COUNT(CASE WHEN p.payment_status = 'pending' THEN 1 END) AS pending_transactions,
    ROUND(
        COUNT(CASE WHEN p.payment_status = 'completed' THEN 1 END)::numeric / 
        COUNT(p.payment_id)::numeric * 100, 
        2
    ) AS success_rate_percentage,
    ROUND(
        COUNT(CASE WHEN p.payment_status = 'failed' THEN 1 END)::numeric / 
        COUNT(p.payment_id)::numeric * 100, 
        2
    ) AS failure_rate_percentage,
    COALESCE(SUM(CASE WHEN p.payment_status = 'completed' THEN o.total_amount ELSE 0 END), 0.00) AS total_settled_volume
FROM public.payment p
JOIN public.orders o ON p.order_id = o.order_id
GROUP BY p.payment_method
ORDER BY total_transactions DESC, success_rate_percentage DESC;


-- ============================================================================
-- QUERY 10: Regional Delivery Demand by City & State
-- Business Problem: Logistics planning requires regional heatmaps to determine where
-- to open new fulfillment centers or expand delivery hubs based on regional GMV
-- and delivery order density.
-- Concept: Grouping, Window Aggregations, Geographic Spend Distribution
-- ============================================================================
SELECT 
    a.country,
    a.state,
    a.city,
    COUNT(DISTINCT o.order_id) AS order_volume,
    COUNT(oi.order_item_id) AS total_items_shipped,
    SUM(o.total_amount) AS total_regional_spend,
    ROUND(AVG(o.total_amount), 2) AS average_order_value,
    ROUND(
        SUM(o.total_amount) / 
        SUM(SUM(o.total_amount)) OVER () * 100, 
        2
    ) AS national_spend_share_percentage
FROM public.orders o
JOIN public.address a ON o.address_id = a.address_id
JOIN public.order_item oi ON o.order_id = oi.order_id
GROUP BY a.country, a.state, a.city
ORDER BY total_regional_spend DESC, order_volume DESC;
