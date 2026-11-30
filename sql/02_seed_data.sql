-- ============================================================================
-- SCRIPT: 02_seed_data.sql
-- DESCRIPTION: Production-grade realistic seed data for Amazon E-Commerce schema.
-- TARGET: PostgreSQL 18.7 (Relational Database & Product Dissection)
-- EXECUTION ORDER:
--   users -> address -> seller -> category -> product -> product_listing
--   -> warehouse -> inventory -> orders -> order_item -> payment -> review
-- ============================================================================

-- Clean existing data in reverse dependency order for safe re-runs
TRUNCATE TABLE public.review CASCADE;
TRUNCATE TABLE public.payment CASCADE;
TRUNCATE TABLE public.order_item CASCADE;
TRUNCATE TABLE public.orders CASCADE;
TRUNCATE TABLE public.inventory CASCADE;
TRUNCATE TABLE public.warehouse CASCADE;
TRUNCATE TABLE public.product_listing CASCADE;
TRUNCATE TABLE public.product CASCADE;
TRUNCATE TABLE public.category CASCADE;
TRUNCATE TABLE public.seller CASCADE;
TRUNCATE TABLE public.address CASCADE;
TRUNCATE TABLE public.users CASCADE;

-- ----------------------------------------------------------------------------
-- 1. SEED: users (10 Users - Indian & Global Marketplace Customers)
-- ----------------------------------------------------------------------------
INSERT INTO public.users (user_id, name, email, phone_number, password_hash, created_at) VALUES
(1, 'Aarav Sharma', 'aarav.sharma@example.in', '+91-9820123456', '.k7p3W81oJbQ0gGqOCf8mXm6Zc12u7Q1kY0vR5iX7zD7kC6a', '2025-01-15 09:30:00'),
(2, 'Priya Patel', 'priya.patel@example.in', '+91-9876543210', '.l8q4X92pKcR1hHrPDg9nYn7ad23v8R2lZ1wS6jY8aE8lD7b', '2025-01-20 11:15:00'),
(3, 'Rohan Mehta', 'rohan.mehta@example.in', '+91-9811122334', '.m9r5Y03qLdS2iIsQEh0oZo8be34w9S3mA2xT7kZ9bF9mE8c', '2025-02-01 14:45:00'),
(4, 'Ananya Iyer', 'ananya.iyer@example.in', '+91-9833344556', '.nas6Z14rMeT3jJtRFj1pap9cf45x0T4nB3yU8la0cG0nF9d', '2025-02-10 16:20:00'),
(5, 'Vikram Singh', 'vikram.singh@example.in', '+91-9844455667', '.obt7a25sNfU4kKuSGk2qbq0dg56y1U5oC4zV9mb1dH1oG0e', '2025-02-18 10:05:00'),
(6, 'Sneha Kulkarni', 'sneha.kulkarni@example.in', '+91-9855566778', '.pcu8b36tOgV5lLvTHl3rcr1eh67z2V6pD5aW0nc2eI2pH1f', '2025-02-25 18:30:00'),
(7, 'David Miller', 'david.miller@example.com', '+1-4155552671', '.qdv9c47uPhW6mMwUIm4sds2fi78a3W7qE6bX1od3fJ3qI2g', '2025-03-01 08:00:00'),
(8, 'Neha Gupta', 'neha.gupta@example.in', '+91-9866677889', '.rew0d58vQiX7nNxVJn5tet3gj89b4X8rF7cY2pe4gK4rJ3h', '2025-03-05 13:10:00'),
(9, 'Rahul Verma', 'rahul.verma@example.in', '+91-9877788990', '.sfx1e69wRjY8oOyWKo6ufu4hk90c5Y9sG8dZ3qf5hL5sK4i', '2025-03-12 15:40:00'),
(10, 'Pooja Reddy', 'pooja.reddy@example.in', '+91-9888899001', '.tgy2f70xSkZ9pPzXLp7vgv5il01d6Z0tH9ea4rg6iM6tL5j', '2025-03-20 17:25:00');

