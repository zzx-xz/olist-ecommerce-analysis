# olist-ecommerce-analysis

基于 Olist 巴西电商公开数据的电商经营分析与 Power BI 商业智能看板项目。

## 一、项目简介

本项目基于 Olist Brazilian E-Commerce Public Dataset，围绕巴西电商平台的订单、用户、商品、支付、物流、评价和卖家数据，完成从数据导入、数据库检查、SQL 业务分析、Python 可视化到 Power BI 看板设计的完整数据分析流程。

项目使用 MySQL 存储和分析数据，使用 Python 连接 MySQL 并生成分析图表，最终通过 Power BI 搭建经营分析 Dashboard，用于展示电商业务的销售表现、用户分布、商品品类、物流评价和卖家经营情况。

## 二、项目亮点

- 使用 MySQL 完成数据检查、数据画像和核心业务分析
- 使用 Python 连接 MySQL，并基于 pandas 和 matplotlib 生成分析图表
- 使用 Power BI 搭建 5 页经营分析看板
- 分析内容覆盖销售、用户、商品、物流评价、卖家表现
- 形成可用于项目展示和业务分析复盘的数据分析项目

## 三、技术栈

- MySQL
- Navicat
- Python
- pandas
- SQLAlchemy
- PyMySQL
- matplotlib
- Power BI
- Git

## 四、项目目录结构

```text
olist-ecommerce-analysis/
├── data/
├── docs/
├── images/
├── mysql/
├── powerbi/
├── python/
├── report/
├── README.md
└── .gitignore
```

说明：`data/` 目录用于存放原始 CSV 数据文件。由于原始数据文件较大，未上传至 GitHub，可通过公开数据集自行获取。

## 五、数据来源

数据来源：Olist Brazilian E-Commerce Public Dataset

该数据集来自 Kaggle / Olist 公开数据集，包含巴西电商平台中的订单、客户、商品、支付、评价、卖家、地理位置和商品品类翻译等数据。

## 六、分析模块

1. 经营总览
   - GMV、订单数、成交用户数、客单价、月度销售趋势、地区 GMV Top 10、品类销售 Top 10

2. 用户与地区分析
   - 用户规模、地区销售贡献、城市分布、复购率、高价值用户

3. 商品与品类分析
   - 商品数量、品类销售表现、TOP 商品、品类客单价、品类运费占比

4. 物流与评价分析
   - 配送时效、延迟率、评分分布、物流时效与评分关系、低评分订单线索

5. 卖家经营表现分析
   - 卖家规模、卖家地区分布、销售额 TOP 卖家、订单量 TOP 卖家、卖家履约和评价风险

## 七、Power BI Dashboard 展示

### 1. 经营总览

![经营总览](images/powerbi_01_overview.png)

### 2. 用户与地区分析

![用户与地区分析](images/powerbi_02_customer_region.png)

### 3. 商品与品类分析

![商品与品类分析](images/powerbi_03_product_category.png)

### 4. 物流与评价分析

![物流与评价分析](images/powerbi_04_logistics_review.png)

### 5. 卖家经营表现分析

![卖家经营表现分析](images/powerbi_05_seller_performance.png)

## 八、SQL 分析说明

`mysql/` 文件夹中包含项目的数据库检查、数据画像和核心业务分析 SQL：

```text
mysql/
├── 00_create_indexes.sql
├── 01_check_tables.sql
├── 02_data_profile.sql
├── 03_sales_analysis.sql
├── 04_customer_analysis.sql
├── 05_product_analysis.sql
├── 06_logistics_review_analysis.sql
└── 07_seller_analysis.sql
```

其中：

- `00_create_indexes.sql`：为核心关联字段添加索引，提升 JOIN 查询效率
- `01_check_tables.sql`：检查数据库表结构、表数量、行数和核心关联关系
- `02_data_profile.sql`：生成订单、支付、评价、用户地区等核心数据画像
- `03_sales_analysis.sql`：销售经营分析
- `04_customer_analysis.sql`：用户与地区分析
- `05_product_analysis.sql`：商品与品类分析
- `06_logistics_review_analysis.sql`：物流履约与用户评价分析
- `07_seller_analysis.sql`：卖家经营表现分析

## 九、Python 可视化说明

`python/` 文件夹中包含数据读取和可视化脚本：

```text
python/
├── 01_data_loading.py
└── 02_visualization.py
```

说明：

- `01_data_loading.py`：使用 SQLAlchemy 和 PyMySQL 连接 MySQL，读取后续可视化需要的核心数据集
- `02_visualization.py`：使用 matplotlib 生成销售趋势、地区 GMV、品类销售、物流评分关系和高风险卖家图表

Python 生成的图表保存在 `images/` 文件夹中。

## 十、分析报告

项目分析报告见：[Olist 巴西电商经营分析报告](report/olist_business_analysis_report.md)。

## 十一、核心业务发现

- 平台整体 GMV 约为 1600.89 万，订单数约为 9.94 万，具备较完整的经营分析样本规模。
- delivered 订单占比约 97%，大部分订单最终完成交付，经营总览可重点关注 delivered 订单表现。
- 用户复购率约为 3.12%，平台用户以一次性购买用户为主，用户留存和复购仍有提升空间。
- 销售额高度集中在 SP、RJ、MG 等州，核心消费市场具有明显地域集中性。
- health_beauty、watches_gifts、bed_bath_table 是核心销售品类，对平台销售额贡献较高。
- 物流延迟与低评分存在明显关系，低评分订单通常平均配送时间更长、延迟率更高。
- 卖家销售额和订单量存在明显集中，部分卖家存在较高差评率或延迟风险，可作为后续商家治理重点。

## 十二、项目价值

本项目展示了从数据准备到业务分析交付的完整流程，覆盖：

- SQL 数据检查与业务分析能力
- Python 数据读取、处理和可视化能力
- Power BI 数据建模与 Dashboard 搭建能力
- 电商业务指标理解和分析表达能力
- 数据分析项目组织、业务表达和结果交付能力

## 十三、后续优化方向

- 增加更完整的数据字典
- 优化 Power BI 视觉样式
- 增加订单明细层级钻取
- 增加用户分层分析
- 增加卖家风险分层规则

本项目用于展示数据分析、BI 可视化和业务分析交付能力。
