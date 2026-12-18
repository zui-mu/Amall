# 拾光优选 · Amall

一个用 Flutter、Spring Boot 和 MySQL 实现的跨平台商城。用户可以在 Web 上挑选商品并下单，在鸿蒙模拟器上打开同一笔订单、模拟付款，再回到 Web 确认收货。Android、Web 和鸿蒙共用一套业务代码与后端，刷新后即可看到最新状态。

[快速启动](#快速启动) · [多端运行](#多端运行) · [接口文档](docs/api.md) · [订单一致性测试](docs/测试/订单一致性.md)

<table>
  <tr>
    <th width="25%">首页 · Android</th>
    <th width="25%">特惠推荐 · Web</th>
    <th width="25%">商品详情 · 鸿蒙</th>
    <th width="25%">我的订单 · Android</th>
  </tr>
  <tr>
    <td valign="top"><a href="docs/preview/home-android.png"><img src="docs/preview/home-android.png" width="220" alt="拾光优选首页的轮播、六个分类及推荐商品"></a></td>
    <td valign="top"><a href="docs/preview/offers-web.png"><img src="docs/preview/offers-web.png" width="220" alt="Web 特惠推荐专题的双列商品网格"></a></td>
    <td valign="top"><a href="docs/preview/detail-harmony.png"><img src="docs/preview/detail-harmony.png" width="220" alt="鸿蒙模拟器上的蓝牙耳机详情、规格选择和库存"></a></td>
    <td valign="top"><a href="docs/preview/orders-android.png"><img src="docs/preview/orders-android.png" width="220" alt="Android 订单列表中一笔已取消订单和一笔已完成订单"></a></td>
  </tr>
</table>

## 可以体验什么

- **浏览商品**　从首页轮播、专题或分类进入商品列表，按关键词和价格筛选。演示目录包含 6 个分类、36 件商品、64 个 SKU 和 81 张原创渲染图。
- **选择规格**　切换规格时同步更新价格与可购数量。购物车按 SKU 合并条目，可单选、全选、调整数量和管理收货地址。
- **结算下单**　预览时不扣库存。提交时由服务端重新核价，校验库存和地址归属，在同一事务中创建订单、扣减库存并清理已购条目。重复提交使用 `Idempotency-Key` 防止重复下单。
- **跟踪订单**　待付款订单可取消并返还库存，或模拟付款后确认收货。全部金额以整数分计算，支付与物流均为教学演示，不产生真实交易。

### 一笔订单的跨端演示

| 操作 | 预期结果 |
| --- | --- |
| Web 搜索“笔记本”，选择 A5 单本 × 3，添加地址后下单 | 每本 ¥3.50，应付 ¥10.50，状态为待付款 |
| 鸿蒙使用同一账号打开订单并模拟付款 | 状态变为待收货 |
| Web 刷新并确认收货 | 订单进入已完成 |
| Android 或鸿蒙刷新订单列表 | 相同订单号显示相同金额与最终状态 |

## 快速启动

以下命令在仓库根目录开始执行，使用 PowerShell。准备好 JDK 21、MySQL 8、Flutter 和 Node.js。后端附带 Maven Wrapper，Web 代理只使用 Node.js 内置模块。

### 1. 配置数据库

准备独立的开发库 `amall_dev` 和测试库 `amall_test`，字符集使用 `utf8mb4`。让 `amall_dev_user` 和 `amall_test_user` 各自只访问对应的库，并允许 Flyway 在各自库中建表。示例配置使用 `127.0.0.1:3307`，按实际端口调整。

```powershell
if (!(Test-Path .env)) { Copy-Item .env.example .env }
```

填写根目录 `.env` 中的 `AMALL_DEV_DB_*` 和 `AMALL_TEST_DB_*`。本地已有配置时可跳过复制。请将密码留在本机。

### 2. 启动后端

```powershell
cd server
.\mvnw.cmd spring-boot:run
```

默认使用 `dev` 配置。首次启动会依次应用 [V1–V5 迁移](server/src/main/resources/db/migration)，创建 12 张业务表。访问 [健康检查](http://localhost:8080/api/v1/health)，确认 `data.status` 为 `UP`。

### 3. 导入商品

打开另一个终端，在仓库根目录启动 MySQL 客户端。将端口和账号替换为开发库的实际配置。

```powershell
mysql --default-character-set=utf8mb4 -h 127.0.0.1 -P 3307 -u amall_dev_user -p amall_dev
```

在 MySQL 提示符中执行以下命令。

```sql
SOURCE fixtures/catalog.sql
SELECT COUNT(*) FROM products;
```

新库应返回 36。脚本会更新相同 ID 的演示商品、价格与库存，已有交易数据的开发库请勿重复导入。图片由后端从 [fixtures/images](fixtures/images) 提供，可通过 `AMALL_IMAGES_ROOT` 调整。

<details>
<summary>如何登录演示账号</summary>

游客可以浏览、搜索和查看详情。V2 迁移创建了 `demo_a`、`demo_b`，数据库内只保留 BCrypt 哈希。原开发环境可使用本机记录的密码。修改 `.env` 中的 `AMALL_DEMO_*_PASSWORD` 不会修改已入库的密码。

首次在自己的开发库演示时，可用本地 BCrypt 工具为演示账号设置密码。例如，在装有 Python 和 `bcrypt` 包的终端中运行以下命令，按提示输入新密码。

```powershell
python -c "import bcrypt, getpass; print(bcrypt.hashpw(getpass.getpass().encode(), bcrypt.gensalt()).decode())"
```

将生成的完整哈希粘贴到下面的占位位置，仅在新建的本地开发库中执行。不要将明文密码填进 SQL 或修改已有的 Flyway 迁移。

```sql
UPDATE amall_dev.users SET password_hash = '<粘贴完整的 BCrypt 哈希>' WHERE account = 'demo_a';
```

</details>

### 4. 打开 Web 商城

在仓库根目录另开终端，保持后端运行。

```powershell
cd client
flutter pub get
flutter build web --dart-define=AMALL_SERVER_BASE_URL=
cd ..
node tools/dev_proxy.mjs
```

打开 [http://127.0.0.1:8090](http://127.0.0.1:8090)。代理将 `/api/` 与 `/images/` 转发到后端。使用非默认端口时，在启动代理前设置 `BACKEND_ORIGIN` 和 `PROXY_PORT`。

## 多端运行

| 平台 | 实测环境 | 登录状态 |
| --- | --- | --- |
| Web | Flutter 3.50.3、Chrome、本地同源代理 | HttpOnly Cookie，写请求校验 CSRF，刷新可恢复 |
| Android | Flutter 3.50.3、Android Studio、API 37 模拟器 | Bearer 令牌保存在安全存储中，重启可恢复 |
| HarmonyOS | Flutter OH 3.44.9+ohos-1.0.0、HarmonyOS 7.0 / API 26 x64 模拟器 | 令牌仅在内存中保存，进程重启后需重新登录 |

保留 iOS 和 macOS 工程。iOS 仅做过工程检查，两者均未在 Mac 上构建或运行。

### Android 模拟器

使用 Android Studio 打开 `client/`，选择已启动的模拟器。入口为 `lib/main.dart`，给 Flutter 运行配置添加下方的 `--dart-define` 参数。也可直接运行以下命令，将设备 ID 换成 `flutter devices` 的实际输出。

```powershell
cd client
flutter pub get
flutter run -d emulator-5554 --dart-define=AMALL_SERVER_BASE_URL=http://10.0.2.2:8080
```

### HarmonyOS 模拟器

使用单独安装的 Flutter OH 和 DevEco Studio。在独立 PowerShell 窗口中先核对 [环境脚本](tools/ohos/env.ps1) 的 SDK 和缓存目录，按本机路径调整。以下示例面向已启动的 x64 模拟器。

```powershell
. .\tools\ohos\env.ps1
hdc list targets
hdc rport tcp:8080 tcp:8080
cd client
flutter pub get
flutter build hap --debug --target-platform=ohos-x64 --no-codesign --dart-define=AMALL_SERVER_BASE_URL=http://127.0.0.1:8080
hdc install -r .\ohos\entry\build\default\outputs\default\entry-default-unsigned.hap
hdc shell aa start -a EntryAbility -b com.amall.amall
```

该流程在支持安装未签名调试包的模拟器上验证过。真机需要匹配设备架构并配置签名。切回标准 Flutter 时，在普通终端重新执行 `flutter pub get`。

## 代码与测试

| 目录 | 内容 |
| --- | --- |
| [client/lib](client/lib) | Flutter Material 界面、GetX 状态管理、Dio 网络层与功能模块 |
| [server/src/main](server/src/main) | Java 21、Spring Boot 3.5.16、MyBatis、Flyway 和 MySQL |
| [fixtures](fixtures) | 演示数据、商品图、素材清单及生成脚本 |
| [tools](tools) | Web 同源代理与鸿蒙开发环境脚本 |
| [docs](docs) | [接口契约](docs/api.md)、[数据库设计](docs/数据库设计.md)、[商品素材](docs/商品素材说明.md)和[订单测试记录](docs/测试/订单一致性.md) |

**测试前先确认数据库隔离。** 后端测试会清理并重建 `amall_test` 中的表，只能连接专用的空测试库。

```powershell
cd client
flutter analyze
flutter test
cd ../server
.\mvnw.cmd test
```

可从 [订单并发测试](server/src/test/java/com/amall/orders/OrderConcurrencyTest.java) 查看同键重复提交、最后一件库存争抢、整单回滚和重复取消的验证方式。