-- ----------------------------------------------------------------------------
-- 2. SEED: address (16 Delivery Addresses with Default Flags)
-- ----------------------------------------------------------------------------
INSERT INTO public.address (address_id, user_id, address_line, city, state, country, postal_code, is_default) VALUES
(1, 1, 'Flat 402, Sea Green Heights, Worli Sea Face', 'Mumbai', 'Maharashtra', 'India', '400018', true),
(2, 1, 'WeWork Platinum Tower, Level 5, Bandra Kurla Complex', 'Mumbai', 'Maharashtra', 'India', '400051', false),
(3, 2, 'Villa 14, Palm Meadows, Whitefield', 'Bengaluru', 'Karnataka', 'India', '560066', true),
(4, 2, 'Manyata Tech Park, Block D3, Outer Ring Road', 'Bengaluru', 'Karnataka', 'India', '560045', false),
(5, 3, '124/B, Model Town Phase 2', 'New Delhi', 'Delhi', 'India', '110009', true),
(6, 3, 'Connaught Place, Block F, Inner Circle', 'New Delhi', 'Delhi', 'India', '110001', false),
(7, 4, '8th Floor, Express Towers, Nariman Point', 'Mumbai', 'Maharashtra', 'India', '400021', true),
(8, 5, 'H-45, Sector 62', 'Noida', 'Uttar Pradesh', 'India', '201309', true),
(9, 5, 'Cyber City, Building 10C, DLF Phase 2', 'Gurugram', 'Haryana', 'India', '122002', false),
(10, 6, 'Flat 301, Suyog Leher, Baner Road', 'Pune', 'Maharashtra', 'India', '411045', true),
(11, 6, 'Shivaji Nagar, Opposite Modern College', 'Pune', 'Maharashtra', 'India', '411005', false),
(12, 7, '540 Howard St, Penthouse 4', 'San Francisco', 'California', 'United States', '94105', true),
(13, 8, '12-2-417, Mehdipatnam', 'Hyderabad', 'Telangana', 'India', '500028', true),
(14, 8, 'Hitec City, Mindspace Madhapur', 'Hyderabad', 'Telangana', 'India', '500081', false),
(15, 9, '77, Kanteerava Nagar, Nandini Layout', 'Bengaluru', 'Karnataka', 'India', '560096', true),
(16, 10, '34/2, Anna Nagar West', 'Chennai', 'Tamil Nadu', 'India', '600040', true);

-- ----------------------------------------------------------------------------
-- 3. SEED: seller (6 Verified Sellers with Ratings)
-- ----------------------------------------------------------------------------
INSERT INTO public.seller (seller_id, seller_name, email, rating, created_at) VALUES
(1, 'Appario Retail India', 'support@apparioretail.in', 5, '2024-01-10 10:00:00'),
(2, 'Cloudtail India Pvt Ltd', 'operations@cloudtail.in', 5, '2024-01-12 10:00:00'),
(3, 'ElectronicsHub Direct', 'contact@electronicshub.com', 4, '2024-03-01 11:30:00'),
(4, 'TechBazaar Solutions', 'sales@techbazaar.in', 4, '2024-04-15 09:00:00'),
(5, 'BookWorm Retailers', 'contact@bookwormretail.in', 4, '2024-05-20 14:00:00'),
(6, 'SmartHome & Lifestyle', 'help@smarthomelife.in', 3, '2024-06-05 16:30:00');

