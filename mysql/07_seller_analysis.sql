/*
  文件名称：07_seller_analysis.sql
  所属阶段：第二阶段 - SQL 核心分析
  分析主题：卖家经营表现分析
  文件作用：围绕卖家规模、地区分布、销售表现、订单表现、物流履约、评分表现和高风险卖家线索进行分析。
  使用方式：先执行 mysql/00_create_indexes.sql，再在 Navicat 中运行本文件。

  口径说明：
  1. 卖家销售分析以 order_items 作为销售明细事实表。
  2. 商品销售额使用 order_items.price 汇总，不含运费。
  3. 金额字段统一使用 CAST(x AS DECIMAL(18,2)) 显式转换。
  4. 时间字段统一使用 STR_TO_DATE(x, '%Y-%m-%d %H:%i:%s') 显式转换。
  5. 评价数据是订单级评价，若一个订单包含多个卖家，本分析会将该订单评价关联到对应订单明细中的卖家。
*/

-- =========================================================
-- 1. 切换到项目数据库
-- =========================================================
USE olist_analysis;


-- =========================================================
-- 2. 卖家总体指标
-- 业务目的：
-- 从整体层面了解卖家供给规模、实际成交卖家规模、订单规模、销量和销售额效率。
-- =========================================================
SELECT
    COUNT(DISTINCT sellers.seller_id) AS seller_count,
    COUNT(DISTINCT order_items.seller_id) AS active_seller_count,
    COUNT(DISTINCT order_items.order_id) AS order_count,
    COUNT(*) AS sales_quantity,
    ROUND(SUM(CAST(order_items.price AS DECIMAL(18,2))), 2) AS product_sales_amount,
    ROUND(
        COUNT(DISTINCT order_items.order_id)
        / COUNT(DISTINCT order_items.seller_id),
        2
    ) AS avg_orders_per_active_seller,
    ROUND(
        SUM(CAST(order_items.price AS DECIMAL(18,2)))
        / COUNT(DISTINCT order_items.seller_id),
        2
    ) AS avg_sales_amount_per_active_seller
FROM sellers
LEFT JOIN order_items
    ON sellers.seller_id = order_items.seller_id;


-- =========================================================
-- 3. 卖家所在州分布 TOP 10
-- 业务目的：
-- 按卖家所在州观察供给规模、订单规模和销售额，识别主要供给区域。
-- =========================================================
SELECT
    sellers.seller_state,
    COUNT(DISTINCT sellers.seller_id) AS seller_count,
    COUNT(DISTINCT order_items.order_id) AS order_count,
    ROUND(SUM(CAST(order_items.price AS DECIMAL(18,2))), 2) AS product_sales_amount
FROM sellers
LEFT JOIN order_items
    ON sellers.seller_id = order_items.seller_id
GROUP BY sellers.seller_state
ORDER BY product_sales_amount DESC
LIMIT 10;


-- =========================================================
-- 4. 销售额 TOP 20 卖家
-- 业务目的：
-- 找出商品销售额贡献最高的卖家，识别平台核心供给方。
-- =========================================================
SELECT
    order_items.seller_id,
    sellers.seller_state,
    COUNT(DISTINCT order_items.order_id) AS order_count,
    COUNT(*) AS sales_quantity,
    ROUND(SUM(CAST(order_items.price AS DECIMAL(18,2))), 2) AS product_sales_amount,
    ROUND(SUM(CAST(order_items.freight_value AS DECIMAL(18,2))), 2) AS freight_amount,
    ROUND(
        SUM(CAST(order_items.price AS DECIMAL(18,2)))
        / COUNT(DISTINCT order_items.order_id),
        2
    ) AS avg_order_amount
FROM order_items
INNER JOIN sellers
    ON order_items.seller_id = sellers.seller_id
GROUP BY
    order_items.seller_id,
    sellers.seller_state
ORDER BY product_sales_amount DESC
LIMIT 20;


-- =========================================================
-- 5. 订单量 TOP 20 卖家
-- 业务目的：
-- 找出订单覆盖最多的卖家，识别高频成交型卖家。
-- =========================================================
SELECT
    order_items.seller_id,
    sellers.seller_state,
    COUNT(DISTINCT order_items.order_id) AS order_count,
    COUNT(*) AS sales_quantity,
    ROUND(SUM(CAST(order_items.price AS DECIMAL(18,2))), 2) AS product_sales_amount
FROM order_items
INNER JOIN sellers
    ON order_items.seller_id = sellers.seller_id
GROUP BY
    order_items.seller_id,
    sellers.seller_state
ORDER BY order_count DESC, product_sales_amount DESC
LIMIT 20;


