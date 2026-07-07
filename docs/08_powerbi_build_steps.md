# Power BI 实操步骤：第一页经营总览

## 1. 本阶段目标

本文件只指导完成 Power BI 第一页：经营总览。

第一页目标：

- 展示平台整体经营表现。
- 使用支付表 `payments` 计算 GMV。
- 使用订单表 `orders` 计算订单数、订单状态和时间趋势。
- 使用客户表 `customers` 计算成交用户数。
- 不在本页展开商品、品类、卖家、物流专题分析。

重要口径：

- `GMV` 来自 `payments[payment_value]`。
- `Order Count` 来自 `orders[order_id]`。
- `Item Order Count` 后续用于商品、品类、卖家页面，第一页暂不重点使用。
- 商品、品类、卖家分析后续使用 `order_items[price]` 计算 `Product Sales Amount`，不强行使用支付表 GMV。
- 物流字段暂时整理到订单分析表或 `Dim_Orders` 中，不单独建立复杂 `Fact_Logistics`。

## 2. 从 MySQL 导入数据

### 2.1 打开数据导入入口

在 Power BI Desktop 中操作：

1. 点击顶部菜单栏的 **主页**。
2. 点击 **获取数据**。
3. 选择 **更多**。
4. 在搜索框输入 `MySQL`。
5. 选择 **MySQL 数据库**。
6. 点击 **连接**。

### 2.2 填写 MySQL 连接信息

在弹窗中填写：

| 配置项 | 建议填写 |
| --- | --- |
| 服务器 | `localhost` |
| 数据库 | `olist_analysis` |
| 数据连接模式 | 建议选择“导入” |

点击 **确定**。

如果提示输入账号密码：

| 配置项 | 建议填写 |
| --- | --- |
| 用户名 | 你的 MySQL 用户名，例如 `root` |
| 密码 | 你的 MySQL 密码 |

点击 **连接**。

### 2.3 选择需要导入的表

在导航器中勾选以下表：

- `orders`
- `payments`
- `customers`
- `order_items`
- `products`
- `category_translation`
- `sellers`
- `reviews`

第一页经营总览主要使用：

- `orders`
- `payments`
- `customers`

但建议一次导入后续页面会用到的核心表，避免后面重复导入。

勾选完成后，点击 **转换数据**，进入 Power Query。

## 3. Power Query 字段类型调整

### 3.1 orders 表

在 Power Query 左侧点击 `orders` 表。

需要调整字段类型：

| 字段 | 类型 |
| --- | --- |
| order_id | 文本 |
| customer_id | 文本 |
| order_status | 文本 |
| order_purchase_timestamp | 日期/时间 |
| order_approved_at | 日期/时间 |
| order_delivered_carrier_date | 日期/时间 |
| order_delivered_customer_date | 日期/时间 |
| order_estimated_delivery_date | 日期/时间 |

操作方式：

1. 点击字段名前面的类型图标，例如 `ABC`。
2. 选择目标类型。
3. 如果提示“替换当前转换”或“添加新步骤”，选择 **替换当前转换**。

### 3.2 payments 表

在 Power Query 左侧点击 `payments` 表。

需要调整字段类型：

| 字段 | 类型 |
| --- | --- |
| order_id | 文本 |
| payment_sequential | 整数 |
| payment_type | 文本 |
| payment_installments | 整数 |
| payment_value | 小数 |

### 3.3 customers 表

在 Power Query 左侧点击 `customers` 表。

需要调整字段类型：

| 字段 | 类型 |
| --- | --- |
| customer_id | 文本 |
| customer_unique_id | 文本 |
| customer_zip_code_prefix | 文本 |
| customer_city | 文本 |
| customer_state | 文本 |

### 3.4 order_items 表

第一页暂时不重点使用，但后续商品、品类、卖家页面需要提前整理。

需要调整字段类型：

| 字段 | 类型 |
| --- | --- |
| order_id | 文本 |
| order_item_id | 整数 |
| product_id | 文本 |
| seller_id | 文本 |
| shipping_limit_date | 日期/时间 |
| price | 小数 |
| freight_value | 小数 |

### 3.5 products 表

需要调整字段类型：

| 字段 | 类型 |
| --- | --- |
| product_id | 文本 |
| product_category_name | 文本 |
| product_name_lenght | 整数 |
| product_description_lenght | 整数 |
| product_photos_qty | 整数 |
| product_weight_g | 整数 |
| product_length_cm | 整数 |
| product_height_cm | 整数 |
| product_width_cm | 整数 |

### 3.6 category_translation 表

需要调整字段类型：

| 字段 | 类型 |
| --- | --- |
| product_category_name | 文本 |
| product_category_name_english | 文本 |

### 3.7 sellers 表

需要调整字段类型：

| 字段 | 类型 |
| --- | --- |
| seller_id | 文本 |
| seller_zip_code_prefix | 文本 |
| seller_city | 文本 |
| seller_state | 文本 |

### 3.8 reviews 表

需要调整字段类型：