-- ----------------------------------------------------------------------------
-- 4. SEED: category (Hierarchical Parent & Child Taxonomies)
-- ----------------------------------------------------------------------------
INSERT INTO public.category (category_id, category_name, parent_category_id) VALUES
(1, 'Electronics', NULL),
(2, 'Books & Media', NULL),
(3, 'Home & Kitchen', NULL),
(4, 'Fashion & Apparel', NULL),
(5, 'Computers & Laptops', 1),
(6, 'Smartphones & Tablets', 1),
(7, 'Audio & Headphones', 1),
(8, 'Computer Science & Technology', 2),
(9, 'Business & Personal Growth', 2),
(10, 'Kitchen Appliances', 3),
(11, 'Cookware & Dining', 3),
(12, 'Footwear & Sneakers', 4),
(13, 'Flagship Smartphones', 6);

-- ----------------------------------------------------------------------------
-- 5. SEED: product (14 Products Across Diverse Brands and Categories)
-- ----------------------------------------------------------------------------
INSERT INTO public.product (product_id, title, product_description, brand, category_id, created_at) VALUES
(1, 'Apple iPhone 15 Pro 256GB Natural Titanium', 'Latest iPhone with A17 Pro chip, Grade 5 titanium frame, and USB-C.', 'Apple', 13, '2025-01-05 10:00:00'),
(2, 'Samsung Galaxy S24 Ultra 5G 512GB Titanium Black', 'Galaxy AI powered smartphone with Snapdragon 8 Gen 3 and 200MP camera.', 'Samsung', 13, '2025-01-06 10:00:00'),
(3, 'Apple MacBook Air 13-inch M2 8GB/256GB Space Grey', 'Ultra-thin portable laptop with Apple M2 silicon and Liquid Retina display.', 'Apple', 5, '2025-01-08 11:00:00'),
(4, 'Dell XPS 15 9530 Core i7 16GB/1TB SSD RTX 4050', 'Premium creator laptop with 15.6-inch OLED InfinityEdge touch display.', 'Dell', 5, '2025-01-10 12:00:00'),
(5, 'Sony WH-1000XM5 Wireless Noise Canceling Headphones', 'Industry leading active noise cancellation with 30-hour battery life.', 'Sony', 7, '2025-01-12 14:00:00'),
(6, 'Apple AirPods Pro (2nd Generation) with USB-C', 'Adaptive audio, active noise cancellation, and personalized spatial audio.', 'Apple', 7, '2025-01-15 09:00:00'),
(7, 'Designing Data-Intensive Applications by Martin Kleppmann', 'The definitive guide to reliable, scalable, and maintainable systems.', 'O''Reilly Media', 8, '2025-01-18 10:00:00'),
(8, 'Database System Concepts 7th Edition by Silberschatz', 'Comprehensive textbook on relational database systems and SQL theory.', 'McGraw Hill', 8, '2025-01-20 15:00:00'),
(9, 'Atomic Habits by James Clear', 'Proven framework for improving every day through tiny behavioral changes.', 'Penguin Random House', 9, '2025-01-22 11:00:00'),
(10, 'Philips Digital Air Fryer HD9252/90 4.1L', 'Rapid air technology air fryer with digital touch screen and keep warm mode.', 'Philips', 10, '2025-01-25 13:00:00'),
(11, 'Prestige Deluxe Alpha Stainless Steel Pressure Cooker 5L', 'Euroclad induction base pressure cooker with maximum safety features.', 'Prestige', 11, '2025-01-28 16:00:00'),
(12, 'Nike Air Zoom Pegasus 40 Running Shoes', 'Responsive daily road running shoes with dual Zoom Air cushioning units.', 'Nike', 12, '2025-02-01 10:00:00'),
(13, 'OnePlus 12 5G 16GB/512GB Silky Black', 'Hasselblad camera system with Snapdragon 8 Gen 3 and 100W SuperVOOC charging.', 'OnePlus', 6, '2025-02-05 12:00:00'),
(14, 'Bose QuietComfort Ultra Wireless Headphones', 'World-class spatialized audio with custom tune sound calibration.', 'Bose', 7, '2025-02-10 14:00:00');

