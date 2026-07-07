/*
  文件名称：01_check_tables.sql
  所属阶段：第一阶段 - 数据库检查
  文件作用：检查 Olist 数据库是否完整导入，包括数据库、数据表、字段结构、行数和关键字段关系。
  使用方式：在 Navicat 中连接 MySQL 后，打开本 SQL 文件，按顺序执行每一段 SQL。
*/

-- =========================================================
-- 1. 切换到项目数据库
-- =========================================================
USE olist_analysis;


-- =========================================================
-- 2. 查看当前数据库
-- 目的：确认当前操作的数据库是 olist_analysis，避免误查其他数据库。
-- =========================================================
SELECT DATABASE() AS current_database;


-- =========================================================
-- 3. 查看数据库中所有表
-- 目的：确认 9 张核心业务表是否全部存在。
-- 预期表：
-- orders、order_items、customers、products、payments、reviews、
-- sellers、geolocation、category_translation
-- =========================================================
SHOW TABLES;


-- =========================================================
-- 4. 检查项目所需表是否存在
-- 目的：用信息表检查核心数据表是否完整。
-- 如果某张表的 table_exists = 0，说明该表没有成功导入或表名不一致。
-- =========================================================
SELECT
    required_tables.table_name AS required_table_name,
    CASE
        WHEN information_schema.tables.table_name IS NULL THEN 0
        ELSE 1
    END AS table_exists
FROM (
    SELECT 'orders' AS table_name
    UNION ALL SELECT 'order_items'
    UNION ALL SELECT 'customers'
    UNION ALL SELECT 'products'
    UNION ALL SELECT 'payments'
    UNION ALL SELECT 'reviews'
    UNION ALL SELECT 'sellers'
    UNION ALL SELECT 'geolocation'
    UNION ALL SELECT 'category_translation'
) AS required_tables
LEFT JOIN information_schema.tables
    ON information_schema.tables.table_schema = 'olist_analysis'
    AND information_schema.tables.table_name = required_tables.table_name
ORDER BY required_tables.table_name;


-- =========================================================
-- 5. 查看每张表的存储信息
-- 目的：检查表引擎、编码、预计行数、数据大小等基础信息。
-- 注意：部分 MySQL 引擎中的 Rows 是估算值，精确行数请看下一段 SQL。
-- =========================================================
SHOW TABLE STATUS;


-- =========================================================
-- 6. 统计每张表的精确行数
-- 目的：确认每张表是否成功导入数据，并为数据字典提供记录数。
-- =========================================================
SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM orders
UNION ALL
SELECT 'order_items' AS table_name, COUNT(*) AS row_count FROM order_items
UNION ALL
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM customers
UNION ALL
SELECT 'products' AS table_name, COUNT(*) AS row_count FROM products
UNION ALL
SELECT 'payments' AS table_name, COUNT(*) AS row_count FROM payments
UNION ALL
SELECT 'reviews' AS table_name, COUNT(*) AS row_count FROM reviews
UNION ALL
SELECT 'sellers' AS table_name, COUNT(*) AS row_count FROM sellers
UNION ALL
SELECT 'geolocation' AS table_name, COUNT(*) AS row_count FROM geolocation
UNION ALL
SELECT 'category_translation' AS table_name, COUNT(*) AS row_count FROM category_translation
ORDER BY table_name;


-- =========================================================
-- 7. 查看所有表字段结构
-- 目的：集中查看字段名、数据类型、是否允许为空、默认值等信息。
-- 该结果后续用于编写 docs/03_data_dictionary.md。
-- =========================================================
SELECT
    table_name,
    ordinal_position,
    column_name,
    column_type,
    is_nullable,
    column_key,
    column_default,
    column_comment
FROM information_schema.columns
WHERE table_schema = 'olist_analysis'
  AND table_name IN (
      'orders',
      'order_items',
      'customers',
      'products',
      'payments',
      'reviews',
      'sellers',
      'geolocation',
      'category_translation'
  )
ORDER BY table_name, ordinal_position;


-- =========================================================
-- 8. 查看表的主键和索引信息
-- 目的：确认导入后的表是否保留了主键、索引等结构。
-- 如果没有索引，后续分析中可以根据查询需要补充优化建议。
-- =========================================================
SHOW INDEX FROM orders;
SHOW INDEX FROM order_items;
SHOW INDEX FROM customers;
SHOW INDEX FROM products;
SHOW INDEX FROM payments;
SHOW INDEX FROM reviews;
SHOW INDEX FROM sellers;
SHOW INDEX FROM geolocation;
SHOW INDEX FROM category_translation;


