# Amall 接口契约

适用于拾光优选 Flutter 客户端和 Spring Boot 服务端。

接口版本为 v1。第 11 节列出各模块入口，第 12 节说明登录与会话，第 21–29 节介绍商品筛选、购物车、收货地址与订单。

## 1. 基础约定

| 项目 | 约定 |
|---|---|
| 协议与地址 | 开发环境 `http://localhost:8080`，部署环境另行配置 |
| 统一前缀 | `/api/v1`（下文路径均省略该前缀） |
| 数据格式 | UTF-8 编码 JSON；请求 `Content-Type: application/json`，响应 `Content-Type: application/json` |
| 字段命名 | JSON 字段使用小驼峰；数据库列使用下划线，转换在服务端完成 |
| 空值 | 无数据时字段为 `null`；列表为空时返回 `[]`，不返回 `null` |
| 兼容性 | 新增字段向后兼容；字段删除、重命名或语义变更需要升级接口版本 |

## 2. 统一响应结构

所有业务接口（成功与业务失败）统一返回 `code`、`message`、`data` 三个字段：

| 字段 | 类型 | 说明 |
|---|---|---|
| `code` | string | 业务结果码。成功固定为 `OK`；失败为下文的业务错误码 |
| `message` | string | 面向用户或调用方的中文提示；成功接口可返回具体提示 |
| `data` | object \| array \| null | 成功时的业务数据；失败时为 `null` |

成功响应样例：

```json
{
  "code": "OK",
  "message": "服务正常",
  "data": {
    "status": "UP"
  }
}
```

失败响应样例（HTTP 状态码同时表示错误类别）：

```json
{
  "code": "VALIDATION_ERROR",
  "message": "size: 必须在 1 到 50 之间",
  "data": null
}
```

## 3. 健康检查接口（已实现）

### GET /api/v1/health

用途：确认服务进程与 HTTP 层可用。当前不探测数据库。

请求：无参数、无请求体。

响应：HTTP `200 OK`

```json
{
  "code": "OK",
  "message": "服务正常",
  "data": {
    "status": "UP"
  }
}
```

| 字段 | 类型 | 说明 |
|---|---|---|
| `data.status` | string | 固定为 `UP` |

## 4. 商品分页查询接口（已实现）

### GET /api/v1/products

用途：按栏目、分类、商品名称关键词或全部在售商品单独/组合分页查询商品摘要，供首页推荐流、分类页、搜索页与专题列表复用。

### 4.1 请求参数

| 参数 | 类型 | 必填 | 默认值 | 约束与说明 |
|---|---|---|---|---|
| `query` | string | 否 | 无 | 商品名称关键词，按 `products.name LIKE CONCAT('%', #{query}, '%')` 参数绑定匹配，支持中文（如 `笔记本` 命中 101「横线笔记本」）；首尾空白归一为 `null`，不传/空白不筛选 |
| `categoryId` | integer | 否 | 无 | 分类 ID，必须为 `> 0` 的整数；`0`、负数、非数字返回 HTTP 400；不存在的分类或停用分类返回合法空分页 |
| `section` | string | 否 | 无 | 栏目编码（不是栏目数字 ID），例如 `special`、`hot`、`bundle`、`recommend`；不传或为空白时查询全部符合条件的商品；不存在/停用栏目返回合法空分页 |
| `page` | integer | 否 | `1` | 必须为整数且 `>= 1`；`0`、负数、非数字、超出整数范围返回 HTTP 400 |
| `size` | integer | 否 | `10` | 必须为整数且范围 `1`–`50`；`0`、负数、`51` 及以上、非数字、超出整数范围返回 HTTP 400 |
| `sort` | string | 否 | 无 | 价格排序：`price_asc` 价格升序、`price_desc` 价格降序（数值比较，同价按商品 ID 升序）；其它值返回 HTTP 400 |
| `minPriceCent` | integer | 否 | 无 | 最低价（整数分），`>= 0`；按商品聚合最低价筛选 `minPriceCent >= 该值`；负数/非数字返回 HTTP 400 |
| `maxPriceCent` | integer | 否 | 无 | 最高价（整数分），`>= 0`；按商品聚合最低价筛选 `minPriceCent <= 该值`；与 `minPriceCent` 同时传且 min > max 返回 HTTP 400 |

请求示例：

```http
GET /api/v1/products?section=recommend&page=1&size=10
GET /api/v1/products?query=笔记本&page=1&size=10
GET /api/v1/products?categoryId=6&page=1&size=4
GET /api/v1/products?section=special&categoryId=6&size=50
```

`query`、`categoryId`、`section` 可任意组合，多个过滤条件之间为 AND 语义（例如 `query=笔记本&categoryId=6` 命中 101，`query=笔记本&categoryId=1` 返回空分页）。全部筛选值通过 MyBatis `#{}` 参数绑定，不在 SQL 中拼接用户输入。

### 4.2 响应 data 结构

| 字段 | 类型 | 说明 |
|---|---|---|
| `items` | array | 当前页商品摘要；没有数据时为 `[]` |
| `page` | integer | 当前页码，从 `1` 开始 |
| `size` | integer | 每页条数 |
| `total` | integer | 满足条件的商品总数（按商品计数，不是 SKU 数或总页数） |
| `hasMore` | boolean | 是否还有下一页，等价于 `page * size < total` |

`items` 中每个商品摘要只包含以下字段（不返回无关数据库字段或敏感信息）：

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | integer | 商品 ID |
| `name` | string | 商品名称 |
| `minPriceCent` | integer | 最低可售价格，整数分 |
| `coverUrl` | string | 商品封面相对资源路径，例如 `/images/products/101-1.png` |
| `inStock` | boolean | 是否存在有库存的在售 SKU |

成功响应示例（实际第一页返回 10 件不同商品，此处仅展示其中一件）：

```json
{
  "code": "OK",
  "message": "查询成功",
  "data": {
    "items": [
      {
        "id": 101,
        "name": "横线笔记本",
        "minPriceCent": 350,
        "coverUrl": "/images/products/101-1.png",
        "inStock": true
      }
    ],
    "page": 1,
    "size": 10,
    "total": 36,
    "hasMore": true
  }
}
```

空结果示例（不存在的栏目、停用栏目、不存在的分类、无匹配关键词组合或超过末页）：

