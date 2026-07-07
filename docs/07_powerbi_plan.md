# Power BI 看板设计规划

## 1. 阶段目标

本阶段目标是基于 Olist 巴西电商数据，设计一个适合秋招项目展示的经营分析 Power BI 看板。

看板重点围绕以下业务问题展开：

- 平台整体销售表现如何？
- 销售额和订单量随时间如何变化？
- 哪些地区贡献了主要用户和销售额？
- 哪些商品品类和卖家贡献最高？
- 物流履约是否影响用户评分？
- 是否存在需要重点关注的高风险卖家？

本阶段暂不编写 README，不做项目包装，只完成 Power BI 数据模型与仪表板规划。

## 2. 核心口径说明

Power BI 看板需要区分两个销售金额口径：

| 指标 | 来源 | 使用场景 |
| --- | --- | --- |
| GMV | `payments[payment_value]` | 经营总览、支付方式分析 |
| Product Sales Amount | `order_items[price]` | 商品、品类、卖家分析 |

重要说明：

- 经营总览和支付分析使用 `payments[payment_value]` 计算 GMV。
- 商品、品类、卖家分析使用 `order_items[price]` 计算 Product Sales Amount。
- 不要在商品、品类、卖家页面强行使用 `payments` 的 GMV，避免支付表一对多和订单明细粒度不同导致口径混乱。
- `Order Count` 保留为订单主表口径。
- `Item Order Count` 用于商品、品类、卖家页面，避免商品明细分析中误用订单主表口径。

## 3. 数据模型建议

建议采用轻量星型模型，降低 Power BI 中多表关联和 DAX 计算复杂度。

核心思路：

- `orders` 作为订单维度和订单状态、时间、物流字段的主要承载表。
- `payments` 作为支付事实表，用于 GMV 和支付方式分析。
- `order_items` 作为订单明细事实表，用于商品、品类、卖家、运费分析。
- `reviews` 作为评价事实表，用于评分和差评分析。
- `customers`、`products`、`sellers`、`category_translation` 作为维度或辅助维度表。
- 不再单独设计复杂的 `Fact_Logistics`。物流分析通过 `orders` + `reviews` + `customers` 实现。

建议在 Power BI 中导入 MySQL 数据后，使用 Power Query 做基础字段类型转换：

- 金额字段转换为 Decimal Number。
- 时间字段转换为 Date/DateTime。
- 评分字段转换为 Whole Number。
- 品类名称优先使用英文翻译字段。

## 4. 建议事实表

### 4.1 Fact_OrderItems

来源表：

- `order_items`
- 关联 `orders`
- 关联 `products`
- 关联 `category_translation`
- 关联 `sellers`

用途：

- 商品销售额分析
- 品类销售分析
- 卖家销售分析
- 运费分析

核心字段：

| 字段 | 说明 |
| --- | --- |
| order_id | 订单 ID |
| order_item_id | 订单商品明细序号 |
| product_id | 商品 ID |
| seller_id | 卖家 ID |
| price | 商品金额 |
| freight_value | 运费金额 |

### 4.2 Fact_Payments

来源表：

- `payments`
- 关联 `orders`

用途：

- GMV 分析
- 支付方式分析
- 平均订单金额分析

核心字段：

| 字段 | 说明 |
| --- | --- |
| order_id | 订单 ID |
| payment_type | 支付方式 |
| payment_installments | 分期数 |
| payment_value | 支付金额 |

### 4.3 Fact_Reviews

来源表：

- `reviews`
- 关联 `orders`

用途：

- 评分分布分析
- 差评率分析
- 物流时效与评分关系分析

核心字段：

| 字段 | 说明 |
| --- | --- |
| review_id | 评价 ID |
| order_id | 订单 ID |
| review_score | 评分 |
| review_creation_date | 评价创建时间 |
| review_answer_timestamp | 评价回复时间 |

## 5. 建议维度表与分析表

### 5.1 Dim_Orders / orders_analysis

来源表：

- `orders`

用途：

- 订单状态筛选
- 订单时间分析
- 物流履约分析
- 与支付、评价、订单明细建立关联

核心字段：

