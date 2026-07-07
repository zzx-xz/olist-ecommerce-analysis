/*
  文件名称：04_customer_analysis.sql
  所属阶段：第二阶段 - SQL 核心分析
  分析主题：用户分析
  文件作用：围绕用户规模、地区分布、复购、高价值用户和新增购买用户趋势进行分析。
  使用方式：先执行 mysql/00_create_indexes.sql，再在 Navicat 中运行本文件。

  口径说明：
  1. customer_id 是订单层面的客户标识，同一真实用户多次下单可能对应多个 customer_id。
  2. customer_unique_id 更接近真实用户标识，复购分析和用户价值分析优先使用该字段。
  3. GMV 使用 payments.payment_value 汇总，金额字段统一使用 CAST(x AS DECIMAL(18,2))。
  4. 时间字段统一使用 STR_TO_DATE(order_purchase_timestamp, '%Y-%m-%d %H:%i:%s') 显式转换。
*/

-- =========================================================
-- 1. 切换到项目数据库
-- =========================================================
USE olist_analysis;


-- =========================================================
-- 2. 用户总体指标
-- 业务目的：
-- 从整体层面了解客户标识数量、真实用户数量、发生订单的用户规模和平均购买频次。
-- 其中平均每用户订单数用于初步判断平台用户复购水平。
-- =========================================================
SELECT
    COUNT(DISTINCT customers.customer_id) AS customer_id_count,
    COUNT(DISTINCT customers.customer_unique_id) AS customer_unique_id_count,
    COUNT(DISTINCT orders.customer_id) AS order_customer_count,
    COUNT(DISTINCT customers.customer_unique_id) AS purchase_user_count,
    ROUND(
        COUNT(DISTINCT orders.order_id)
        / COUNT(DISTINCT customers.customer_unique_id),
        2
    ) AS avg_orders_per_user
FROM customers
INNER JOIN orders
    ON customers.customer_id = orders.customer_id;


-- =========================================================
-- 3. 用户地区分布 TOP 10 州
-- 业务目的：
-- 按州观察用户数、订单数和 GMV，识别核心消费区域，为区域运营和 Power BI 地图分析提供依据。
-- =========================================================
SELECT
    customers.customer_state,
    COUNT(DISTINCT customers.customer_unique_id) AS user_count,
    COUNT(DISTINCT orders.order_id) AS order_count,
    ROUND(SUM(CAST(payments.payment_value AS DECIMAL(18,2))), 2) AS gmv
FROM customers
INNER JOIN orders
    ON customers.customer_id = orders.customer_id
INNER JOIN payments
    ON orders.order_id = payments.order_id
GROUP BY customers.customer_state
ORDER BY gmv DESC
LIMIT 10;


-- =========================================================
-- 4. 城市用户分布 TOP 10
-- 业务目的：
-- 按城市观察用户数、订单数和 GMV，进一步定位高价值城市市场。
-- =========================================================
SELECT
    customers.customer_city,
    customers.customer_state,
    COUNT(DISTINCT customers.customer_unique_id) AS user_count,
    COUNT(DISTINCT orders.order_id) AS order_count,
    ROUND(SUM(CAST(payments.payment_value AS DECIMAL(18,2))), 2) AS gmv
FROM customers
INNER JOIN orders
    ON customers.customer_id = orders.customer_id
INNER JOIN payments
    ON orders.order_id = payments.order_id
GROUP BY
    customers.customer_city,
    customers.customer_state
ORDER BY gmv DESC
LIMIT 10;


-- =========================================================
-- 5. 用户复购分析
-- 业务目的：
-- 按真实用户 customer_unique_id 统计订单次数，区分仅购买 1 次用户和复购用户，
-- 用于衡量平台用户留存和复购能力。
-- =========================================================
SELECT
    COUNT(*) AS purchase_user_count,
    SUM(CASE WHEN user_order_count = 1 THEN 1 ELSE 0 END) AS one_time_user_count,
    SUM(CASE WHEN user_order_count >= 2 THEN 1 ELSE 0 END) AS repeat_user_count,
    ROUND(
        SUM(CASE WHEN user_order_count >= 2 THEN 1 ELSE 0 END)
        / COUNT(*) * 100,
        2
    ) AS repeat_user_rate
FROM (
    SELECT
        customers.customer_unique_id,
        COUNT(DISTINCT orders.order_id) AS user_order_count
    FROM customers
    INNER JOIN orders
        ON customers.customer_id = orders.customer_id
    GROUP BY customers.customer_unique_id
) AS user_order_summary;


-- =========================================================
-- 6. 用户订单次数分布
-- 业务目的：
-- 将用户按购买次数分层，观察一次性用户和多次购买用户的结构。
-- =========================================================
SELECT
    CASE
        WHEN user_order_count = 1 THEN '1次'
        WHEN user_order_count = 2 THEN '2次'
        WHEN user_order_count = 3 THEN '3次'
        WHEN user_order_count = 4 THEN '4次'
        ELSE '5次及以上'
    END AS order_count_group,
    COUNT(*) AS user_count,
    ROUND(COUNT(*) / (SELECT COUNT(DISTINCT customer_unique_id) FROM customers) * 100, 2) AS user_percentage
FROM (
    SELECT
        customers.customer_unique_id,
        COUNT(DISTINCT orders.order_id) AS user_order_count
    FROM customers
    INNER JOIN orders
        ON customers.customer_id = orders.customer_id
    GROUP BY customers.customer_unique_id
) AS user_order_summary
GROUP BY
    CASE
        WHEN user_order_count = 1 THEN '1次'
        WHEN user_order_count = 2 THEN '2次'
        WHEN user_order_count = 3 THEN '3次'
        WHEN user_order_count = 4 THEN '4次'
        ELSE '5次及以上'
    END
ORDER BY
    CASE order_count_group
        WHEN '1次' THEN 1
        WHEN '2次' THEN 2
        WHEN '3次' THEN 3
        WHEN '4次' THEN 4
        ELSE 5
    END;


-- =========================================================
-- 7. 高价值用户 TOP 20
-- 业务目的：
-- 按真实用户统计 GMV、订单数和平均订单金额，识别贡献最高的核心用户。
-- =========================================================
SELECT
    customers.customer_unique_id,
    COUNT(DISTINCT orders.order_id) AS order_count,
    ROUND(SUM(CAST(payments.payment_value AS DECIMAL(18,2))), 2) AS gmv,
    ROUND(
        SUM(CAST(payments.payment_value AS DECIMAL(18,2)))
        / COUNT(DISTINCT orders.order_id),
        2
    ) AS avg_order_amount
FROM customers
INNER JOIN orders
    ON customers.customer_id = orders.customer_id
INNER JOIN payments
    ON orders.order_id = payments.order_id
GROUP BY customers.customer_unique_id
ORDER BY gmv DESC
LIMIT 20;


-- =========================================================
-- 8. 月度新增购买用户趋势
-- 业务目的：
-- 以用户首次下单月份作为新增购买月份，观察每月新增购买用户规模变化。
-- =========================================================
SELECT
    first_order_month,
    COUNT(*) AS new_purchase_user_count
FROM (
    SELECT
        customers.customer_unique_id,
        DATE_FORMAT(
            MIN(STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s')),
            '%Y-%m'
        ) AS first_order_month
    FROM customers
    INNER JOIN orders
        ON customers.customer_id = orders.customer_id
    WHERE orders.order_purchase_timestamp IS NOT NULL
    GROUP BY customers.customer_unique_id
) AS first_order_summary
GROUP BY first_order_month
ORDER BY first_order_month ASC;
