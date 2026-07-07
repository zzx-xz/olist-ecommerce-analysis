/*
  文件名称：06_logistics_review_analysis.sql
  所属阶段：第二阶段 - SQL 核心分析
  分析主题：物流履约与用户评价分析
  文件作用：围绕配送时效、延迟率、地区物流表现、评分分布，以及物流时效与用户评价之间的关系进行分析。
  使用方式：先执行 mysql/00_create_indexes.sql，再在 Navicat 中运行本文件。

  口径说明：
  1. 物流时效分析仅统计 order_status = 'delivered' 且关键时间字段不为空的订单。
  2. 配送天数 = order_delivered_customer_date - order_purchase_timestamp。
  3. 预计配送天数 = order_estimated_delivery_date - order_purchase_timestamp。
  4. 延迟天数 = order_delivered_customer_date - order_estimated_delivery_date。
  5. 时间字段统一使用 STR_TO_DATE(x, '%Y-%m-%d %H:%i:%s') 显式转换。
  6. 评分字段 review_score 使用 CAST(x AS UNSIGNED) 显式转换。
*/

-- =========================================================
-- 1. 切换到项目数据库
-- =========================================================
USE olist_analysis;


-- =========================================================
-- 2. 物流总体指标
-- 业务目的：
-- 从整体层面评估 delivered 订单的平均配送时效、预计配送时效、提前或延迟情况，
-- 并计算延迟订单数和延迟率。
-- =========================================================
SELECT
    COUNT(DISTINCT orders.order_id) AS delivered_order_count,
    ROUND(AVG(
        TIMESTAMPDIFF(
            DAY,
            STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
            STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
        )
    ), 2) AS avg_delivery_days,
    ROUND(AVG(
        TIMESTAMPDIFF(
            DAY,
            STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
            STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
        )
    ), 2) AS avg_estimated_delivery_days,
    ROUND(AVG(
        TIMESTAMPDIFF(
            DAY,
            STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s'),
            STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
        )
    ), 2) AS avg_delay_days,
    SUM(CASE
        WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
             > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
        THEN 1 ELSE 0
    END) AS delayed_order_count,
    ROUND(
        SUM(CASE
            WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
                 > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
            THEN 1 ELSE 0
        END) / COUNT(DISTINCT orders.order_id) * 100,
        2
    ) AS delayed_order_rate
FROM orders
WHERE orders.order_status = 'delivered'
  AND orders.order_purchase_timestamp IS NOT NULL
  AND orders.order_delivered_customer_date IS NOT NULL
  AND orders.order_estimated_delivery_date IS NOT NULL;


-- =========================================================
-- 3. 按月份统计物流表现
-- 业务目的：
-- 观察不同月份的配送时效和延迟率变化，识别物流履约波动月份。
-- =========================================================
SELECT
    DATE_FORMAT(
        STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
        '%Y-%m'
    ) AS order_month,
    COUNT(DISTINCT orders.order_id) AS delivered_order_count,
    ROUND(AVG(
        TIMESTAMPDIFF(
            DAY,
            STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
            STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
        )
    ), 2) AS avg_delivery_days,
    SUM(CASE
        WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
             > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
        THEN 1 ELSE 0
    END) AS delayed_order_count,
    ROUND(
        SUM(CASE
            WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
                 > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
            THEN 1 ELSE 0
        END) / COUNT(DISTINCT orders.order_id) * 100,
        2
    ) AS delayed_order_rate
FROM orders
WHERE orders.order_status = 'delivered'
  AND orders.order_purchase_timestamp IS NOT NULL
  AND orders.order_delivered_customer_date IS NOT NULL
  AND orders.order_estimated_delivery_date IS NOT NULL
GROUP BY
    DATE_FORMAT(
        STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
        '%Y-%m'
    )
ORDER BY order_month ASC;


-- =========================================================
-- 4. 按州统计物流表现 TOP 10
-- 业务目的：
-- 按客户所在州评估配送时效和延迟率，识别物流履约压力较大的重点区域。
-- =========================================================
SELECT
    customers.customer_state,
    COUNT(DISTINCT orders.order_id) AS delivered_order_count,
    ROUND(AVG(
        TIMESTAMPDIFF(
            DAY,
            STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
            STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
        )
    ), 2) AS avg_delivery_days,
    ROUND(
        SUM(CASE
            WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
                 > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
            THEN 1 ELSE 0
        END) / COUNT(DISTINCT orders.order_id) * 100,
        2
    ) AS delayed_order_rate
FROM orders
INNER JOIN customers
    ON orders.customer_id = customers.customer_id
WHERE orders.order_status = 'delivered'
  AND orders.order_purchase_timestamp IS NOT NULL
  AND orders.order_delivered_customer_date IS NOT NULL
  AND orders.order_estimated_delivery_date IS NOT NULL