```json
{
  "code": "OK",
  "message": "查询成功",
  "data": {
    "items": [],
    "page": 5,
    "size": 10,
    "total": 36,
    "hasMore": false
  }
}
```

### 4.3 失败响应示例

```json
{
  "code": "VALIDATION_ERROR",
  "message": "page: 必须大于等于 1",
  "data": null
}
```

```json
{
  "code": "VALIDATION_ERROR",
  "message": "page: 参数格式错误",
  "data": null
}
```

```json
{
  "code": "VALIDATION_ERROR",
  "message": "size: 必须在 1 到 50 之间",
  "data": null
}
```

```json
{
  "code": "VALIDATION_ERROR",
  "message": "categoryId: 必须大于 0 的整数",
  "data": null
}
```

约定：

- `section` 不存在或已停用不是参数错误，返回 HTTP 200 的空分页结果（`items=[]`、`total=0`、`hasMore=false`）；`categoryId` 为不存在的分类时同样返回合法空分页；`query` 无匹配时返回合法空分页。
- 分页参数格式错误（如 `page=abc`、`size=abc`、`categoryId=abc`）和范围错误均返回 HTTP 400，`code=VALIDATION_ERROR`，`data=null`。
- 超大 `page`（如 `2147483647`）使用 64 位长整型计算偏移量，不产生溢出；结果超过总数时返回空 `items`、正确 `total` 和 `hasMore=false`。
- `total` 始终与筛选后的商品集合一致（按商品计数，不按 SKU 计数）；空分页保留请求的 `page` 与 `size`。

### 4.4 排序与分页规则

- 传 `sort=price_asc`：按商品 `minPriceCent` 数值升序，同价按商品 `id` 升序。
- 传 `sort=price_desc`：按商品 `minPriceCent` 数值降序，同价按商品 `id` 升序。
- 未传 `sort` 且传 `section` 时：按 `section_products.sort_order` 升序，再按商品 `id` 升序作为稳定次级排序。
- 未传 `sort` 且不传 `section` 时：按商品 `id` 升序稳定分页。
- `minPriceCent`/`maxPriceCent` 按商品聚合最低价做闭区间筛选取交集，可同时与 `query`、`categoryId`、`section` 组合（AND）。
- 同时传 `query`/`categoryId`/`section` 时先按全部条件以 AND 过滤，再按上述顺序稳定排序分页；相同条件重复请求与跨页均不重复、不遗漏，`total` 与筛选结果一致。
- 分页始终按商品维度：先确定符合条件的商品集合与总数，再对商品分页；一个商品拥有多个 SKU 时只返回一条商品记录，`total` 只统计商品数。
- `page` 从 `1` 开始；偏移量按 `(page - 1) * size` 以 64 位整数计算，避免整数溢出。
- 排序稳定，重复相同查询或跨页均不会重复/漏掉商品。

## 5. 商品价格与库存聚合规则

商品与 SKU 为一对多关系，价格与库存统一从 SKU 聚合，不直接存储在商品表：

1. 只统计 `product_skus.status = 'ON_SALE'` 的 SKU；已下架 SKU 不参与价格和库存计算。
2. 存在**在售且有库存**（`stock > 0`）的 SKU 时：
   - `minPriceCent` = 这些有库存的在售 SKU 的最低价格（无库存的在售 SKU 即使标价更低，也不降低商品卡上的最低可售价格）；
   - `inStock = true`。
3. 存在在售 SKU 但全部缺货（`stock = 0`）时：
   - 商品仍然返回；
   - `minPriceCent` = 在售 SKU 的最低标价；
   - `inStock = false`。
4. 没有任何在售 SKU 的商品不返回。
5. 固定演示商品 101「横线笔记本」原始数据下：`minPriceCent = 350`、`inStock = true`（A5 单本 350 分、B5 单本 450 分、A5 三本装 990 分）。

## 6. 商品上下架及分类/栏目规则

- `products.status = 'ON_SALE'` 的商品才返回；`OFF_SHELF` 商品不返回。
- 商品所属分类 `categories.enabled = 1` 才返回；停用分类下的商品不返回。
- 指定 `section` 时，`sections.enabled = 1` 且栏目编码存在才返回对应商品；停用或不存在的栏目返回空分页结果。
- 栏目关联由 `section_products` 维护，同一商品可出现在多个栏目；`section_products` 联合主键保证同一栏目不重复。

## 7. 商品图片访问方式

- 图片静态资源由 Spring Boot 配置映射，根目录通过配置项 `amall.images.root` 指定（环境变量 `AMALL_IMAGES_ROOT` 覆盖，默认值 `../fixtures/images`，相对 `server` 工作目录），不在 Java 源码中写死本机绝对路径。
- 仅开放 `fixtures/images/products/`、`fixtures/images/categories/`、`fixtures/images/banners/` 三个图片子目录：
  - `GET /images/products/{filename}`，例如 `http://localhost:8080/images/products/101-1.png`
  - `GET /images/categories/{filename}`，例如 `/images/categories/digital.png`
  - `GET /images/banners/{filename}`，例如 `/images/banners/banner-1.png`
- 数据库保存相对路径（如 `/images/products/101-1.png`），客户端按服务基址拼接即可访问。
- 不开放整个 `fixtures/` 目录：`fixtures/catalog.sql`、`fixtures/images/manifest.csv`、环境变量文件、配置文件和源码均不能通过图片映射访问，访问这些路径返回 HTTP 404。
- 有效图片返回 HTTP 200 和正确 `Content-Type`（例如 PNG 为 `image/png`）；图片不存在返回 HTTP 404。
- Web 端通过同源代理读取商品图片。跨域联调的来源配置见第 15 节。

## 8. 金额约定

- 所有金额字段使用 **整数分**（integer cents），禁止在 JSON 中使用浮点数表示金额。
- 金额字段命名以 `Cent` 结尾，例如 `minPriceCent`、`priceCent`、`totalCent`、`unitPriceCent`。
- 前端展示统一按分转元格式化（`350` → `¥3.50`，`0` → `¥0.00`，`1050` → `¥10.50`）。
- 服务端按整型分计算合计；首版演示运费为 `0`，不引入优惠分摊。

## 9. 日期时间格式

