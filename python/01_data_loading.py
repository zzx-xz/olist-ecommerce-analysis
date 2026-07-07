# -*- coding: utf-8 -*-
"""
文件名称：01_data_loading.py
所属阶段：第三阶段 - Python 数据分析与可视化
文件作用：
1. 使用 Python 连接 MySQL 数据库 olist_analysis
2. 读取后续可视化需要的核心数据
3. 完成字段类型检查和基础数据预览

运行前准备：
1. 根据本机 MySQL 配置修改下方数据库连接参数
2. 将 DB_PASSWORD 修改为你的 MySQL 密码
3. 如缺少依赖，请先安装：pip install pandas sqlalchemy pymysql
"""

from urllib.parse import quote_plus

import pandas as pd
from sqlalchemy import create_engine


# =========================================================
# 1. 数据库连接参数
# 说明：请根据你本机 MySQL 配置修改。不要把真实密码提交到 GitHub。
# =========================================================
DB_HOST = "localhost"
DB_PORT = 3306
DB_USER = "root"
DB_PASSWORD = "1234"
DB_NAME = "olist_analysis"
DB_CHARSET = "utf8mb4"


# =========================================================
# 2. 创建数据库连接
# 说明：使用 quote_plus 处理密码中的特殊字符，避免连接字符串解析失败。
# =========================================================
def create_mysql_engine():
    """创建 MySQL 数据库连接引擎。"""
    encoded_password = quote_plus(DB_PASSWORD)

    connection_url = (
        f"mysql+pymysql://{DB_USER}:{encoded_password}"
        f"@{DB_HOST}:{DB_PORT}/{DB_NAME}?charset={DB_CHARSET}"
    )

    return create_engine(connection_url)


# =========================================================
# 3. SQL 查询语句
# 说明：所有金额和时间字段在 SQL 中显式转换，避免 varchar 类型影响分析结果。
# =========================================================
SQL_QUERIES = {
    "monthly_sales": """
        SELECT
            DATE_FORMAT(
                STR_TO_DATE(orders.order_purchase_timestamp, '%%Y-%%m-%%d %%H:%%i:%%s'),
                '%%Y-%%m'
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
                STR_TO_DATE(orders.order_purchase_timestamp, '%%Y-%%m-%%d %%H:%%i:%%s'),
                '%%Y-%%m'
            )
        ORDER BY order_month ASC;
    """,

    "state_sales": """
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
        ORDER BY gmv DESC;
    """,

    "category_sales_top": """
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
        LIMIT 20;
    """,

    "logistics_review": """
        SELECT
            CAST(reviews.review_score AS UNSIGNED) AS review_score,
            COUNT(DISTINCT orders.order_id) AS order_count,
            ROUND(AVG(
                TIMESTAMPDIFF(
                    DAY,
                    STR_TO_DATE(orders.order_purchase_timestamp, '%%Y-%%m-%%d %%H:%%i:%%s'),
                    STR_TO_DATE(orders.order_delivered_customer_date, '%%Y-%%m-%%d %%H:%%i:%%s')
                )
            ), 2) AS avg_delivery_days,
            ROUND(
                COUNT(DISTINCT CASE
                    WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%%Y-%%m-%%d %%H:%%i:%%s')
                         > STR_TO_DATE(orders.order_estimated_delivery_date, '%%Y-%%m-%%d %%H:%%i:%%s')
                    THEN orders.order_id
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
    """,

    "seller_risk": """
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
                        WHEN STR_TO_DATE(orders.order_delivered_customer_date, '%%Y-%%m-%%d %%H:%%i:%%s')
                             > STR_TO_DATE(orders.order_estimated_delivery_date, '%%Y-%%m-%%d %%H:%%i:%%s')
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
    """,
}


# =========================================================
# 4. 读取数据
# 说明：使用 pandas.read_sql 读取 SQL 查询结果，并统一保存到字典中。
# =========================================================
def load_core_datasets(engine):
    """读取后续可视化需要的核心数据集。"""
    datasets = {}

    for dataset_name, sql_query in SQL_QUERIES.items():
        print(f"\n正在读取数据集：{dataset_name}")
        datasets[dataset_name] = pd.read_sql(sql_query, engine)
        print(f"读取完成：{dataset_name}，数据量：{datasets[dataset_name].shape}")

    return datasets


# =========================================================
# 5. 数据预览与字段类型检查
# 说明：本阶段不画图，只检查字段类型、缺失值和前 5 行数据。
# =========================================================
def preview_datasets(datasets):
    """输出每个数据集的字段类型、缺失值和数据预览。"""
    for dataset_name, df in datasets.items():
        print("\n" + "=" * 80)
        print(f"数据集名称：{dataset_name}")
        print(f"数据集形状：{df.shape[0]} 行，{df.shape[1]} 列")

        print("\n字段类型：")
        print(df.dtypes)

        print("\n缺失值统计：")
        print(df.isna().sum())

        print("\n前 5 行预览：")
        print(df.head())


# =========================================================
# 6. 主程序入口
# 说明：运行本文件时，会连接数据库、读取核心数据并输出基础检查结果。
# =========================================================
def main():
    """主程序：连接数据库并读取核心分析数据。"""
    if DB_PASSWORD == "请在这里填写你的MySQL密码":
        raise ValueError("请先在代码顶部填写你的 MySQL 密码，再运行本脚本。")

    engine = create_mysql_engine()

    try:
        datasets = load_core_datasets(engine)
        preview_datasets(datasets)
        print("\n所有核心数据读取完成，字段类型和基础预览已输出。")
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