| 字段 | 说明 |
| --- | --- |
| order_id | 订单 ID |
| customer_id | 客户 ID |
| order_status | 订单状态 |
| order_purchase_date | 下单日期 |
| order_purchase_month | 下单月份 |
| order_purchase_year | 下单年份 |
| delivery_days | 配送天数 |
| estimated_delivery_days | 预计配送天数 |
| delay_days | 延迟天数 |
| is_delayed | 是否延迟 |

说明：

- 不单独创建复杂的 `Fact_Logistics`。
- 物流字段先放在 `orders` 或整理后的 `Dim_Orders / orders_analysis` 中。
- 物流分析通过 `orders` 与 `reviews`、`customers` 的关系完成。

### 5.2 Dim_Customers

来源表：

- `customers`

用途：

- 用户规模分析
- 用户地区分析
- 复购分析
- 地区物流分析

核心字段：

| 字段 | 说明 |
| --- | --- |
| customer_id | 客户 ID |
| customer_unique_id | 真实用户 ID |
| customer_city | 客户城市 |
| customer_state | 客户州 |

### 5.3 Dim_Products

来源表：

- `products`
- `category_translation`

用途：

- 商品分析
- 品类分析

核心字段：

| 字段 | 说明 |
| --- | --- |
| product_id | 商品 ID |
| product_category_name | 原始品类 |
| product_category_name_english | 英文品类 |
| category_name | 展示用品类名称 |
| product_photos_qty | 商品图片数量 |
| product_weight_g | 商品重量 |

`category_name` 建议使用以下逻辑：

```DAX
Category Name =
COALESCE(
    products[product_category_name_english],
    products[product_category_name],
    "unknown"
)
```

如果未在 Power Query 中合并 `category_translation` 到 `products`，也可以保留两表关系后再使用英文品类字段做展示。

### 5.4 Dim_Sellers

来源表：

- `sellers`

用途：

- 卖家销售分析
- 卖家地区分布
- 卖家风险分析

核心字段：

| 字段 | 说明 |
| --- | --- |
| seller_id | 卖家 ID |
| seller_city | 卖家城市 |
| seller_state | 卖家州 |

### 5.5 Dim_Date

来源：

- Power BI 使用 DAX 创建日期表，或直接使用 `orders[order_purchase_date]`。

用途：

- 月度趋势
- 年度趋势
- 时间筛选器

建议字段：

| 字段 | 说明 |
| --- | --- |
| Date | 日期 |
| Year | 年 |
| Month | 月 |
| YearMonth | 年月 |
| Quarter | 季度 |

示例 DAX：

```DAX
Dim_Date =
ADDCOLUMNS(
    CALENDAR(DATE(2016, 1, 1), DATE(2018, 12, 31)),
    "Year", YEAR([Date]),
    "Month", MONTH([Date]),
    "YearMonth", FORMAT([Date], "YYYY-MM"),
    "Quarter", "Q" & FORMAT([Date], "Q")
)
```

## 6. 建议表关系

如果在 Power BI 中直接使用导入表名，建议关系如下：

| 主表 | 主字段 | 从表 | 从字段 | 关系 |
| --- | --- | --- | --- | --- |
| `customers` | `customer_id` | `orders` | `customer_id` | 1 对多 |
| `orders` | `order_id` | `payments` | `order_id` | 1 对多 |
| `orders` | `order_id` | `order_items` | `order_id` | 1 对多 |
| `orders` | `order_id` | `reviews` | `order_id` | 1 对多 |
| `products` | `product_id` | `order_items` | `product_id` | 1 对多 |
| `sellers` | `seller_id` | `order_items` | `seller_id` | 1 对多 |
| `category_translation` | `product_category_name` | `products` | `product_category_name` | 1 对多 |
| `Dim_Date` | `Date` | `orders` | `order_purchase_date` | 1 对多 |

建模注意：

- `payments` 表中一个订单可能存在多条支付记录，因此 `orders` 到 `payments` 是 1 对多。
- `order_items` 表中一个订单可能存在多条商品明细，因此 `orders` 到 `order_items` 是 1 对多。
- 商品、品类、卖家页面优先使用 `order_items` 相关指标。
- 物流分析不使用独立 `Fact_Logistics`，直接使用 `orders` 中的物流计算字段。
- Power BI 中避免直接让多个事实表互相关联，优先通过 `orders`、`customers`、`products`、`sellers` 等维度表过滤。