-- ----------------------------------------------------------------------------
-- 6. SEED: product_listing (20 Multi-Seller Listings Demonstrating Marketplace Price Competition)
-- ----------------------------------------------------------------------------
INSERT INTO public.product_listing (listing_id, product_id, seller_id, price) VALUES
(1, 1, 1, 127999.00), -- iPhone 15 Pro by Appario
(2, 1, 2, 126499.00), -- iPhone 15 Pro by Cloudtail (Lowest Price, Buy Box Winner)
(3, 1, 3, 129000.00), -- iPhone 15 Pro by ElectronicsHub
(4, 2, 1, 129999.00), -- S24 Ultra by Appario (Lowest Price)
(5, 2, 3, 131999.00), -- S24 Ultra by ElectronicsHub
(6, 3, 1, 92990.00),  -- MacBook Air M2 by Appario
(7, 3, 4, 91490.00),  -- MacBook Air M2 by TechBazaar (Lowest Price)
(8, 4, 3, 174990.00), -- Dell XPS 15 by ElectronicsHub
(9, 5, 1, 26990.00),  -- Sony WH-1000XM5 by Appario
(10, 5, 4, 25990.00), -- Sony WH-1000XM5 by TechBazaar (Lowest Price)
(11, 6, 1, 20900.00), -- AirPods Pro 2 by Appario
(12, 6, 2, 19999.00), -- AirPods Pro 2 by Cloudtail (Lowest Price)
(13, 7, 5, 1450.00),  -- DDIA Book by BookWorm
(14, 7, 2, 1380.00),  -- DDIA Book by Cloudtail (Lowest Price)
(15, 8, 5, 890.00),   -- Database System Concepts by BookWorm
(16, 9, 5, 499.00),   -- Atomic Habits by BookWorm
(17, 10, 6, 6499.00), -- Philips Air Fryer by SmartHome
(18, 10, 1, 6299.00), -- Philips Air Fryer by Appario (Lowest Price)
(19, 11, 6, 2450.00), -- Prestige Cooker by SmartHome
(20, 12, 6, 8995.00); -- Nike Pegasus 40 by SmartHome

-- ----------------------------------------------------------------------------
-- 7. SEED: warehouse (4 Strategic Fulfillment Centers)
-- ----------------------------------------------------------------------------
INSERT INTO public.warehouse (warehouse_id, location) VALUES
(1, 'Amazon Fulfillment Center BOM1, Logistics Park, Bhiwandi, Thane, Maharashtra 421302'),
(2, 'Amazon Fulfillment Center DEL4, Bilaspur-Tauru Road, Gurugram, Haryana 122413'),
(3, 'Amazon Fulfillment Center BLR3, Hosur Road, Attibele, Bengaluru, Karnataka 562107'),
(4, 'Amazon Fulfillment Center HYD1, Shamshabad International Airport Zone, Hyderabad, Telangana 500108');

-- ----------------------------------------------------------------------------
-- 8. SEED: inventory (Distributed Inventory with Reorder / Low-Stock Alerts)
-- ----------------------------------------------------------------------------
INSERT INTO public.inventory (listing_id, warehouse_id, stock_quantity) VALUES
(1, 1, 45),
(1, 2, 30),
(1, 3, 20),
(2, 1, 6),   -- Low Stock
(2, 2, 3),   -- Low Stock (Total 9)
(3, 2, 12),
(3, 3, 15),
(4, 1, 25),
(4, 3, 18),
(4, 4, 10),
(5, 2, 4),   -- Low Stock
(5, 4, 2),   -- Low Stock (Total 6)
(6, 1, 35),
(6, 2, 40),
(7, 1, 8),   -- Low Stock
(7, 3, 5),   -- Low Stock (Total 13)
(8, 2, 4),   -- Critical Low Stock (Total 4)
(9, 1, 50),
(9, 3, 35),
(9, 4, 20),
(10, 2, 7),  -- Low Stock
(10, 3, 2),  -- Low Stock (Total 9)
(11, 1, 60),
(12, 1, 28),
(12, 3, 32),
(13, 3, 80),
(13, 4, 65),
(14, 1, 150),
(14, 2, 120),
(15, 3, 40),
(15, 4, 30),
(16, 1, 200),
(16, 2, 150),
(16, 3, 100),
(17, 2, 15),
(17, 4, 10),
(18, 1, 22),
(18, 3, 18),
(19, 1, 35),
(19, 4, 25),
(20, 2, 14),
(20, 3, 8);