GROUP BY customers.customer_state
ORDER BY delivered_order_count DESC
LIMIT 10;


-- =========================================================
-- 5. 评分分布
-- 业务目的：
-- 查看整体用户评价结构，判断好评、中评、差评的基本分布。
-- =========================================================
SELECT
    CAST(reviews.review_score AS UNSIGNED) AS review_score,
    COUNT(*) AS review_count,
    ROUND(COUNT(*) / (SELECT COUNT(*) FROM reviews) * 100, 2) AS review_percentage
FROM reviews
GROUP BY CAST(reviews.review_score AS UNSIGNED)
ORDER BY review_score ASC;


-- =========================================================
-- 6. 物流时效与评分关系
-- 业务目的：
-- 按评分统计平均配送天数和延迟率，用于判断物流时效是否影响用户满意度。
-- =========================================================
SELECT
    CAST(reviews.review_score AS UNSIGNED) AS review_score,
    COUNT(DISTINCT orders.order_id) AS order_count,
    ROUND(AVG(
        TIMESTAMPDIFF(
            DAY,
            STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
            STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
        )
    ), 2) AS avg_delivery_days,
    ROUND(
        SUM(CASE
            WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
                 > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
            THEN 1 ELSE 0
        END) / COUNT(DISTINCT orders.order_id) * 100,
        2
    ) AS delayed_order_rate
FROM orders
INNER JOIN reviews
    ON orders.order_id = reviews.order_id
WHERE orders.order_status = 'delivered'
  AND orders.order_purchase_timestamp IS NOT NULL
  AND orders.order_delivered_customer_date IS NOT NULL
  AND orders.order_estimated_delivery_date IS NOT NULL
  AND reviews.review_score IS NOT NULL
GROUP BY CAST(reviews.review_score AS UNSIGNED)
ORDER BY review_score ASC;


-- =========================================================
-- 7. 是否延迟与评分关系
-- 业务目的：
-- 对比延迟订单和未延迟订单的平均评分与差评率，量化延迟对评价的影响。
-- 差评定义：review_score <= 2。
-- =========================================================
SELECT
    CASE
        WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
             > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
        THEN 'delayed'
        ELSE 'not_delayed'
    END AS delay_status,
    COUNT(DISTINCT orders.order_id) AS order_count,
    ROUND(AVG(CAST(reviews.review_score AS DECIMAL(10,2))), 2) AS avg_review_score,
    ROUND(
        SUM(CASE WHEN CAST(reviews.review_score AS UNSIGNED) <= 2 THEN 1 ELSE 0 END)
        / COUNT(DISTINCT orders.order_id) * 100,
        2
    ) AS negative_review_rate
FROM orders
INNER JOIN reviews
    ON orders.order_id = reviews.order_id
WHERE orders.order_status = 'delivered'
  AND orders.order_purchase_timestamp IS NOT NULL
  AND orders.order_delivered_customer_date IS NOT NULL
  AND orders.order_estimated_delivery_date IS NOT NULL
  AND reviews.review_score IS NOT NULL
GROUP BY
    CASE
        WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
             > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
        THEN 'delayed'
        ELSE 'not_delayed'
    END
ORDER BY delay_status;


-- =========================================================
-- 8. 低评分订单原因线索
-- 业务目的：
-- 聚焦 review_score <= 2 的差评订单，观察其中延迟订单占比、平均配送天数和平均延迟天数，
-- 为后续业务解释“差评是否可能与物流延迟相关”提供线索。
-- =========================================================
SELECT
    COUNT(DISTINCT orders.order_id) AS negative_review_order_count,
    SUM(CASE
        WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
             > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
        THEN 1 ELSE 0
    END) AS delayed_negative_review_order_count,
    ROUND(
        SUM(CASE
            WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
                 > STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s')
            THEN 1 ELSE 0
        END) / COUNT(DISTINCT orders.order_id) * 100,
        2
    ) AS delayed_negative_review_order_rate,
    ROUND(AVG(
        TIMESTAMPDIFF(
            DAY,
            STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
            STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
        )
    ), 2) AS avg_delivery_days,
    ROUND(AVG(
        TIMESTAMPDIFF(
            DAY,
            STR_TO_DATE(orders.order_estimated_delivery_date, '%Y-%m-%d %H:%i:%s'),
            STR_TO_DATE(orders.order_delivered_customer_date, '%Y-%m-%d %H:%i:%s')
        )
    ), 2) AS avg_delay_days
FROM orders
INNER JOIN reviews
    ON orders.order_id = reviews.order_id
WHERE orders.order_status = 'delivered'
  AND orders.order_purchase_timestamp IS NOT NULL
  AND orders.order_delivered_customer_date IS NOT NULL
  AND orders.order_estimated_delivery_date IS NOT NULL
  AND CAST(reviews.review_score AS UNSIGNED) <= 2;