| 字段 | 类型 |
| --- | --- |
| review_id | 文本 |
| order_id | 文本 |
| review_score | 整数 |
| review_comment_title | 文本 |
| review_comment_message | 文本 |
| review_creation_date | 日期/时间 |
| review_answer_timestamp | 日期/时间 |

## 4. Power Query 新增计算列

### 4.1 在 orders 表新增日期字段

在 Power Query 中点击 `orders` 表。

操作路径：

1. 点击顶部菜单 **添加列**。
2. 点击 **自定义列**。

新增字段 1：

| 配置项 | 内容 |
| --- | --- |
| 新列名 | `order_purchase_date` |
| 自定义列公式 | `Date.From([order_purchase_timestamp])` |

新增字段 2：

| 配置项 | 内容 |
| --- | --- |
| 新列名 | `order_purchase_year` |
| 自定义列公式 | `Date.Year(Date.From([order_purchase_timestamp]))` |

新增字段 3：

| 配置项 | 内容 |
| --- | --- |
| 新列名 | `order_purchase_month` |
| 自定义列公式 | `Date.ToText(Date.From([order_purchase_timestamp]), "yyyy-MM")` |

新增字段 4：

| 配置项 | 内容 |
| --- | --- |
| 新列名 | `is_complete_month_for_trend` |
| 自定义列公式 | `if [order_purchase_month] >= "2017-01" and [order_purchase_month] <= "2018-08" then true else false` |

说明：

`is_complete_month_for_trend` 用于经营总览页的月度趋势图。为避免首尾不完整月份影响趋势判断，月度趋势图仅展示 `2017-01` 至 `2018-08` 的完整月份。

### 4.2 在 orders 表新增物流字段

物流字段暂时放在整理后的 `orders` 表中，后续可重命名为 `orders_analysis` 或保留为 `orders`。

继续在 `orders` 表中点击 **添加列** -> **自定义列**。

新增字段 1：

| 配置项 | 内容 |
| --- | --- |
| 新列名 | `delivery_days` |
| 自定义列公式 | `Duration.Days([order_delivered_customer_date] - [order_purchase_timestamp])` |

新增字段 2：

| 配置项 | 内容 |
| --- | --- |
| 新列名 | `estimated_delivery_days` |
| 自定义列公式 | `Duration.Days([order_estimated_delivery_date] - [order_purchase_timestamp])` |

新增字段 3：

| 配置项 | 内容 |
| --- | --- |
| 新列名 | `delay_days` |
| 自定义列公式 | `Duration.Days([order_delivered_customer_date] - [order_estimated_delivery_date])` |

新增字段 4：

| 配置项 | 内容 |
| --- | --- |
| 新列名 | `is_delayed` |
| 自定义列公式 | `if [delay_days] > 0 then true else false` |

说明：

如果某些未完成订单的签收时间为空，Power Query 可能显示错误值。当前第一页经营总览不使用这些物流字段，后续制作物流页时再统一处理空值和 delivered 过滤。

### 4.3 在 products 表新增展示品类字段

当前 Power Query 中不建议先合并表，第一页暂不需要品类字段。

后续商品页面可以在 Power Query 中合并 `products` 和 `category_translation`，新增：

- `category_name`

逻辑：

- 优先使用 `product_category_name_english`
- 没有英文翻译时使用 `product_category_name`
- 都为空时填入 `unknown`

本页先不操作，避免第一页范围扩大。

## 5. 应用数据转换

字段类型和计算列设置完成后：

1. 点击 Power Query 左上角 **关闭并应用**。
2. 等待 Power BI 加载数据。

## 6. 建立表关系

进入 Power BI 左侧 **模型视图**。

建立以下关系：

| 主表 | 主字段 | 从表 | 从字段 | 关系 |
| --- | --- | --- | --- | --- |
| customers | customer_id | orders | customer_id | 1 对多 |
| orders | order_id | payments | order_id | 1 对多 |
| orders | order_id | order_items | order_id | 1 对多 |
| products | product_id | order_items | product_id | 1 对多 |
| sellers | seller_id | order_items | seller_id | 1 对多 |
| orders | order_id | reviews | order_id | 1 对多 |
| category_translation | product_category_name | products | product_category_name | 1 对多 |

点击关系线时，建议检查：

- 交叉筛选方向：单向
- 基数：按上表设置
- 启用此关系：勾选

说明：

- `payments` 一个订单可能有多条支付记录，因此 `orders` 到 `payments` 是 1 对多。
- `order_items` 一个订单可能有多条商品明细，因此 `orders` 到 `order_items` 是 1 对多。
- 商品、品类、卖家页面后续优先使用 `order_items` 口径。

## 7. 创建 DAX 度量值

### 7.1 创建度量值表

建议单独创建一个空表存放度量值。

操作路径：

1. 点击顶部菜单 **主页**。
2. 点击 **输入数据**。
3. 表中随便输入一列，例如列名为 `Measure Group`，第一行填 `Measures`。
4. 表名改为 `Measures`。
5. 点击 **加载**。

后续所有度量值都放在 `Measures` 表中。

### 7.2 经营总览需要的 DAX 度量值

在右侧字段区右键 `Measures` 表，点击 **新建度量值**。

创建以下度量值：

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