-- ----------------------------------------------------------------------------
-- 9. SEED: orders (12 Orders Across Statuses: placed, shipped, delivered)
-- ----------------------------------------------------------------------------
INSERT INTO public.orders (order_id, user_id, address_id, order_status, total_amount, created_at) VALUES
(1, 1, 1, 'delivered', 146498.00, '2025-02-15 10:30:00'),
(2, 2, 3, 'delivered', 94250.00,  '2025-02-18 14:15:00'),
(3, 3, 5, 'delivered', 25990.00,  '2025-02-20 16:40:00'),
(4, 4, 7, 'delivered', 11199.00,  '2025-02-22 11:20:00'),
(5, 5, 8, 'shipped',   129999.00, '2025-02-25 09:10:00'),
(6, 6, 10, 'delivered', 9494.00,  '2025-02-28 13:50:00'),
(7, 1, 2, 'delivered', 3268.00,   '2025-03-02 15:00:00'),
(8, 8, 13, 'shipped',   26990.00, '2025-03-05 17:30:00'),
(9, 2, 4, 'delivered', 20900.00,  '2025-03-08 12:03:00'),
(10, 9, 15, 'placed',  174990.00, '2025-03-10 18:20:00'),
(11, 10, 16, 'placed', 6299.00,   '2025-03-12 10:45:00'),
(12, 3, 6, 'placed',   17990.00,  '2025-03-14 14:10:00');

-- ----------------------------------------------------------------------------
-- 10. SEED: order_item (18 Order Items, Quantities > 0, Exact Matching Totals)
-- ----------------------------------------------------------------------------
INSERT INTO public.order_item (order_item_id, order_id, listing_id, quantity, price) VALUES
-- Order 1: 126499.00 + 19999.00 = 146498.00
(1, 1, 2, 1, 126499.00),
(2, 1, 12, 1, 19999.00),

-- Order 2: 91490.00 + (2 * 1380.00) = 94250.00
(3, 2, 7, 1, 91490.00),
(4, 2, 14, 2, 1380.00),

-- Order 3: 1 * 25990.00 = 25990.00
(5, 3, 10, 1, 25990.00),

-- Order 4: 6299.00 + (2 * 2450.00) = 11199.00
(6, 4, 18, 1, 6299.00),
(7, 4, 19, 2, 2450.00),

-- Order 5: 1 * 129999.00 = 129999.00
(8, 5, 4, 1, 129999.00),

-- Order 6: 8995.00 + 499.00 = 9494.00
(9, 6, 20, 1, 8995.00),
(10, 6, 16, 1, 499.00),

-- Order 7: 1380.00 + 890.00 + (2 * 499.00) = 3268.00
(11, 7, 14, 1, 1380.00),
(12, 7, 15, 1, 890.00),
(13, 7, 16, 2, 499.00),

-- Order 8: 1 * 26990.00 = 26990.00
(14, 8, 9, 1, 26990.00),

-- Order 9: 1 * 20900.00 = 20900.00
(15, 9, 11, 1, 20900.00),

-- Order 10: 1 * 174990.00 = 174990.00
(16, 10, 8, 1, 174990.00),

-- Order 11: 1 * 6299.00 = 6299.00
(17, 11, 18, 1, 6299.00),

-- Order 12: 2 * 8995.00 = 17990.00
(18, 12, 20, 2, 8995.00);