- 日期时间使用 ISO-8601 带时区偏移的字符串，例：`2026-12-16T12:00:00+08:00`。
- 仅日期使用 `YYYY-MM-DD`，例：`2026-12-16`。
- 服务端统一以 `OffsetDateTime` 等带偏移类型生成；客户端按本地时区展示。跨时区一致性的字段可按 UTC 返回并带 `Z` 后缀，例如 `2026-12-16T04:00:00Z`。

## 10. HTTP 状态码与业务错误码

HTTP 状态码负责区分错误类别；`code` 进一步区分具体业务原因。前端同时依据 HTTP 状态码和 `code` 处理。

| HTTP 状态码 | `code` | 含义 | 客户端处理约定 |
|---|---|---|---|
| 200 | `OK` | 成功 | 读取 `data` |
| 400 | `VALIDATION_ERROR` | 参数校验失败（分页越界、类型转换失败、必填缺失、格式错误等） | 展示 `message`，不重试同一请求 |
| 400 | `BAD_REQUEST` | 请求体无法解析或 JSON 格式错误 | 修正请求后重试 |
| 401 | `UNAUTHORIZED` | 未登录或会话失效 | 清理一次本地会话并跳转登录；不自动重放私有请求 |
| 403 | `FORBIDDEN` | 已登录但无权访问该资源 | 提示无权操作 |
| 404 | `NOT_FOUND` | 路径或资源不存在（如商品不存在、图片不存在） | 展示“商品不存在”或对应不存在提示 |
| 404 | `PRODUCT_OFF_SHELF` | 商品详情所查商品已下架 | 展示“商品已下架” |
| 404 | `PRODUCT_UNAVAILABLE` | 商品所属分类停用或没有任何在售 SKU | 展示“商品暂不可售” |
| 405 | `METHOD_NOT_ALLOWED` | HTTP 方法不支持 | 检查调用方式 |
| 409 | `STOCK_SHORT` | 库存不足 | 刷新商品/购物车后提示 |
| 409 | `PRICE_CHANGED` | 结算时价格或数量发生变化 | 返回预览/购物车重新确认 |
| 409 | `CONFLICT` | 状态冲突或重复请求内容不一致 | 展示冲突提示，按场景重查 |
| 500 | `INTERNAL_ERROR` | 服务端未预期异常 | 展示通用错误，允许用户重试；服务端记录日志且不泄露堆栈 |

规则：

- 网络超时或连接失败不等于会话失效，前端不得直接判定退出登录。
- 错误响应的 `data` 固定为 `null`；不向客户端返回异常堆栈、SQL 或内部路径。
- 后续新增业务码时在此表登记，不复用已废弃的码。

## 11. 接口总览

下表路径均带 `/api/v1` 前缀；状态列标明当前实施阶段。

| 模块 | 方法与路径 | 主要返回/约束 | 对应步骤 | 当前状态 |
|---|---|---|---|---|
| 健康检查 | `GET /health` | `data.status = "UP"` | 02 | 已实现 |
| 商品分页查询 | `GET /products?section=recommend&page=1&size=10` | 分页返回商品摘要：`id`、`name`、`minPriceCent`、`coverUrl`、`inStock`；支持 `query`/`categoryId`/`section`/`sort`/`minPriceCent`/`maxPriceCent` 组合筛选 | 04、11、21 | 已实现 |
| 商品详情 | `GET /products/{id}` | 名称、分类、描述、图集、最低价、库存状态与在售 SKU 列表；区分不存在/下架/暂不可售 | 11 | 已实现 |
| 首页 | `GET /home/banners`、`GET /categories`、`GET /home/sections` | 轮播含目标类型/目标 ID 并过滤无效目标；分类启用排序；栏目按 `special`、`hot`、`bundle` 分组复用商品摘要，空栏目返回 `products=[]` | 08 | 已实现 |
| 会话 | `POST /auth/login`、`GET /auth/me`、`GET /auth/csrf`、`POST /auth/logout` | 登录、恢复资料、撤销当前会话；Web 另取 CSRF 令牌 | 13 | 已实现 |
| 购物车 | `GET /cart/items`、`POST /cart/items`、`PATCH /cart/items/{id}`、`DELETE /cart/items/{id}` | 同一用户同一 SKU 只一行；更新数量传目标数量；返回最新购物车 | 22 | 已实现 |
| 地址 | `GET /addresses`、`POST /addresses`、`PATCH /addresses/{id}`、`DELETE /addresses/{id}` | 只能访问本人地址 | 24 | 已实现 |
| 结算 | `POST /orders/preview`、`POST /orders` | 预览不占库存；确认时服务端重新校验价格、库存、地址归属和幂等键 | 25、26 | 已实现 |
| 订单 | `GET /orders`、`GET /orders/{id}`、`POST /orders/{id}/mock-pay`、`POST /orders/{id}/cancel`、`POST /orders/{id}/confirm` | 按用户和状态校验；取消只返一次库存；模拟付款不接真实资金 | 27 | 已实现 |

## 12. 身份认证约定

- 所有私有接口从服务端会话读取当前用户身份，忽略客户端传入的用户 ID；查询再次限制 `user_id`。
- 登录成功后服务端生成随机会话令牌，只保存令牌摘要、用户、到期时间与撤销时间。
- **原生端（Android、macOS、iOS、鸿蒙）**：通过 `Authorization: Bearer <token>` 请求头携带凭证；令牌存于经平台验证的安全存储适配器，插件不可用时仅保留内存并标注“重启恢复待验收”。
- **Web 端**登录时发送 `X-Client-Platform: web`。服务端设置 HttpOnly 会话 Cookie。登录后通过 `GET /auth/csrf` 取得 `data.csrfToken`，后续写请求用 `X-CSRF-TOKEN` 回传并保留对应 Cookie。
- 一个客户端请求只使用一种会话通道，不同时发送 Bearer 与 Cookie。
- `POST /auth/logout` 撤销当前会话；撤销失败时客户端必须提示并可重试，不得宣称服务端已注销。
- 启动时调用 `GET /auth/me` 恢复资料；恢复完成前避免先闪现登录页。切换账号时丢弃旧账号尚未完成的响应。
- 密码使用 Spring Security 的 `PasswordEncoder` 存储；演示账号与凭证只放在隔离的开发样本中，仓库内不保存真实密码和真实个人资料。