```DAX
Item Order Count = DISTINCTCOUNT(order_items[order_id])
```

```DAX
Product Sales Amount = SUM(order_items[price])
```

说明：

- `Item Order Count` 和 `Product Sales Amount` 是后续商品、品类、卖家页面使用的口径。
- 第一页经营总览的核心销售额仍使用 `GMV`。

### 7.3 设置度量值格式

在字段区点击对应度量值，然后在顶部 **度量工具** 中设置格式：

| 度量值 | 格式 |
| --- | --- |
| GMV | 货币或小数，2 位小数 |
| Delivered GMV | 货币或小数，2 位小数 |
| Average Order Amount | 小数，2 位小数 |
| Customer Unit Price | 小数，2 位小数 |
| Order Count | 整数 |
| Delivered Order Count | 整数 |
| Paid Customer Count | 整数 |

## 8. 制作第一页：经营总览

### 8.1 新建页面并命名

操作：

1. 在底部页面标签处点击 `+`。
2. 右键新页面标签。
3. 点击 **重命名**。
4. 命名为 `经营总览`。

### 8.2 设置页面标题

操作：

1. 点击顶部菜单 **插入**。
2. 点击 **文本框**。
3. 输入标题：`Olist E-commerce Business Overview`。
4. 放在页面顶部。

### 8.3 添加 KPI 卡片

添加 5 个卡片视觉对象：

1. 点击右侧 **可视化** 面板中的 **卡片**。
2. 将对应度量值拖入“字段”。
3. 分别创建以下卡片：

| 卡片 | 度量值 |
| --- | --- |
| GMV | `GMV` |
| Orders | `Order Count` |
| Customers | `Paid Customer Count` |
| Avg Order Amount | `Average Order Amount` |
| Delivered GMV | `Delivered GMV` |

建议布局：

- 五张卡片横向放在页面第一行。
- 保持宽度一致，方便阅读。

### 8.4 添加月度 GMV 趋势折线图

操作：

1. 点击右侧 **可视化** 面板中的 **折线图**。
2. X 轴拖入：`orders[order_purchase_month]`。
3. Y 轴拖入：`GMV`。
4. 筛选器中拖入：`orders[is_complete_month_for_trend]`。
5. 将筛选值设置为 `true`。

图表标题建议：

`Monthly GMV Trend`

说明：

该图只展示 `2017-01` 至 `2018-08` 的完整月份，避免 2018-09 和 2018-10 数据不完整导致趋势异常下跌。

### 8.5 添加月度订单数趋势折线图

操作：

1. 点击右侧 **可视化** 面板中的 **折线图**。
2. X 轴拖入：`orders[order_purchase_month]`。
3. Y 轴拖入：`Order Count`。
4. 筛选器中拖入：`orders[is_complete_month_for_trend]`。
5. 将筛选值设置为 `true`。

图表标题建议：

`Monthly Order Trend`

### 8.6 添加订单状态分布柱状图

操作：

1. 点击右侧 **可视化** 面板中的 **簇状柱形图**。
2. X 轴拖入：`orders[order_status]`。
3. Y 轴拖入：`Order Count`。
4. 按 `Order Count` 降序排序。

图表标题建议：

`Order Status Distribution`

### 8.7 添加支付方式 GMV 柱状图

操作：

1. 点击右侧 **可视化** 面板中的 **簇状柱形图**。
2. X 轴拖入：`payments[payment_type]`。
3. Y 轴拖入：`GMV`。
4. 按 `GMV` 降序排序。

图表标题建议：

`GMV by Payment Type`

### 8.8 添加筛选器

建议添加 3 个切片器：

| 切片器 | 字段 |
| --- | --- |
| 年份 | `orders[order_purchase_year]` |
| 月份 | `orders[order_purchase_month]` |
| 订单状态 | `orders[order_status]` |

操作：

1. 点击右侧 **可视化** 面板中的 **切片器**。
2. 拖入对应字段。
3. 放在页面左侧或顶部区域。

## 9. 第一页建议布局

建议布局如下：

| 区域 | 内容 |
| --- | --- |
| 顶部 | 页面标题 |
| 第一行 | 5 个 KPI 卡片 |
| 第二行左侧 | 月度 GMV 趋势 |
| 第二行右侧 | 月度订单数趋势 |
| 第三行左侧 | 订单状态分布 |
| 第三行右侧 | 支付方式 GMV |
| 侧边或顶部 | 年份、月份、订单状态切片器 |

## 10. 第一页检查清单

完成第一页后检查：

- GMV 是否来自 `payments[payment_value]`。
- 订单数是否使用 `Order Count`。
- 月度趋势是否只展示 `2017-01` 至 `2018-08`。
- 订单状态分布是否能被年份、月份切片器联动。
- 支付方式图是否能被订单状态和时间筛选联动。
- KPI 卡片格式是否统一。
- 页面标题、图表标题是否清晰。

## 11. 当前阶段停止点

完成本文件后，先只制作 Power BI 第一页“经营总览”。

暂时不要继续制作：

- 用户与地区分析页
- 商品与品类分析页
- 物流与评价分析页
- 卖家经营表现页
- README
- 项目报告
