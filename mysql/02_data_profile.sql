/*
  文件名称：02_data_profile.sql
  所属阶段：第一阶段 - 数据库检查
  文件作用：生成后续 SQL、Python、Power BI 分析真正需要的核心数据画像。
  使用方式：先执行 mysql/00_create_indexes.sql，再执行本文件。
*/

-- =========================================================
-- 1. 切换到项目数据库
-- =========================================================
USE olist_analysis;


-- =========================================================
-- 2. 订单时间范围
-- 目的：确认数据覆盖周期，为后续按月、季度、年度分析提供时间边界。
-- =========================================================
SELECT
    MIN(order_purchase_timestamp) AS min_purchase_time,
    MAX(order_purchase_timestamp) AS max_purchase_time,
    COUNT(*) AS order_count,
    COUNT(DISTINCT customer_id) AS customer_count
FROM orders;


-- =========================================================
-- 3. 订单状态分布
-- 目的：了解订单生命周期结构，后续经营分析通常重点关注 delivered 订单。
-- =========================================================
SELECT
    order_status,
    COUNT(*) AS order_count,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM orders) * 100, 2) AS order_percentage
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;


-- =========================================================
-- 4. 支付方式分布
-- 目的：了解不同支付方式的订单覆盖、支付金额和使用占比。
-- =========================================================
SELECT
    payment_type,
    COUNT(*) AS payment_count,
    COUNT(DISTINCT order_id) AS order_count,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(AVG(payment_value), 2) AS avg_payment_value,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM payments) * 100, 2) AS payment_count_percentage
FROM payments
GROUP BY payment_type
ORDER BY payment_count DESC;


-- =========================================================
-- 5. 评分分布
-- 目的：了解客户满意度结构，为后续物流履约和评价分析做准备。
-- =========================================================
SELECT
    review_score,
    COUNT(*) AS review_count,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM reviews) * 100, 2) AS review_percentage
FROM reviews
GROUP BY review_score
ORDER BY review_score;


-- =========================================================
-- 6. 商品类别数量
-- 目的：查看商品品类覆盖范围，并检查品类英文翻译是否完整。
-- =========================================================
SELECT
    COUNT(*) AS product_count,
    COUNT(DISTINCT products.product_id) AS unique_product_count,
    COUNT(DISTINCT products.product_category_name) AS category_count,
    COUNT(DISTINCT category_translation.product_category_name) AS translated_category_count,
    COUNT(DISTINCT products.product_category_name)
        - COUNT(DISTINCT category_translation.product_category_name) AS untranslated_category_count
FROM products
LEFT JOIN category_translation
    ON products.product_category_name = category_translation.product_category_name
WHERE products.product_category_name IS NOT NULL
  AND products.product_category_name <> '';


-- =========================================================
-- 7. 用户地区分布
-- 目的：识别核心消费区域，为后续区域销售分析和 Power BI 地图页做准备。
-- =========================================================
SELECT
    customer_state,
    COUNT(*) AS customer_count,
    COUNT(DISTINCT customer_unique_id) AS unique_customer_count,
    COUNT(DISTINCT customer_city) AS city_count,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM customers) * 100, 2) AS customer_percentage
FROM customers
GROUP BY customer_state
ORDER BY customer_count DESC;


-- =========================================================
-- 8. 订单、支付、评价覆盖情况
-- 目的：确认订单主表与明细、支付、评价数据的匹配覆盖率。
-- =========================================================
SELECT
    COUNT(DISTINCT orders.order_id) AS order_count,
    COUNT(DISTINCT order_items.order_id) AS order_with_item_count,
    COUNT(DISTINCT payments.order_id) AS order_with_payment_count,
    COUNT(DISTINCT reviews.order_id) AS order_with_review_count,
    ROUND(COUNT(DISTINCT order_items.order_id) / COUNT(DISTINCT orders.order_id) * 100, 2) AS item_coverage_percentage,
    ROUND(COUNT(DISTINCT payments.order_id) / COUNT(DISTINCT orders.order_id) * 100, 2) AS payment_coverage_percentage,
    ROUND(COUNT(DISTINCT reviews.order_id) / COUNT(DISTINCT orders.order_id) * 100, 2) AS review_coverage_percentage
FROM orders
LEFT JOIN order_items
    ON orders.order_id = order_items.order_id
LEFT JOIN payments
    ON orders.order_id = payments.order_id
LEFT JOIN reviews
    ON orders.order_id = reviews.order_id;