## 13. Flutter 调用约定与建议

- 客户端服务根地址通过编译期 `--dart-define=AMALL_SERVER_BASE_URL=...` 配置，默认 `http://localhost:8080`；`DioApiClient` 自动在根地址后追加 `/api/v1`，图片解析函数 `resolveResourceUrl` 基于同一服务根地址拼接 `/images/...`，不把图片路径拼入 `/api/v1`。同源部署可传入空值 `AMALL_SERVER_BASE_URL=`，此时 API 与图片使用相对地址；开发期可使用项目内 `tools/dev_proxy.mjs`（仅监听 `127.0.0.1:8090`，代理 `/api/`、`/images/` 到后端）完成同源联调。
- 商品查询已封装为 `ProductRepository.fetchPage({int page = 1, int size = 10, String? section, String? query, int? categoryId})`，仅发送非空筛选参数；商品详情封装为 `fetchDetail(int id)` 请求 `/products/{id}` 并解析 `ProductDetail`；分类、搜索、专题页共享 `ProductBrowseController` 处理分页、空态、失败重试、商品 ID 去重与过期响应丢弃，页面不拼接原始 SQL 或重复业务计算。
- 商品详情按错误区分处理：`NOT_FOUND` 显示“商品不存在”，`PRODUCT_OFF_SHELF` 显示“商品已下架”，`PRODUCT_UNAVAILABLE` 显示“商品暂不可售”；`inStock=false` 时保留商品详情并显示“暂时缺货/该商品暂时缺货”，本阶段只读详情，不展示购物车/购买/订单/支付等未实现交易按钮。
- 相对图片地址 `coverUrl`（如 `/images/products/101-1.png`）与 API 基址拼接；浏览器同源部署时直接使用相对路径，Android 模拟器访问宿主机使用 `http://10.0.2.2:8080`（第 17 步按真实环境核对）。
- 依据 `code == "OK"` 读取 `data`；`items` 为空数组时展示空态，不再继续请求下一页（依据 `hasMore=false` 判断）。
- 解析 `id`、`minPriceCent` 为整数，`inStock`、`hasMore` 为布尔值；金额用 `formatPrice(int cents)` 转为 `¥3.50` 等展示文本，不参与浮点金额运算。
- 使用 `page + 1` 加载下一页，仅在 `hasMore == true` 且当前无进行中请求时继续；请求失败保留原列表并提供重试，丢弃过期页响应。
- HTTP 400 时展示 `message` 提示并检查调用参数；不得把 400 当作网络故障无限重试；网络超时不直接退出登录。
- 商品接口当前无需登录；购物车、地址和订单接口按第 12 节会话约定接入。
- 首页数据通过 `HomeRepository`（`DioHomeRepository`）提供 `fetchBanners()`、`fetchCategories()`、`fetchSections()`，对应请求 `/home/banners`、`/categories`、`/home/sections`；由 `DioApiClient` 自动追加 `/api/v1`，不重复拼接前缀。三个请求彼此独立，供第 09 步首页并发加载、局部失败与单独重试；模型 `BannerItem`、`CategoryItem`、`HomeSection` 与解析规则见第 16–18 节。

## 14. 环境变量与端口

- 后端监听端口由环境变量 `SERVER_PORT` 覆盖，默认 `8080`（见 `server/src/main/resources/application.yml`）。
- 图片根目录由 `AMALL_IMAGES_ROOT` 覆盖，默认 `../fixtures/images`（相对 `server` 工作目录）。
- 受控跨域来源由 `AMALL_CORS_ALLOWED_ORIGINS` 配置（逗号分隔的完整来源，例如 `http://127.0.0.1:8091`）；默认留空表示不开放跨域。
- 数据库连接配置由 `AMALL_DEV_DB_*`、`AMALL_TEST_DB_*` 提供；本地环境变量模板见根目录 [`.env.example`](../.env.example)；复制为 `.env` 后填写本机值，`.env` 已被 `.gitignore` 忽略。

## 15. 受控跨域（CORS）约定

- 默认不开启任何 CORS 映射；仅在显式设置 `AMALL_CORS_ALLOWED_ORIGINS` 时，对列出的精确来源开放，禁止使用 `*` 或全局放开跨域。
- 允许的路径与能力受限：`/api/**` 允许 GET/POST/PUT/PATCH/DELETE/OPTIONS 及 Accept、Content-Type、Authorization、X-Requested-With 请求头；`/images/**` 仅允许 GET/HEAD 与 Accept，最大缓存 3600 秒。未列入来源的请求由服务端拒绝（403）且不返回 `Access-Control-Allow-Origin`，浏览器侧表现为 CORS 拦截。
- Web 端开发优先使用同源代理 `tools/dev_proxy.mjs`（无跨域问题）；受控 CORS 仅用于明确白名单来源的联调实验（课程 2-35），正式部署使用同源代理/网关并配合 HTTPS 与安全 Cookie。
- [开发代理](../tools/dev_proxy.mjs) 默认在 `127.0.0.1:8090` 提供静态文件，将 API 和图片转发到本机的 8080 端口。

## 16. 首页轮播图查询接口（已实现）

### GET /api/v1/home/banners

用途：返回首页可展示的启用轮播图。无请求参数；成功 HTTP `200 OK`，`message = "成功"`，`data` 为 `BannerItem[]`，空数据返回 `[]`。

| 字段 | 类型 | 说明 |
|---|---|---|
| `data[].id` | integer | 轮播自身 ID |
| `data[].imageUrl` | string | 轮播图相对路径（如 `/images/banners/banner-1.png`）；为空时返回 `""` |
| `data[].targetType` | string | 跳转类型：`PRODUCT`（商品详情）或 `SECTION`（专题栏目） |
| `data[].targetId` | integer | 跳转目标 ID：`PRODUCT` 为商品 ID；`SECTION` 为栏目 `sections.id` |
| `data[].sortOrder` | integer | 排序值，按 `sort_order ASC, id ASC` 返回 |

过滤与排序规则：