-- =========================================================
-- 6. 卖家物流表现
-- 业务目的：
-- 评估各卖家的配送时效和延迟率，识别履约风险较高的卖家。
-- 仅统计 delivered 订单，并过滤订单数大于等于 50 的卖家。
-- =========================================================
SELECT
    seller_logistics.seller_id,
    seller_logistics.order_count,
    seller_logistics.avg_delivery_days,
    seller_logistics.delayed_order_rate
FROM (
    SELECT
        order_items.seller_id,
        COUNT(DISTINCT orders.order_id) AS order_count,
        ROUND(AVG(
            TIMESTAMPDIFF(
                DAY,
                STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
                STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
            )
        ), 2) AS avg_delivery_days,
        ROUND(
            COUNT(DISTINCT CASE
                WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
                     > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
                THEN orders.order_id
            END) / COUNT(DISTINCT orders.order_id) * 100,
            2
        ) AS delayed_order_rate
    FROM order_items
    INNER JOIN orders
        ON order_items.order_id = orders.order_id
    WHERE orders.order_status = 'delivered'
      AND orders.order_purchase_timestamp IS NOT NULL
      AND orders.order_delivered_customer_date IS NOT NULL
      AND orders.order_estimated_delivery_date IS NOT NULL
    GROUP BY order_items.seller_id
    HAVING COUNT(DISTINCT orders.order_id) >= 50
) AS seller_logistics
ORDER BY seller_logistics.delayed_order_rate DESC;


-- =========================================================
-- 7. 卖家评分表现
-- 业务目的：
-- 按卖家统计平均评分和差评率，识别用户满意度较低的卖家。
-- 差评定义：review_score <= 2。过滤订单数大于等于 50 的卖家。
-- =========================================================
SELECT
    seller_reviews.seller_id,
    seller_reviews.order_count,
    seller_reviews.avg_review_score,
    seller_reviews.negative_review_rate
FROM (
    SELECT
        order_items.seller_id,
        COUNT(DISTINCT orders.order_id) AS order_count,
        ROUND(AVG(CAST(reviews.review_score AS DECIMAL(10,2))), 2) AS avg_review_score,
        ROUND(
            COUNT(DISTINCT CASE
                WHEN CAST(reviews.review_score AS UNSIGNED) <= 2
                THEN orders.order_id
            END) / COUNT(DISTINCT orders.order_id) * 100,
            2
        ) AS negative_review_rate
    FROM order_items
    INNER JOIN orders
        ON order_items.order_id = orders.order_id
    INNER JOIN reviews
        ON orders.order_id = reviews.order_id
    WHERE reviews.review_score IS NOT NULL
    GROUP BY order_items.seller_id
    HAVING COUNT(DISTINCT orders.order_id) >= 50
) AS seller_reviews
ORDER BY seller_reviews.avg_review_score ASC;


-- =========================================================
-- 8. 高风险卖家线索
-- 业务目的：
-- 综合物流延迟率和差评率，筛选订单量较大且履约或评价风险较高的卖家，
-- 为后续运营治理、商家分层和服务质量优化提供线索。
-- 筛选规则：订单量 >= 50，且延迟率 >= 20% 或差评率 >= 20%。
-- =========================================================
SELECT
    seller_risk.seller_id,
    seller_risk.order_count,
    seller_risk.delayed_order_rate,
    seller_risk.avg_review_score,
    seller_risk.negative_review_rate
FROM (
    SELECT
        order_items.seller_id,
        COUNT(DISTINCT orders.order_id) AS order_count,
        ROUND(
            COUNT(DISTINCT CASE
                WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
                     > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
                THEN orders.order_id
            END) / COUNT(DISTINCT orders.order_id) * 100,
            2
        ) AS delayed_order_rate,
        ROUND(AVG(CAST(reviews.review_score AS DECIMAL(10,2))), 2) AS avg_review_score,
        ROUND(
            COUNT(DISTINCT CASE
                WHEN CAST(reviews.review_score AS UNSIGNED) <= 2
                THEN orders.order_id
            END) / COUNT(DISTINCT orders.order_id) * 100,
            2
        ) AS negative_review_rate
    FROM order_items
    INNER JOIN orders
        ON order_items.order_id = orders.order_id
    LEFT JOIN reviews
        ON orders.order_id = reviews.order_id
    WHERE orders.order_status = 'delivered'
      AND orders.order_purchase_timestamp IS NOT NULL
      AND orders.order_delivered_customer_date IS NOT NULL
      AND orders.order_estimated_delivery_date IS NOT NULL
    GROUP BY order_items.seller_id
    HAVING COUNT(DISTINCT orders.order_id) >= 50
) AS seller_risk
WHERE seller_risk.delayed_order_rate >= 20
   OR seller_risk.negative_review_rate >= 20
ORDER BY
    seller_risk.delayed_order_rate DESC,
    seller_risk.negative_review_rate DESC;