-- =========================================================
-- 9. 检查核心 ID 字段是否存在重复
-- 目的：识别业务主键或准主键是否唯一。
-- 说明：
-- orders.order_id、customers.customer_id、sellers.seller_id 通常应唯一。
-- order_items 中一个订单可能包含多个商品，因此 order_id 允许重复。
-- =========================================================
SELECT
    'orders.order_id' AS check_item,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT order_id) AS distinct_ids,
    COUNT(*) - COUNT(DISTINCT order_id) AS duplicate_count
FROM orders
UNION ALL
SELECT
    'customers.customer_id' AS check_item,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT customer_id) AS distinct_ids,
    COUNT(*) - COUNT(DISTINCT customer_id) AS duplicate_count
FROM customers
UNION ALL
SELECT
    'customers.customer_unique_id' AS check_item,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT customer_unique_id) AS distinct_ids,
    COUNT(*) - COUNT(DISTINCT customer_unique_id) AS duplicate_count
FROM customers
UNION ALL
SELECT
    'products.product_id' AS check_item,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT product_id) AS distinct_ids,
    COUNT(*) - COUNT(DISTINCT product_id) AS duplicate_count
FROM products
UNION ALL
SELECT
    'sellers.seller_id' AS check_item,
    COUNT(*) AS total_rows,
    COUNT(DISTINCT seller_id) AS distinct_ids,
    COUNT(*) - COUNT(DISTINCT seller_id) AS duplicate_count
FROM sellers;


-- =========================================================
-- 10. 检查核心业务表之间的关联覆盖情况
-- 目的：确认订单、用户、商品、卖家、支付、评价之间是否可以正常关联。
-- unmatched_count 越大，说明关联缺失越明显，后续需要在数据质量阶段重点说明。
-- =========================================================
SELECT
    'orders -> customers' AS relation_name,
    COUNT(*) AS total_rows,
    SUM(CASE WHEN customers.customer_id IS NULL THEN 1 ELSE 0 END) AS unmatched_count
FROM orders
LEFT JOIN customers
    ON orders.customer_id = customers.customer_id

UNION ALL

SELECT
    'order_items -> orders' AS relation_name,
    COUNT(*) AS total_rows,
    SUM(CASE WHEN orders.order_id IS NULL THEN 1 ELSE 0 END) AS unmatched_count
FROM order_items
LEFT JOIN orders
    ON order_items.order_id = orders.order_id

UNION ALL

SELECT
    'order_items -> products' AS relation_name,
    COUNT(*) AS total_rows,
    SUM(CASE WHEN products.product_id IS NULL THEN 1 ELSE 0 END) AS unmatched_count
FROM order_items
LEFT JOIN products
    ON order_items.product_id = products.product_id

UNION ALL

SELECT
    'order_items -> sellers' AS relation_name,
    COUNT(*) AS total_rows,
    SUM(CASE WHEN sellers.seller_id IS NULL THEN 1 ELSE 0 END) AS unmatched_count
FROM order_items
LEFT JOIN sellers
    ON order_items.seller_id = sellers.seller_id

UNION ALL

SELECT
    'payments -> orders' AS relation_name,
    COUNT(*) AS total_rows,
    SUM(CASE WHEN orders.order_id IS NULL THEN 1 ELSE 0 END) AS unmatched_count
FROM payments
LEFT JOIN orders
    ON payments.order_id = orders.order_id

UNION ALL

SELECT
    'reviews -> orders' AS relation_name,
    COUNT(*) AS total_rows,
    SUM(CASE WHEN orders.order_id IS NULL THEN 1 ELSE 0 END) AS unmatched_count
FROM reviews
LEFT JOIN orders
    ON reviews.order_id = orders.order_id;


-- =========================================================
-- 11. 检查订单时间范围
-- 目的：确认数据覆盖周期，后续用于经营趋势分析。
-- =========================================================
SELECT
    MIN(order_purchase_timestamp) AS min_purchase_time,
    MAX(order_purchase_timestamp) AS max_purchase_time,
    COUNT(*) AS total_orders
FROM orders;


-- =========================================================
-- 12. 检查订单状态分布
-- 目的：了解订单生命周期状态，为后续经营分析决定是否只统计 delivered 订单做准备。
-- =========================================================
SELECT
    order_status,
    COUNT(*) AS order_count,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM orders) * 100, 2) AS order_percentage
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;