- 只返回 `enabled = 1` 且跳转目标有效的轮播：`PRODUCT` 要求目标商品存在、`ON_SALE`、所属分类启用且至少有一个 `ON_SALE` SKU；`SECTION` 要求目标栏目存在且 `enabled = 1`。目标下架/禁用/不存在时该轮播不返回。
- `image_url` 为空不丢弃轮播，返回空字符串进入客户端占位逻辑。
- 基线 3 条：id 1 → `PRODUCT` 101（`/images/banners/banner-1.png`）；id 2 → `SECTION` 1（`/images/banners/banner-2.png`，special）；id 3 → `SECTION` 3（`/images/banners/banner-3.png`，bundle）。
- 真实响应示例见 [首页数据接口设计](./首页数据接口设计.md) 第 3 节；Flutter 模型为 `BannerItem` + `BannerTargetType` 枚举，未知 `targetType` 抛解析异常。轮播 `SECTION targetId` 对应 `SectionRouteArguments(id: targetId)`；`PRODUCT targetId` 对应 `ProductRouteArguments(targetId)`；不要把栏目数字 ID 直接传给 `/products?section=`，该参数需要栏目 `code`。

## 17. 分类列表接口（已实现）

### GET /api/v1/categories

用途：返回启用的商品分类入口。无请求参数；成功 HTTP `200 OK`，`message = "成功"`，`data` 为 `CategoryItem[]`，空数据返回 `[]`。

| 字段 | 类型 | 说明 |
|---|---|---|
| `data[].id` | integer | 分类 ID |
| `data[].name` | string | 分类名称 |
| `data[].iconUrl` | string | 分类图标相对路径（如 `/images/categories/digital.png`）；为空时返回 `""` |
| `data[].sortOrder` | integer | 排序值，按 `sort_order ASC, id ASC` 排序 |

只返回 `enabled = 1` 的分类。基线顺序：1 数码电子、2 服饰鞋包、3 家居生活、4 食品饮料、5 美妆个护、6 文具办公。Flutter 模型为 `CategoryItem`，Repository 方法 `HomeRepository.fetchCategories()`；真实示例见 [首页数据接口设计](./首页数据接口设计.md) 第 3 节。

## 18. 首页专题接口（已实现）

### GET /api/v1/home/sections

用途：返回首页三组专题 `special`（特惠推荐）、`hot`（爆款推荐）、`bundle`（一站买全）及每个专题的商品摘要。`recommend` 继续由 `GET /api/v1/products?section=recommend` 负责，不在此接口返回。无请求参数；成功 HTTP `200 OK`，`message = "成功"`，`data` 为 `HomeSection[]`，空数据返回 `[]`。

| 字段 | 类型 | 说明 |
|---|---|---|
| `data[].id` | integer | 栏目 ID（`sections.id`，与 `code` 独立） |
| `data[].code` | string | 栏目编码：`special` / `hot` / `bundle` |
| `data[].name` | string | 栏目名称 |
| `data[].sortOrder` | integer | 栏目排序值 |
| `data[].products` | array | 商品摘要数组，元素结构复用 `ProductSummary`；无有效商品时返回 `[]` |

规则：

- 只返回 `sections.enabled = 1` 且 `code` 为 `special`、`hot`、`bundle` 的专题，按 `sections.sort_order ASC, sections.id ASC` 排序。
- 专题内商品按 `section_products.sort_order ASC, section_products.product_id ASC` 排序；同一商品多 SKU 只出现一次；同一商品可出现在不同专题。
- 商品过滤、价格与库存聚合完全复用第 4–6 节规则（仅 `ON_SALE` 商品/分类启用/至少一个在售 SKU；有库存时取有库存 SKU 最低价，全缺货保留商品并取在售 SKU 最低标价、`inStock=false`；金额整数分）。与 `/products` 共用 SQL 片段，`HomeQueryTest` 逐专题验证结果一致。
- 栏目启用但暂无商品时仍返回该专题，`products = []`。
- 基线数量：special 8 件（101、102、107、111、113、119、125、134）；hot 8 件（103、107、109、114、115、122、127、133）；bundle 6 件（104、105、119、123、128、135）；商品 101 `minPriceCent=350`、`inStock=true`。
- Flutter 模型为 `HomeSection`（`products` 复用 `Product.fromJson`），Repository 方法 `HomeRepository.fetchSections()`；完整示例见 [首页数据接口设计](./首页数据接口设计.md) 第 3 节。

## 19. 前后端共享契约样例

- `fixtures/api/home/banners.json`、`categories.json`、`sections.json` 保存三个接口的真实脱敏基线成功响应（完整 `code/message/data`）。
- 后端 `HomeQueryTest` 读取这些文件并与 MockMvc 实际响应做 JSON 全量比对；Flutter `home_model_test.dart`、`home_api_test.dart`、`home_repository_test.dart` 读取同一组文件用于模型与请求解析校验。
- 这些 JSON 仅作为测试契约基线，正式应用只调用真实接口，不读取测试 JSON 作为数据源。
- 设计、SQL 策略、AI 辅助过程与实际联调结果见 [首页数据接口设计](./首页数据接口设计.md)。

## 20. 商品详情接口（已实现）

### GET /api/v1/products/{id}

用途：返回单个商品的只读详情，供分类、搜索、专题与首页入口进入的商品详情页展示图片轮播、名称、价格、描述、规格与库存；本接口不包含购物车、购买、订单或支付操作。

路径参数 `id` 必须为大于 0 的整数；`0`、负数、非数字返回 HTTP 400 `VALIDATION_ERROR`。成功返回 HTTP `200 OK`、`message = "查询成功"`、`data` 为 `ProductDetail`。

### 20.1 响应 data 结构

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | integer | 商品 ID |
| `categoryId` | integer | 所属分类 ID |
| `categoryName` | string | 所属分类名称 |
| `name` | string | 商品名称 |
| `description` | string | 商品描述；空值归一为 `""` |
| `coverUrl` | string | 商品封面相对路径；空值归一为 `""` |
| `images` | string[] | 商品图片列表（来自 `products.images`，去除空白项并保持顺序）；为空时回退为仅含 `coverUrl` 的单元素数组（`coverUrl` 也空时为 `[]`） |
| `minPriceCent` | integer | 最低可售价格，整数分，复用第 5 节 SKU 聚合规则 |
| `inStock` | boolean | 是否存在有库存的在售 SKU；整件商品全部 SKU 缺货时为 `false` |
| `skus` | array | 在售 SKU 列表，仅返回 `product_skus.status = 'ON_SALE'` 的规格，按 `price_cent ASC, id ASC` 排序 |

