/*
  文件名称：05_product_analysis.sql
  所属阶段：第二阶段 - SQL 核心分析
  分析主题：商品与品类分析
  文件作用：围绕商品规模、品类销售表现、商品销售额、商品销量、品类客单价和品类运费占比进行分析。
  使用方式：先执行 mysql/00_create_indexes.sql，再在 Navicat 中运行本文件。

  口径说明：
  1. 商品与品类销售分析以 order_items 作为销售明细事实表。
  2. 商品销售额使用 order_items.price 汇总，不含运费。
  3. 总金额 = 商品销售额 + 运费金额。
  4. 金额字段统一使用 CAST(x AS DECIMAL(18,2)) 显式转换。
  5. 品类名称优先使用 category_translation.product_category_name_english；如果没有英文翻译，则使用 products.product_category_name。
*/

-- =========================================================
-- 1. 切换到项目数据库
-- =========================================================
USE olist_analysis;


-- =========================================================
-- 2. 商品总体指标
-- 业务目的：
-- 从商品供给侧了解商品总量、品类覆盖范围，以及实际产生购买行为的商品和品类规模。
-- =========================================================
SELECT
    COUNT(DISTINCT products.product_id) AS product_count,
    COUNT(DISTINCT CASE
        WHEN products.product_category_name IS NOT NULL
             AND products.product_category_name <> ''
        THEN products.product_id
    END) AS product_with_category_count,
    COUNT(DISTINCT products.product_category_name) AS category_count,
    COUNT(DISTINCT order_items.product_id) AS purchased_product_count,
    COUNT(DISTINCT CASE
        WHEN order_items.product_id IS NOT NULL
        THEN products.product_category_name
    END) AS purchased_category_count
FROM products
LEFT JOIN order_items
    ON products.product_id = order_items.product_id;


-- =========================================================
-- 3. 品类销售表现 TOP 10
-- 业务目的：
-- 识别销售额贡献最高的核心品类，观察订单数、销量、商品销售额、运费和总金额表现。
-- =========================================================
SELECT
    COALESCE(
        category_translation.product_category_name_english,
        products.product_category_name,
        'unknown'
    ) AS category_name,
    COUNT(DISTINCT order_items.order_id) AS order_count,
    COUNT(*) AS sales_quantity,
    ROUND(SUM(CAST(order_items.price AS DECIMAL(18,2))), 2) AS product_sales_amount,
    ROUND(SUM(CAST(order_items.freight_value AS DECIMAL(18,2))), 2) AS freight_amount,
    ROUND(
        SUM(CAST(order_items.price AS DECIMAL(18,2)))
        + SUM(CAST(order_items.freight_value AS DECIMAL(18,2))),
        2
    ) AS total_amount
FROM order_items
INNER JOIN products
    ON order_items.product_id = products.product_id
LEFT JOIN category_translation
    ON products.product_category_name = category_translation.product_category_name
GROUP BY
    COALESCE(
        category_translation.product_category_name_english,
        products.product_category_name,
        'unknown'
    )
ORDER BY product_sales_amount DESC
LIMIT 10;


-- =========================================================
-- 4. 品类订单量 TOP 10
-- 业务目的：
-- 识别订单覆盖最广、销售频次最高的品类，用于和销售额 TOP 品类进行对比。
-- =========================================================
SELECT
    COALESCE(
        category_translation.product_category_name_english,
        products.product_category_name,
        'unknown'
    ) AS category_name,
    COUNT(DISTINCT order_items.order_id) AS order_count,
    COUNT(*) AS sales_quantity,
    ROUND(SUM(CAST(order_items.price AS DECIMAL(18,2))), 2) AS product_sales_amount
FROM order_items
INNER JOIN products
    ON order_items.product_id = products.product_id
LEFT JOIN category_translation
    ON products.product_category_name = category_translation.product_category_name
GROUP BY
    COALESCE(
        category_translation.product_category_name_english,
        products.product_category_name,
        'unknown'
    )
ORDER BY order_count DESC, sales_quantity DESC
LIMIT 10;


