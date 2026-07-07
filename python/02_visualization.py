# -*- coding: utf-8 -*-
"""
文件名称：02_visualization.py
所属阶段：第三阶段 - Python 数据分析与可视化
文件作用：
1. 复用 01_data_loading.py 的数据库连接和 SQL 查询逻辑
2. 读取核心分析数据集
3. 使用 matplotlib 生成业务分析图表
4. 将图片保存到 images/ 文件夹

运行前准备：
1. 确认 python/01_data_loading.py 已经可以正常连接数据库并读取数据
2. 如缺少依赖，请先安装：pip install pandas sqlalchemy pymysql matplotlib
"""

from pathlib import Path
import importlib.util

import matplotlib.pyplot as plt
import pandas as pd


# =========================================================
# 1. 项目路径配置
# 说明：自动定位项目根目录，保证从不同工作目录运行脚本时也能正确保存图片。
# =========================================================
CURRENT_FILE = Path(__file__).resolve()
PROJECT_ROOT = CURRENT_FILE.parents[1]
PYTHON_DIR = PROJECT_ROOT / "python"
IMAGES_DIR = PROJECT_ROOT / "images"
DATA_LOADING_FILE = PYTHON_DIR / "01_data_loading.py"


# =========================================================
# 2. matplotlib 全局配置
# 说明：图表标题和坐标轴使用英文，避免中文字体乱码。
# =========================================================
plt.rcParams["figure.figsize"] = (12, 6)
plt.rcParams["axes.unicode_minus"] = False
plt.rcParams["font.size"] = 10


# =========================================================
# 3. 加载 01_data_loading.py
# 说明：文件名以数字开头，不能直接 import，因此使用 importlib 动态加载。
# =========================================================
def load_data_loading_module():
    """动态加载 01_data_loading.py 模块。"""
    spec = importlib.util.spec_from_file_location("data_loading", DATA_LOADING_FILE)
    data_loading = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(data_loading)
    return data_loading


# =========================================================
# 4. 保存图片工具函数
# 说明：统一图片保存格式，避免重复代码。
# =========================================================
def save_figure(file_name):
    """保存当前图表到 images 目录，并输出保存路径。"""
    IMAGES_DIR.mkdir(parents=True, exist_ok=True)
    output_path = IMAGES_DIR / file_name
    plt.tight_layout()
    plt.savefig(output_path, dpi=150, bbox_inches="tight")
    plt.close()
    print(f"图片已保存：{output_path}")


# =========================================================
# 5. 图1：月度 GMV 趋势折线图
# 业务目的：观察平台销售额随月份变化的趋势。
# =========================================================
def plot_monthly_gmv_trend(monthly_sales):
    """绘制月度 GMV 趋势折线图。"""
    df = monthly_sales.copy()
    df["order_month"] = df["order_month"].astype(str)
    # 为避免首尾不完整月份影响趋势判断，月度趋势图仅展示 2017-01 至 2018-08 的完整月份。
    df = df[(df["order_month"] >= "2017-01") & (df["order_month"] <= "2018-08")]

    plt.figure()
    plt.plot(df["order_month"], df["gmv"], marker="o", linewidth=2)
    plt.title("Monthly GMV Trend")
    plt.xlabel("Order Month")
    plt.ylabel("GMV")
    plt.xticks(rotation=45)
    plt.grid(axis="y", alpha=0.3)
    save_figure("monthly_gmv_trend.png")


# =========================================================
# 6. 图2：月度订单数趋势图
# 业务目的：观察平台订单量随月份变化的趋势。
# =========================================================
def plot_monthly_order_trend(monthly_sales):
    """绘制月度订单数趋势图。"""
    df = monthly_sales.copy()
    df["order_month"] = df["order_month"].astype(str)
    # 为避免首尾不完整月份影响趋势判断，月度趋势图仅展示 2017-01 至 2018-08 的完整月份。
    df = df[(df["order_month"] >= "2017-01") & (df["order_month"] <= "2018-08")]

    plt.figure()
    plt.plot(df["order_month"], df["order_count"], marker="o", color="#2f7ed8", linewidth=2)
    plt.title("Monthly Order Trend")
    plt.xlabel("Order Month")
    plt.ylabel("Order Count")
    plt.xticks(rotation=45)
    plt.grid(axis="y", alpha=0.3)
    save_figure("monthly_order_trend.png")


# =========================================================
# 7. 图3：TOP10 州 GMV 柱状图
# 业务目的：识别 GMV 贡献最高的客户州。
# =========================================================
def plot_top_state_gmv(state_sales):
    """绘制 TOP10 州 GMV 柱状图。"""
    df = state_sales.sort_values("gmv", ascending=False).head(10).copy()

    plt.figure()
    plt.bar(df["customer_state"], df["gmv"], color="#4c78a8")
    plt.title("Top 10 States by GMV")
    plt.xlabel("Customer State")
    plt.ylabel("GMV")
    plt.grid(axis="y", alpha=0.3)
    save_figure("top_state_gmv.png")