## 7. 建议核心 DAX 指标

### 7.1 经营总览与支付指标

```DAX
GMV = SUM(payments[payment_value])
```

```DAX
Order Count = DISTINCTCOUNT(orders[order_id])
```

```DAX
Paid Customer Count = DISTINCTCOUNT(customers[customer_unique_id])
```

```DAX
Average Order Amount = DIVIDE([GMV], [Order Count])
```

```DAX
Customer Unit Price = DIVIDE([GMV], [Paid Customer Count])
```

```DAX
Delivered Order Count =
CALCULATE(
    [Order Count],
    orders[order_status] = "delivered"
)
```

```DAX
Delivered GMV =
CALCULATE(
    [GMV],
    orders[order_status] = "delivered"
)
```

### 7.2 商品、品类与卖家指标

```DAX
Item Order Count = DISTINCTCOUNT(order_items[order_id])
```

```DAX
Product Sales Amount = SUM(order_items[price])
```

```DAX
Freight Amount = SUM(order_items[freight_value])
```

```DAX
Total Item Amount = [Product Sales Amount] + [Freight Amount]
```

```DAX
Sales Quantity = COUNTROWS(order_items)
```

```DAX
Average Product Price = AVERAGE(order_items[price])
```

```DAX
Average Item Order Amount =
DIVIDE(
    [Product Sales Amount],
    [Item Order Count]
)
```

```DAX
Freight Rate =
DIVIDE(
    [Freight Amount],
    [Product Sales Amount] + [Freight Amount]
)
```

说明：

- 商品、品类、卖家页面使用 `Item Order Count` 和 `Product Sales Amount`。
- 不在商品、品类、卖家页面强行使用 `GMV`。

### 7.3 用户指标

```DAX
User Count = DISTINCTCOUNT(customers[customer_unique_id])
```

```DAX
Average Orders per User = DIVIDE([Order Count], [User Count])
```

```DAX
Repeat User Count =
COUNTROWS(
    FILTER(
        VALUES(customers[customer_unique_id]),
        CALCULATE(DISTINCTCOUNT(orders[order_id])) >= 2
    )
)
```

```DAX
Repeat User Rate = DIVIDE([Repeat User Count], [User Count])
```

### 7.4 物流与评价指标

```DAX
Average Delivery Days = AVERAGE(orders[delivery_days])
```

```DAX
Delayed Order Count =
CALCULATE(
    DISTINCTCOUNT(orders[order_id]),
    orders[is_delayed] = TRUE()
)
```

```DAX
Delay Rate =
DIVIDE(
    [Delayed Order Count],
    [Delivered Order Count]
)
```

```DAX
Average Review Score = AVERAGE(reviews[review_score])
```

```DAX
Negative Review Count =
CALCULATE(
    COUNTROWS(reviews),
    reviews[review_score] <= 2
)
```

```DAX
Negative Review Rate =
DIVIDE(
    [Negative Review Count],
    COUNTROWS(reviews)
)
```

说明：

- 物流指标来自 `orders` 中的 `delivery_days`、`delay_days`、`is_delayed`。
- 评价指标来自 `reviews`。
- 物流与评分关系通过 `orders[order_id]` 与 `reviews[order_id]` 的关系联动。

### 7.5 卖家指标

```DAX
Seller Count = DISTINCTCOUNT(sellers[seller_id])
```

```DAX
Active Seller Count = DISTINCTCOUNT(order_items[seller_id])
```

```DAX
Average Sales per Seller =
DIVIDE(
    [Product Sales Amount],
    [Active Seller Count]
)
```

```DAX
Average Item Orders per Seller =
DIVIDE(
    [Item Order Count],
    [Active Seller Count]
)
```

## 8. 仪表板页面规划

### 页面 1：经营总览

页面目标：

展示平台整体经营健康度，作为 Power BI 首页。

建议图表：