-- =========================================================
-- 5. 商品销售额 TOP 20
-- 业务目的：
-- 找出商品销售额贡献最高的单品，辅助识别核心爆款和高价值商品。
-- =========================================================
SELECT
    order_items.product_id,
    COUNT(*) AS sales_quantity,
    COUNT(DISTINCT order_items.order_id) AS order_count,
    ROUND(SUM(CAST(order_items.price AS DECIMAL(18,2))), 2) AS product_sales_amount,
    ROUND(AVG(CAST(order_items.price AS DECIMAL(18,2))), 2) AS avg_price
FROM order_items
GROUP BY order_items.product_id
ORDER BY product_sales_amount DESC
LIMIT 20;


-- =========================================================
-- 6. 商品销量 TOP 20
-- 业务目的：
-- 找出销售件数最高的单品，辅助识别高频销售商品和平台流量型商品。
-- =========================================================
SELECT
    order_items.product_id,
    COUNT(*) AS sales_quantity,
    COUNT(DISTINCT order_items.order_id) AS order_count,
    ROUND(SUM(CAST(order_items.price AS DECIMAL(18,2))), 2) AS product_sales_amount,
    ROUND(AVG(CAST(order_items.price AS DECIMAL(18,2))), 2) AS avg_price
FROM order_items
GROUP BY order_items.product_id
ORDER BY sales_quantity DESC, product_sales_amount DESC
LIMIT 20;


-- =========================================================
-- 7. 品类平均客单价分析
-- 业务目的：
-- 对比不同品类的平均订单商品金额，识别高客单价品类。
-- 仅保留订单数大于等于 50 的品类，降低小样本波动影响。
-- =========================================================
SELECT
    COALESCE(
        category_translation.product_category_name_english,
        products.product_category_name,
        'unknown'
    ) AS category_name,
    COUNT(DISTINCT order_items.order_id) AS order_count,
    COUNT(*) AS sales_quantity,
    ROUND(SUM(CAST(order_items.price AS DECIMAL(18,2))), 2) AS product_sales_amount,
    ROUND(
        SUM(CAST(order_items.price AS DECIMAL(18,2)))
        / COUNT(DISTINCT order_items.order_id),
        2
    ) AS avg_order_product_amount
FROM order_items
INNER JOIN products
    ON order_items.product_id = products.product_id
LEFT JOIN category_translation
    ON products.product_category_name = category_translation.product_category_name
GROUP BY
    COALESCE(
        category_translation.product_category_name_english,
        products.product_category_name,
        'unknown'
    )
HAVING COUNT(DISTINCT order_items.order_id) >= 50
ORDER BY avg_order_product_amount DESC;


-- =========================================================
-- 8. 品类运费占比分析
-- 业务目的：
-- 衡量不同品类中运费金额相对总金额的占比，识别物流成本压力较高的品类。
-- 仅保留订单数大于等于 50 的品类，降低小样本波动影响。
-- =========================================================
SELECT
    COALESCE(
        category_translation.product_category_name_english,
        products.product_category_name,
        'unknown'
    ) AS category_name,
    COUNT(DISTINCT order_items.order_id) AS order_count,
    ROUND(SUM(CAST(order_items.price AS DECIMAL(18,2))), 2) AS product_sales_amount,
    ROUND(SUM(CAST(order_items.freight_value AS DECIMAL(18,2))), 2) AS freight_amount,
    ROUND(
        SUM(CAST(order_items.freight_value AS DECIMAL(18,2)))
        / (
            SUM(CAST(order_items.price AS DECIMAL(18,2)))
            + SUM(CAST(order_items.freight_value AS DECIMAL(18,2)))
        ) * 100,
        2
    ) AS freight_amount_percentage
FROM order_items
INNER JOIN products
    ON order_items.product_id = products.product_id
LEFT JOIN category_translation
    ON products.product_category_name = category_translation.product_category_name
GROUP BY
    COALESCE(
        category_translation.product_category_name_english,
        products.product_category_name,
        'unknown'
    )
HAVING COUNT(DISTINCT order_items.order_id) >= 50
ORDER BY freight_amount_percentage DESC;