# =========================================================
# 8. 图4：TOP10 品类销售额柱状图
# 业务目的：识别商品销售额最高的核心品类。
# =========================================================
def plot_top_category_sales(category_sales_top):
    """绘制 TOP10 品类销售额柱状图。"""
    df = category_sales_top.sort_values("product_sales_amount", ascending=False).head(10).copy()
    df = df.sort_values("product_sales_amount", ascending=True)

    plt.figure(figsize=(12, 7))
    plt.barh(df["category_name"], df["product_sales_amount"], color="#59a14f")
    plt.title("Top 10 Categories by Product Sales")
    plt.xlabel("Product Sales Amount")
    plt.ylabel("Category")
    plt.grid(axis="x", alpha=0.3)
    save_figure("top_category_sales.png")


# =========================================================
# 9. 图5：评分与平均配送天数关系图
# 业务目的：观察评分变化与平均配送时长之间的关系。
# =========================================================
def plot_review_delivery_days(logistics_review):
    """绘制评分与平均配送天数关系图。"""
    df = logistics_review.sort_values("review_score").copy()

    plt.figure()
    plt.plot(df["review_score"], df["avg_delivery_days"], marker="o", color="#f28e2b", linewidth=2)
    plt.title("Review Score vs Average Delivery Days")
    plt.xlabel("Review Score")
    plt.ylabel("Average Delivery Days")
    plt.xticks(df["review_score"])
    plt.grid(axis="y", alpha=0.3)
    save_figure("review_delivery_days.png")


# =========================================================
# 10. 图6：评分与延迟率关系图
# 业务目的：观察评分变化与物流延迟率之间的关系。
# =========================================================
def plot_review_delay_rate(logistics_review):
    """绘制评分与延迟率关系图。"""
    df = logistics_review.sort_values("review_score").copy()

    plt.figure()
    plt.plot(df["review_score"], df["delayed_order_rate"], marker="o", color="#e15759", linewidth=2)
    plt.title("Review Score vs Delay Rate")
    plt.xlabel("Review Score")
    plt.ylabel("Delay Rate (%)")
    plt.xticks(df["review_score"])
    plt.grid(axis="y", alpha=0.3)
    save_figure("review_delay_rate.png")


# =========================================================
# 11. 图7：高风险卖家差评率 TOP10 柱状图
# 业务目的：识别差评率较高的高风险卖家。
# =========================================================
def plot_high_risk_seller_negative_rate(seller_risk):
    """绘制高风险卖家差评率 TOP10 柱状图。"""
    df = seller_risk.sort_values("negative_review_rate", ascending=False).head(10).copy()
    df["seller_id_short"] = df["seller_id"].astype(str).str.slice(0, 8)

    plt.figure(figsize=(12, 6))
    plt.bar(df["seller_id_short"], df["negative_review_rate"], color="#b07aa1")
    plt.title("Top 10 High-Risk Sellers by Negative Review Rate")
    plt.xlabel("Seller ID")
    plt.ylabel("Negative Review Rate (%)")
    plt.xticks(rotation=45)
    plt.grid(axis="y", alpha=0.3)
    save_figure("high_risk_seller_negative_rate.png")


# =========================================================
# 12. 主程序入口
# 说明：读取核心数据集并逐张生成图片。
# =========================================================
def main():
    """主程序：读取数据并生成可视化图片。"""
    data_loading = load_data_loading_module()
    engine = data_loading.create_mysql_engine()

    try:
        datasets = data_loading.load_core_datasets(engine)

        # 显式转换数值字段，确保绘图时类型稳定。
        numeric_columns = {
            "monthly_sales": ["order_count", "gmv", "avg_order_amount"],
            "state_sales": ["user_count", "order_count", "gmv"],
            "category_sales_top": [
                "order_count",
                "sales_quantity",
                "product_sales_amount",
                "freight_amount",
                "total_amount",
            ],
            "logistics_review": ["review_score", "order_count", "avg_delivery_days", "delayed_order_rate"],
            "seller_risk": ["order_count", "delayed_order_rate", "avg_review_score", "negative_review_rate"],
        }

        for dataset_name, columns in numeric_columns.items():
            for column in columns:
                datasets[dataset_name][column] = pd.to_numeric(datasets[dataset_name][column], errors="coerce")

        plot_monthly_gmv_trend(datasets["monthly_sales"])
        plot_monthly_order_trend(datasets["monthly_sales"])
        plot_top_state_gmv(datasets["state_sales"])
        plot_top_category_sales(datasets["category_sales_top"])
        plot_review_delivery_days(datasets["logistics_review"])
        plot_review_delay_rate(datasets["logistics_review"])
        plot_high_risk_seller_negative_rate(datasets["seller_risk"])

        print("\n全部图片生成完成。")
    finally:
        engine.dispose()


if __name__ == "__main__":
    main()