`skus` 元素字段：

| 字段 | 类型 | 说明 |
|---|---|---|
| `id` | integer | SKU ID |
| `specName` | string | 规格名称（如 `A5 单本`） |
| `priceCent` | integer | 该规格价格，整数分 |
| `stock` | integer | 库存数量，`>= 0` |
| `inStock` | boolean | 该规格是否 `stock > 0` |

### 20.2 成功响应示例（商品 101）

```json
{
  "code": "OK",
  "message": "查询成功",
  "data": {
    "id": 101,
    "categoryId": 6,
    "categoryName": "文具办公",
    "name": "横线笔记本",
    "description": "A5 规格横线内页笔记本，纸张顺滑不洇墨，适合课堂笔记与日常记录。",
    "coverUrl": "/images/products/101-1.png",
    "images": [
      "/images/products/101-1.png",
      "/images/products/101-2.png"
    ],
    "minPriceCent": 350,
    "inStock": true,
    "skus": [
      {
        "id": 10101,
        "specName": "A5 单本",
        "priceCent": 350,
        "stock": 200,
        "inStock": true
      },
      {
        "id": 10102,
        "specName": "B5 单本",
        "priceCent": 450,
        "stock": 150,
        "inStock": true
      },
      {
        "id": 10103,
        "specName": "A5 三本装",
        "priceCent": 990,
        "stock": 80,
        "inStock": true
      }
    ]
  }
}
```

### 20.3 错误与缺货响应

| HTTP 状态码 | `code` | `message` | 触发条件 | 客户端提示 |
|---|---|---|---|---|
| 400 | `VALIDATION_ERROR` | `id: 必须大于 0 的整数` 或 `id: 参数格式错误` | `id` 非正整数或非数字 | 展示参数错误信息 |
| 404 | `NOT_FOUND` | `商品不存在` | 商品记录不存在 | 展示“商品不存在” |
| 404 | `PRODUCT_OFF_SHELF` | `商品已下架` | 商品 `status = 'OFF_SHELF'` | 展示“商品已下架” |
| 404 | `PRODUCT_UNAVAILABLE` | `商品暂不可售` | 商品所属分类 `enabled = 0` 或没有任何在售 SKU | 展示“商品暂不可售” |

失败响应示例：

```json
{
  "code": "PRODUCT_OFF_SHELF",
  "message": "商品已下架",
  "data": null
}
```

约定：

- 商品存在且分类启用、至少有一个在售 SKU，但所有在售 SKU 均 `stock = 0` 时，接口仍返回 HTTP 200；`inStock = false`，`minPriceCent` 为在售 SKU 的最低标价，`skus` 全部保留且各自 `inStock = false`、`stock = 0`。前端详情页展示“暂时缺货”徽标与“该商品暂时缺货”提示，不将其误判为不存在或已下架。
- 已下架 SKU 不进入 `skus`，也不参与 `minPriceCent`/`inStock` 聚合；仅有在售 SKU 影响详情结果。
- 详情接口本身只返回读取结果；第 23 步起 Flutter 详情页支持 SKU 选择、数量 1..stock、库存价格联动与“加入购物车”，不含立即购买、订单或支付入口；缺货 SKU 不可选，商品全部缺货时保留详情并隐藏加购按钮。
- 商品详情页通过 `ProductDetail.fromJson` 严格解析字段类型；`ProductSku` 校验 `priceCent`、`stock` 非负，`images` 元素必须为字符串，`coverUrl` 为空时使用占位图逻辑。

## 21. 商品规格选择与筛选（第 21 步，Flutter）

- 详情页 `ProductDetailPage` 使用 `Wrap` 展示真实 SKU（来自 `GET /products/{id}`），选中规格后同步切换价格、库存与可购状态；缺货 SKU 不可点击；数量范围 `1..stock`。
- 商品 101 真实数据：`10101 A5 单本 350 分/库存 200`、`10102 B5 单本 450 分/库存 150`、`10103 A5 三本装 990 分/库存 80`（本地开发数据以数据库为准）。
- 列表页（分类/搜索/专题复用 `BrowseProductView`）新增排序（默认/价格升序/价格降序）与最低价、最高价（元，前端转整数分）筛选；筛选参数与已有 `query`/`categoryId`/`section` 组合保留，筛选变化由 `ProductBrowseController.applyFilter` 重置到第 1 页并丢弃旧请求结果。

## 22. 购物车接口（第 22 步，已实现）

迁移：`server/src/main/resources/db/migration/V3__cart.sql` 创建 `cart_items(id, user_id, sku_id, quantity, created_at, updated_at)`；`UNIQUE KEY uk_cart_items_user_sku (user_id, sku_id)`；`quantity >= 1`；外键关联 `users` 与 `product_skus`。

认证：所有 `/api/v1/cart/items` 请求必须在 `SessionAuthFilter` 通过认证（原生 Bearer 或 Web HttpOnly Cookie）；未登录/过期/无效凭证返回 HTTP 401 `UNAUTHORIZED`；Web Cookie 写请求（POST/PATCH/DELETE）必须携带 `X-CSRF-TOKEN` 与 `AMALL_CSRF` Cookie 一致，否则 403 `FORBIDDEN`。用户身份只取服务端会话主体 `principal.user.id`，不接收客户端传入用户 ID；跨账号访问返回 404。

- `GET /api/v1/cart/items` → `data`：
  - `items[]`：`id`、`skuId`、`productId`、`productName`、`specName`、`coverUrl`、`priceCent`、`stock`、`quantity`、`subtotalCent`（`priceCent * quantity`）、`available`、`productStatus`、`skuStatus`。
  - `totalQuantity`：所有条目数量和；`totalAmountCent`：所有条目小计和（整数分）。
  - 下架/无库存条目保留在列表并返回 `available=false`，由前端提示“已售罄/商品已下架”。