-- ----------------------------------------------------------------------------
-- 11. SEED: payment (Payment Records: UPI, Credit Card, Debit Card, Net Banking)
-- Covers: completed transactions, retry flows (failed -> completed), isolated failures, and pending states.
-- ----------------------------------------------------------------------------
INSERT INTO public.payment (payment_id, order_id, payment_method, payment_status, paid_at) VALUES
(1, 1, 'UPI', 'completed', '2025-02-15 10:32:10'),
(2, 2, 'Credit Card', 'completed', '2025-02-18 14:17:45'),
(3, 3, 'Debit Card', 'completed', '2025-02-20 16:42:00'),
(4, 4, 'UPI', 'completed', '2025-02-22 11:22:15'),
(5, 5, 'Net Banking', 'completed', '2025-02-25 09:12:30'),
(6, 6, 'UPI', 'completed', '2025-02-28 13:52:10'),
(7, 7, 'UPI', 'completed', '2025-03-02 15:01:50'),
(8, 8, 'Credit Card', 'completed', '2025-03-05 17:33:00'),
(9, 9, 'Credit Card', 'completed', '2025-03-08 12:03:20'),
(10, 10, 'Credit Card', 'failed', '2025-03-10 18:22:10'),     -- Initial gateway timeout
(11, 10, 'Net Banking', 'completed', '2025-03-10 18:26:40'),  -- Successful retry
(12, 11, 'Debit Card', 'failed', '2025-03-12 10:48:15'),      -- Pending user retry
(13, 12, 'UPI', 'pending', '2025-03-14 14:11:00');             -- Asynchronous gateway processing

-- ----------------------------------------------------------------------------
-- 12. SEED: review (13 Product Reviews: Verified Purchases vs Unverified Reviews)
-- ----------------------------------------------------------------------------
INSERT INTO public.review (review_id, product_id, user_id, rating, comment, created_at) VALUES
-- Verified Buyers (Users who actually ordered and received these products):
(1, 1, 1, 5, 'Phenomenal performance and lightweight titanium feel. Battery easily lasts a full day.', '2025-02-20 18:00:00'),
(2, 6, 1, 5, 'Noise cancellation is significantly better than gen 1. Type-C case is very convenient.', '2025-02-22 09:30:00'),
(3, 3, 2, 5, 'Best ultrabook on the market. Silent, zero fan noise, and handles Docker and coding effortlessly.', '2025-02-24 14:10:00'),
(4, 7, 2, 5, 'Must read for every backend engineer and architect. Explains distributed transactions brilliantly.', '2025-02-25 11:00:00'),
(5, 5, 3, 4, 'Outstanding sound quality and ANC, though the headband gets slightly warm during long listening sessions.', '2025-02-26 16:45:00'),
(6, 10, 4, 5, 'Game changer for healthy cooking. Crisps french fries and chicken with minimal oil.', '2025-03-01 10:15:00'),
(7, 11, 4, 4, 'Sturdy stainless steel build and works flawlessly on both gas and induction.', '2025-03-02 12:30:00'),
(8, 12, 6, 5, 'Extremely comfortable for daily 5k runs. Breathable mesh and great arch support.', '2025-03-04 08:20:00'),
(9, 9, 6, 5, 'Practical and actionable advice on habit formation. Highly recommend the physical copy.', '2025-03-05 19:00:00'),
(10, 8, 1, 4, 'Classic reference book with solid mathematical foundations of relational algebra.', '2025-03-07 15:00:00'),

-- Unverified Reviews (Users who left feedback without an order history for the product):
(11, 2, 7, 3, 'Specs look amazing on paper, but I found the camera post-processing overly saturated compared to Pixel.', '2025-03-08 17:30:00'),
(12, 1, 8, 4, 'Tried my colleague''s phone. The action button is great, but waiting for price drops.', '2025-03-10 11:45:00'),
(13, 4, 10, 2, 'Heard reports of thermal throttling on RTX 4050 under sustained rendering loads.', '2025-03-11 13:20:00');