- KPI 卡片：GMV、订单数、成交用户数、平均订单金额、Delivered GMV
- 折线图：月度 GMV 趋势
- 折线图：月度订单数趋势
- 柱状图：订单状态分布
- 柱状图：支付方式 GMV
- 切片器：年份、月份、订单状态

注意：

月度趋势建议只展示 `2017-01` 至 `2018-08` 的完整月份，避免首尾不完整月份误导趋势判断。

### 页面 2：用户与地区分析

页面目标：

展示用户分布、地区销售贡献和重点市场。

建议图表：

- 地图或填充地图：按客户州展示 GMV
- 柱状图：TOP 10 州 GMV
- 柱状图：TOP 10 城市 GMV
- KPI 卡片：用户数、复购率、平均每用户订单数
- 表格：州、用户数、订单数、GMV、平均订单金额
- 切片器：年份、月份、客户州

### 页面 3：商品与品类分析

页面目标：

展示商品品类的销售贡献、销量结构和运费压力。

建议图表：

- 柱状图：品类 Product Sales Amount TOP 10
- 柱状图：品类 Item Order Count TOP 10
- 表格：商品 Product Sales Amount TOP 20
- 表格：商品销量 TOP 20
- 条形图：品类平均订单商品金额
- 条形图：品类运费占比
- 切片器：品类、年份、月份

说明：

本页使用 `order_items[price]` 计算 `Product Sales Amount`，不使用 `payments[payment_value]` 的 GMV。

### 页面 4：物流与评价分析

页面目标：

分析物流履约表现，以及配送时效对用户评分的影响。

建议图表：

- KPI 卡片：Delivered 订单数、平均配送天数、延迟率、平均评分、差评率
- 折线图：月度平均配送天数
- 折线图或柱状图：月度延迟率
- 柱状图：评分分布
- 折线图：评分与平均配送天数关系
- 折线图：评分与延迟率关系
- 表格：按客户州展示订单数、平均配送天数、延迟率

说明：

本页不使用独立 `Fact_Logistics`。物流字段来自 `orders` 或整理后的 `orders_analysis`，评分字段来自 `reviews`，地区字段来自 `customers`。

### 页面 5：卖家经营表现

页面目标：

识别核心卖家、高订单卖家，以及履约或评价风险较高的卖家。

建议图表：

- KPI 卡片：卖家总数、成交卖家数、Product Sales Amount、平均每卖家销售额
- 柱状图：卖家所在州 Product Sales Amount TOP 10
- 表格：Product Sales Amount TOP 20 卖家
- 表格：Item Order Count TOP 20 卖家
- 散点图：卖家 Item Order Count vs Product Sales Amount
- 表格：高风险卖家线索，字段包括 seller_id、订单数、延迟率、平均评分、差评率
- 切片器：卖家州、年份、月份

说明：

本页使用 `order_items[price]` 计算 `Product Sales Amount`，使用 `Item Order Count` 统计卖家订单数，不使用 `payments` 的 GMV。

## 9. Power BI 实施顺序

建议按以下顺序制作：

1. 从 MySQL 导入核心表：`orders`、`order_items`、`payments`、`reviews`、`customers`、`products`、`sellers`、`category_translation`。
2. 在 Power Query 中转换金额、日期、评分字段类型。
3. 在 `orders` 中新增 `order_purchase_date`、`order_purchase_month`、`order_purchase_year`。
4. 在 `orders` 中新增物流字段：`delivery_days`、`estimated_delivery_days`、`delay_days`、`is_delayed`。
5. 创建 `Dim_Date` 日期表。
6. 建立表关系，避免多个事实表直接互相关联。
7. 创建核心 DAX 指标。
8. 先完成“经营总览”页，再制作用户、商品、物流、卖家页面。
9. 最后统一主题色、标题、切片器和页面导航。

## 10. 当前阶段交付物

本阶段计划交付：

- `powerbi/olist_business_dashboard.pbix`
- `images/powerbi_overview.png`
- `images/powerbi_customer_region.png`
- `images/powerbi_product_category.png`
- `images/powerbi_logistics_review.png`
- `images/powerbi_seller.png`

后续确认本规划后，再继续 Power BI 实际制作步骤。