- `POST /api/v1/cart/items`，请求体 `{"skuId": 10101, "quantity": 3}`：
  - 同一用户同一 SKU 已存在则合并数量（`existing + quantity`），不产生重复行；不同 SKU 各自成行；不同账号数据独立；加购不扣减 `product_skus.stock`。
  - 校验数量 `>= 1`、SKU/商品在售、分类启用、合并后数量 `<= stock`；失败返回 400 `VALIDATION_ERROR`、404 `NOT_FOUND`（规格不存在）、409 `OUT_OF_STOCK`（库存不足/超库存）或 409 `SKU_UNAVAILABLE`（下架/不可售）。
  - 成功返回最新 `CartView`（`code=OK`，`message="已加入购物车"`）。
- `PATCH /api/v1/cart/items/{id}`，请求体 `{"quantity": 目标数量}`：按当前用户与条目 ID 查询并校验归属、在售与库存；成功返回最新 `CartView`；不存在/非本人返回 404 `NOT_FOUND`；数量越界返回 400/409。
- `DELETE /api/v1/cart/items/{id}`：仅删除当前用户条目，成功返回最新 `CartView`；不存在/非本人返回 404 `NOT_FOUND`。
- 并发加购使用事务与 SKU 行 `FOR UPDATE` + 唯一约束，保证无重复行且数量累加正确；响应中金额统一为整数分。

## 23. 购物车前端与跨端同步（第 23 步，Flutter）

- `CartController`（GetX）持有跨 Tab 状态：`items`、`selectedIds`、`totalQuantity`、`selectedAmountCent`、`allSelected`；切换至“购物车”Tab 时调用 `sync()` 从服务端刷新；`addItem`/`updateQuantity`/`deleteItem` 失败保留已确认状态并展示服务端 `message`。
- 购物车页面 `CartPage` 支持：商品图片/名称/规格/单价/小计、数量加减（1..stock）、删除、单选/全选、已选金额汇总（整数分累加）、底部 Tab 数量角标、空购物车“去逛逛”；不可购物条目不可勾选并提示“已售罄/商品已下架”。
- 商品详情游客点击“加入购物车”跳转登录页（`AppRoutes.login`），登录成功返回详情并保留当前 SKU 与数量，由用户再次点击确认加购，不自动加入。
- 退出登录（`SessionController.logout` 成功，或会话 401/账号切换）时清空本地 `CartController` 状态；新账号切换后购物车为空，重新进入 Tab 从服务端同步。
- Web 同源代理场景使用 Cookie + CSRF；原生端（Android/鸿蒙）使用 Bearer；鸿蒙当前仍使用 `MemorySessionStore`，进程重启后需重新登录（不写明文令牌）。
- 下单及模拟支付详见第 25–29 节。

## 24. 收货地址接口与页面（第 24 步，已实现）

迁移：`server/src/main/resources/db/migration/V4__addresses.sql` 创建 `addresses(id, user_id, recipient, phone, province, city, district, detail_address, is_default, created_at, updated_at)`，`is_default` 约束 0/1，外键关联 `users(id)`。

认证与归属：全部 `/api/v1/addresses` 请求要求登录，身份仅取服务端会话用户；读取/修改/删除均限制 `user_id`，跨账号返回 404 `NOT_FOUND`；Web Cookie 写请求同样需要 CSRF。

- `GET /api/v1/addresses` → `data` 为地址数组，按 `is_default DESC, id DESC` 排序：`id`、`recipient`、`phone`、`province`、`city`、`district`、`detailAddress`、`isDefault`（boolean）。
- `POST /api/v1/addresses`，请求体字段：`recipient`（必填 ≤64）、`phone`（必填，`^1[3-9]\d{9}$`）、`province`/`city`/`district`（必填 ≤64）、`detailAddress`（必填 ≤255）、`isDefault`（可选布尔）。首条地址自动设为默认；传 `isDefault=true` 时在同一事务清除该用户其他默认标记后保存；返回创建的 `Address`。
- `PATCH /api/v1/addresses/{id}`：支持部分更新（字段缺省保留原值，`isDefault` 缺省保留原值）；`isDefault=true` 时清除其他默认；校验合并后的必填与手机号格式；返回更新后的 `Address`；不存在/非本人 404。
- `DELETE /api/v1/addresses/{id}`：仅删除本人地址；成功 `data=null`；如删除默认地址且仍有其他地址，自动将剩余首条设为默认；不存在/非本人 404。
- 前端：`AddressPage` 支持空态、列表、新增、编辑、删除（确认弹窗）、设为默认；`selectionMode=true` 时为选择页（标题“选择收货地址”），点击地址或“选择”通过 `Navigator.pop(Address)` 返回选中地址，返回键/返回箭头返回 `null`；“我的”页 `MinePage` 提供“选择地址/管理地址”入口，选择页取消返回时保留原选择，不覆盖已选地址；所有演示地址使用虚构数据，不写真实个人隐私。

## 25. 订单预览与结算（第 25 步，已实现）

认证：`/api/v1/orders` 及子路径全部要求认证（原生 Bearer 或 Web Cookie；Web 写请求需 `X-CSRF-TOKEN`）；用户身份只取会话主体，跨账号资源按不存在处理。

### POST /api/v1/orders/preview

请求体：
```json
{"addressId": 3, "cartItemIds": [5, 6]}
```
- 校验：`addressId` 正整数；`cartItemIds` 非空、元素正整数且不重复（400 `VALIDATION_ERROR`）；地址不属于当前用户或不存在 → 404 `NOT_FOUND`「地址不存在」；购物车条目不存在/非本人 → 404 `NOT_FOUND`「购物车商品不存在」；商品/SKU 下架、分类停用 → 409 `SKU_UNAVAILABLE`「商品已下架或暂不可售」；库存不足 → 409 `OUT_OF_STOCK`「商品库存不足」。
- 响应 `data`：`address`（Address 快照/当前地址结构）、`items[]`（`cartItemId`、`skuId`、`productId`、`productName`、`coverUrl`、`specName`、`unitPriceCent`、`quantity`、`subtotalCent`）、`goodsAmountCent`、`shippingFeeCent`（恒为 0）、`payableAmountCent`。金额均为整数分。
- 服务端实时读取商品、规格、库存、价格与地址；不扣库存、不创建订单、不删除购物车；3 件 350 分返回 1050 分。

## 26. 订单创建、幂等与事务（第 26 步，已实现）

