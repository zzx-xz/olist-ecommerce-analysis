/*
  文件名称：03_sales_analysis.sql
  所属阶段：第二阶段 - SQL 核心分析
  分析主题：销售经营分析
  文件作用：围绕 GMV、订单数、成交用户数、客单价、月度趋势、年度表现、订单状态和运费结构进行经营分析。
  使用方式：先执行 mysql/00_create_indexes.sql，再在 Navicat 中运行本文件。

  口径说明：
  1. GMV 使用 payments.payment_value 汇总，代表订单实际支付金额。
  2. 金额字段统一使用 CAST(x AS DECIMAL(18,2)) 显式转换。
  3. 时间字段统一使用 STR_TO_DATE(order_purchase_timestamp, '%Y-%m-%d %H:%i:%s') 显式转换。
  4. 总体指标中的“客单价”= GMV / 成交用户数。
  5. 总体指标中的“平均订单金额”= GMV / 订单数。
*/

-- =========================================================
-- 1. 切换到项目数据库
-- =========================================================
USE olist_analysis;


-- =========================================================
-- 2. 总体经营指标
-- 业务目的：
-- 从平台整体视角观察销售规模、订单规模、成交用户规模和金额效率，
-- 为后续趋势分析、品类分析和用户分析提供基准值。
-- =========================================================
SELECT
    ROUND(SUM(CAST(payments.payment_value AS DECIMAL(18,2))), 2) AS gmv,
    COUNT(DISTINCT orders.order_id) AS order_count,
    COUNT(DISTINCT customers.customer_unique_id) AS paid_customer_count,
    ROUND(
        SUM(CAST(payments.payment_value AS DECIMAL(18,2)))
        / COUNT(DISTINCT customers.customer_unique_id),
        2
    ) AS customer_unit_price,
    ROUND(
        SUM(CAST(payments.payment_value AS DECIMAL(18,2)))
        / COUNT(DISTINCT orders.order_id),
        2
    ) AS avg_order_amount
FROM orders
INNER JOIN payments
    ON orders.order_id = payments.order_id
INNER JOIN customers
    ON orders.customer_id = customers.customer_id;


-- =========================================================
-- 3. delivered 订单核心指标
-- 业务目的：
-- 排除未完成、取消、不可用等订单状态，只观察最终完成交付的真实成交表现。
-- 该口径更适合用于经营复盘和 Power BI 核心看板。
-- =========================================================
SELECT
    COUNT(DISTINCT orders.order_id) AS delivered_order_count,
    ROUND(SUM(CAST(payments.payment_value AS DECIMAL(18,2))), 2) AS delivered_gmv,
    ROUND(
        SUM(CAST(payments.payment_value AS DECIMAL(18,2)))
        / COUNT(DISTINCT orders.order_id),
        2
    ) AS delivered_avg_order_amount
FROM orders
INNER JOIN payments
    ON orders.order_id = payments.order_id
WHERE orders.order_status = 'delivered';


-- =========================================================
-- 4. 月度销售趋势
-- 业务目的：
-- 按月观察订单数、GMV 和客单价变化，用于识别增长阶段、销售高峰和异常波动。
-- =========================================================
SELECT
    DATE_FORMAT(
        STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
        '%Y-%m'
    ) AS order_month,
    COUNT(DISTINCT orders.order_id) AS order_count,
    ROUND(SUM(CAST(payments.payment_value AS DECIMAL(18,2))), 2) AS gmv,
    ROUND(
        SUM(CAST(payments.payment_value AS DECIMAL(18,2)))
        / COUNT(DISTINCT orders.order_id),
        2
    ) AS avg_order_amount
FROM orders
INNER JOIN payments
    ON orders.order_id = payments.order_id
WHERE orders.order_purchase_timestamp IS NOT NULL
GROUP BY
    DATE_FORMAT(
        STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
        '%Y-%m'
    )
ORDER BY order_month ASC;


-- =========================================================
-- 5. 年度销售表现
-- 业务目的：
-- 按年份汇总订单数、GMV 和客单价，用于观察年度经营规模变化。
-- =========================================================
SELECT
    DATE_FORMAT(
        STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
        '%Y'
    ) AS order_year,
    COUNT(DISTINCT orders.order_id) AS order_count,
    ROUND(SUM(CAST(payments.payment_value AS DECIMAL(18,2))), 2) AS gmv,
    ROUND(
        SUM(CAST(payments.payment_value AS DECIMAL(18,2)))
        / COUNT(DISTINCT orders.order_id),
        2
    ) AS avg_order_amount
FROM orders
INNER JOIN payments
    ON orders.order_id = payments.order_id
WHERE orders.order_purchase_timestamp IS NOT NULL
GROUP BY
    DATE_FORMAT(
        STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
        '%Y'
    )
ORDER BY order_year ASC;


-- =========================================================
-- 6. 订单状态与销售金额分布
-- 业务目的：
-- 识别不同订单状态下的订单规模和支付金额分布，判断取消、不可用等状态对销售口径的影响。
-- =========================================================
SELECT
    orders.order_status,
    COUNT(DISTINCT orders.order_id) AS order_count,
    ROUND(SUM(CAST(payments.payment_value AS DECIMAL(18,2))), 2) AS payment_amount,
    ROUND(
        SUM(CAST(payments.payment_value AS DECIMAL(18,2)))
        / (
            SELECT SUM(CAST(payment_value AS DECIMAL(18,2)))
            FROM payments
        ) * 100,
        2
    ) AS payment_amount_percentage
FROM orders
INNER JOIN payments
    ON orders.order_id = payments.order_id
GROUP BY orders.order_status
ORDER BY payment_amount DESC;


-- =========================================================
-- 7. 运费分析
-- 业务目的：
-- 对比商品金额和运费金额，计算运费占比，用于评估物流成本在订单金额中的结构影响。
-- 说明：
-- 商品金额和运费来自 order_items 表，可能与 payments 表金额存在口径差异。
-- =========================================================
SELECT
    ROUND(SUM(CAST(price AS DECIMAL(18,2))), 2) AS product_amount,
    ROUND(SUM(CAST(freight_value AS DECIMAL(18,2))), 2) AS freight_amount,
    ROUND(
        SUM(CAST(freight_value AS DECIMAL(18,2)))
        / (
            SUM(CAST(price AS DECIMAL(18,2)))
            + SUM(CAST(freight_value AS DECIMAL(18,2)))
        ) * 100,
        2
    ) AS freight_amount_percentage
FROM order_items;


-- =========================================================
-- 8. TOP 销售月份
-- 业务目的：
-- 找出 GMV 最高的月份，为后续分析销售高峰、活动效果和业务增长节点提供线索。
-- =========================================================
SELECT
    DATE_FORMAT(
        STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
        '%Y-%m'
    ) AS order_month,
    COUNT(DISTINCT orders.order_id) AS order_count,
    ROUND(SUM(CAST(payments.payment_value AS DECIMAL(18,2))), 2) AS gmv,
    ROUND(
        SUM(CAST(payments.payment_value AS DECIMAL(18,2)))
        / COUNT(DISTINCT orders.order_id),
        2
    ) AS avg_order_amount
FROM orders
INNER JOIN payments
    ON orders.order_id = payments.order_id
WHERE orders.order_purchase_timestamp IS NOT NULL
GROUP BY
    DATE_FORMAT(
        STR_TO_DATE(orders.order_purchase_timestamp, '%Y-%m-%d %H:%i:%s'),
        '%Y-%m'
    )
ORDER BY gmv DESC
LIMIT 10;
