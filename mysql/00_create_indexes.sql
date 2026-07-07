/*
  文件名称：00_create_indexes.sql
  所属阶段：第一阶段 - 数据库检查
  文件作用：为 Olist 核心关联字段创建索引，提升后续 JOIN、数据检查和业务分析 SQL 的执行效率。
  使用方式：在 Navicat 中连接 MySQL 后，先执行本文件，再运行 01_check_tables.sql 和后续分析 SQL。

  设计说明：
  1. 本脚本使用存储过程判断索引是否已经存在，避免重复创建索引时报错。
  2. 所有索引都是围绕后续分析中最常用的 JOIN 字段创建。
  3. 如果某些字段已经存在主键或唯一索引，本脚本仍会按项目命名规范创建分析索引，便于后续统一检查。
*/

-- =========================================================
-- 1. 切换到项目数据库
-- =========================================================
USE olist_analysis;


-- =========================================================
-- 2. 创建通用索引检查过程
-- 目的：只有当指定索引不存在时，才执行 CREATE INDEX。
-- =========================================================
DROP PROCEDURE IF EXISTS create_index_if_not_exists;

DELIMITER $$

CREATE PROCEDURE create_index_if_not_exists(
    IN p_table_name VARCHAR(64),
    IN p_index_name VARCHAR(64),
    IN p_column_name VARCHAR(64)
)
BEGIN
    DECLARE index_count INT DEFAULT 0;

    SELECT COUNT(*)
    INTO index_count
    FROM information_schema.statistics
    WHERE table_schema = DATABASE()
      AND table_name = p_table_name
      AND index_name = p_index_name;

    IF index_count = 0 THEN
        SET @create_index_sql = CONCAT(
            'CREATE INDEX ',
            p_index_name,
            ' ON ',
            p_table_name,
            '(',
            p_column_name,
            ')'
        );

        PREPARE stmt FROM @create_index_sql;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END IF;
END$$

DELIMITER ;


-- =========================================================
-- 3. orders 表索引
-- 目的：优化订单主表与订单明细、支付、评价、客户表之间的关联查询。
-- =========================================================
CALL create_index_if_not_exists('orders', 'idx_orders_order_id', 'order_id');
CALL create_index_if_not_exists('orders', 'idx_orders_customer_id', 'customer_id');


-- =========================================================
-- 4. order_items 表索引
-- 目的：优化订单明细表与订单、商品、卖家表之间的关联查询。
-- =========================================================
CALL create_index_if_not_exists('order_items', 'idx_order_items_order_id', 'order_id');
CALL create_index_if_not_exists('order_items', 'idx_order_items_product_id', 'product_id');
CALL create_index_if_not_exists('order_items', 'idx_order_items_seller_id', 'seller_id');


-- =========================================================
-- 5. payments 表索引
-- 目的：优化支付表与订单表之间的关联查询。
-- =========================================================
CALL create_index_if_not_exists('payments', 'idx_payments_order_id', 'order_id');


-- =========================================================
-- 6. reviews 表索引
-- 目的：优化评价表与订单表之间的关联查询。
-- =========================================================
CALL create_index_if_not_exists('reviews', 'idx_reviews_order_id', 'order_id');


-- =========================================================
-- 7. customers 表索引
-- 目的：优化客户表与订单表之间的关联查询。
-- =========================================================
CALL create_index_if_not_exists('customers', 'idx_customers_customer_id', 'customer_id');


-- =========================================================
-- 8. products 表索引
-- 目的：优化商品表与订单明细表之间的关联查询。
-- =========================================================
CALL create_index_if_not_exists('products', 'idx_products_product_id', 'product_id');


-- =========================================================
-- 9. sellers 表索引
-- 目的：优化卖家表与订单明细表之间的关联查询。
-- =========================================================
CALL create_index_if_not_exists('sellers', 'idx_sellers_seller_id', 'seller_id');


-- =========================================================
-- 10. 删除临时存储过程
-- 目的：索引创建完成后清理辅助过程，保持数据库对象整洁。
-- =========================================================
DROP PROCEDURE IF EXISTS create_index_if_not_exists;


-- =========================================================
-- 11. 查看索引创建结果
-- 目的：确认核心关联字段的索引已经创建完成。
-- =========================================================
SHOW INDEX FROM orders;
SHOW INDEX FROM order_items;
SHOW INDEX FROM payments;
SHOW INDEX FROM reviews;
SHOW INDEX FROM customers;
SHOW INDEX FROM products;
SHOW INDEX FROM sellers;