迁移：`server/src/main/resources/db/migration/V5__orders.sql`
- `orders`：唯一 `order_no`，`user_id`，`status`（`PENDING_PAYMENT/PENDING_RECEIPT/COMPLETED/CANCELLED`），`goods_amount_cent`、`shipping_fee_cent`、`payable_amount_cent`，收货人/手机号/省市区/详细地址快照，`request_key`（`Idempotency-Key`）与 `request_hash`，`UNIQUE(user_id, request_key)`，`created_at/paid_at/cancelled_at/completed_at/updated_at`，外键用户，金额与状态约束。
- `order_items`：`order_id`（外键级联）、`product_id`、`sku_id`、`product_name`、`cover_url`、`spec_name`、`unit_price_cent`、`quantity`、`subtotal_cent`，保存下单时快照，不随商品/地址后续修改变化。

### POST /api/v1/orders

请求头：`Idempotency-Key`（必填，去除首尾空白后 1–128 字符，缺失/非法 400 `VALIDATION_ERROR`）。
请求体：
```json
{
  "addressId": 3,
  "items": [
    {"cartItemId": 5, "skuId": 10101, "quantity": 3, "unitPriceCent": 350}
  ]
}
```
- 客户端传入价格/总额仅供核对，服务端始终以数据库当前价格为成交依据并重算金额；不信任前端总金额。
- 事务流程（`OrderService`）：校验参数、空选择、重复购物车/SKU → 计算规范化请求 SHA-256 → 按 `(user_id, request_key)` 查已有订单（同摘要返回原单详情，不同摘要 409 `IDEMPOTENCY_CONFLICT`「请求标识已用于不同的下单内容」）→ 锁定本人已选购物车行 → 按 SKU ID 升序锁定相关 SKU → 校验归属/规格/数量/在售/价格/库存/地址 → 计算商品总额、运费 0、应付金额 → 按 SKU 顺序条件扣减库存（`status='ON_SALE' AND stock >= quantity`）→ 写入订单与明细快照 → 删除已结算购物车条目，保留未选中条目。
- 任一校验或数据库步骤失败事务完整回滚；同一用户同键并发提交返回同一订单；唯一键竞争失败在事务外重查原单。费用错误码：409 `PRICE_CHANGED`「商品价格已变化，请重新确认」、`CART_CHANGED`「购物车商品已变化，请重新确认」、`OUT_OF_STOCK`「商品库存不足」、`SKU_UNAVAILABLE`；地址/购物车不存在或非本人 404 `NOT_FOUND`。
- 响应 `data` 为 `OrderView`（见第 27 节），新订单状态 `PENDING_PAYMENT`。

## 27. 订单查询、模拟支付、取消与确认收货（第 27 步，已实现）

`OrderView` 字段：`id`、`orderNo`、`status`、`goodsAmountCent`、`shippingFeeCent`、`payableAmountCent`、`recipient`、`phone`、`province`、`city`、`district`、`detailAddress`、`createdAt`、`paidAt`、`cancelledAt`、`completedAt`、`items[]`（`id`、`productId`、`skuId`、`productName`、`coverUrl`、`specName`、`unitPriceCent`、`quantity`、`subtotalCent`）。时间由服务端按东八区写入并以 ISO-8601 `+08:00` 返回；历史订单始终读取下单快照。

- `GET /api/v1/orders?status=&page=1&size=10`：仅返回本人订单，支持状态筛选（非法状态 400）、分页（`page>=1`，`size` 1–50）；按 `created_at DESC, id DESC` 排序；`data` 为统一分页结构 `items/page/size/total/hasMore`。
- `GET /api/v1/orders/{id}`：返回本人订单详情；不存在或非本人 404 `NOT_FOUND`「订单不存在」。
- `POST /api/v1/orders/{id}/mock-pay`：仅 `PENDING_PAYMENT → PENDING_RECEIPT`，写入 `paid_at`；其他状态返回 409 `INVALID_ORDER_STATE`「订单当前状态不可付款」；仅模拟支付，不接入真实资金渠道。
- `POST /api/v1/orders/{id}/cancel`：仅 `PENDING_PAYMENT → CANCELLED`，写入 `cancelled_at`，同一事务按订单明细返还库存一次；重复取消或已支付订单返回 409 `INVALID_ORDER_STATE`「订单当前状态不可取消」，不会重复返还库存。
- `POST /api/v1/orders/{id}/confirm`：仅 `PENDING_RECEIPT → COMPLETED`，写入 `completed_at`；其他状态返回 409 `INVALID_ORDER_STATE`「订单当前状态不可确认收货」。
- 状态转换使用订单行锁 + 条件更新（`WHERE id=? AND user_id=? AND status=?`）保证并发付款/取消仅一个成功；所有操作仅本人可执行，跨账号返回 404；不接入真实物流。
- 并发验证（`amall_test`，真实并发线程独立事务 3 轮）：同键提交只生成 1 单且库存只扣一次；两人抢最后一件仅 1 人成功；多商品第二件不足整单回滚；付款/取消互斥；重复/并发取消只返还一次库存。

## 28–29. 订单前端流程与一致性测试（第 28–29 步，已实现）

- Flutter：`client/lib/features/orders/` 下新增 `order_models.dart`、`order_repository.dart`、`order_controller.dart`、`checkout_controller.dart`、`order_actions.dart`、`checkout_page.dart`、`order_success_page.dart`、`order_list_page.dart`、`order_detail_page.dart`；`AuthHttpClient` 支持 `Idempotency-Key` 等附加头；购物车结算、确认订单、模拟支付/取消/确认收货、下单成功、我的订单（全部/待付款/待收货/已完成/已取消）与订单详情均已接通。
- 幂等与重试：同一结算内容超时重试复用同一 `Idempotency-Key`；修改地址/购物车内容重新预览并生成新键；401 保留提示且不自动重放下单；价格/库存/购物车变化（409）使预览失效并提示重新确认；提交中按钮禁用并显示加载；切换账号/退出清空订单缓存与列表。
- 验证：后端全量 `86 tests` 通过；Flutter `flutter analyze` 0 问题、`flutter test` 全量 `143 passed`；Web 与鸿蒙真实流程与跨端同步结果见 `docs/开发进度.md` 与 `docs/测试/订单一致性.md`。
