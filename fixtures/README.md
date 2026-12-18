# fixtures 演示数据与图片资源

本目录存放开发/测试用的演示数据、图片素材和辅助脚本。数据与 Flyway 结构迁移分离，导入前必须先执行 `V1__catalog.sql` 迁移。图片资源为第 06.1 步优化后的原创 3D 棚拍风格渲染素材，详见 [docs/商品素材说明.md](../docs/商品素材说明.md)。

## 文件说明

| 路径 | 用途 |
|---|---|
| `catalog.sql` | 可重复导入的商城演示数据（6 分类、36 商品、64 SKU、3 轮播、4 栏目、58 条栏目商品关系） |
| `images/products/` | 36 件商品的封面图与详情图，共 72 张 PNG（640×640，互不重复） |
| `images/categories/` | 6 个分类图标 PNG（240×240，统一 3D 风格、无文字） |
| `images/banners/` | 3 张首页轮播图 PNG（1200×420，Pillow 中文排版） |
| `images/manifest.csv` | 全部图片的路径、类型、关联对象、来源、授权、用途、生成方式、尺寸、大小与 SHA-256 清单（14 列，兼容保留原前 6 列） |
| `generate_images.ps1` | 新素材流水线：默认渲染/合成/校验到暂存目录，`-Publish` 时在校验与备份检查通过后发布 |
| `asset_pipeline/studio.py` | Blender 5.2.3 LTS 棚拍场景、材质、建模工具、自动取景与渲染基础 |
| `asset_pipeline/products_*.py` | 36 件商品的封面/详情独立建模脚本（6 个分类文件） |
| `asset_pipeline/categories_banners.py` | 6 个分类图标与 3 张轮播底图场景 |
| `asset_pipeline/compose_assets.py` | 商品 PNG 无损压缩、分类图缩放、轮播中文排版、4 张审核总览图 |
| `scripts/verify_images.py` | 自动校验数量、数据库引用、PNG 解码、尺寸、SHA-256、感知哈希、封面/详情差异与 manifest |
| `scripts/update_manifest.py` | 根据 `catalog.sql` 与成品图片生成 `manifest.csv` |
| `scripts/init-local-db.ps1` | 只读检查后创建 `amall_dev`、`amall_test` 与最小权限用户，并生成本地 `.env`（不包含真实密码在仓库中） |
| `legacy/generate_images_v1.ps1` | 第 03 步扁平矢量生成脚本历史备份；默认拒绝运行，显式 `-ForceLegacyOverwrite` 才可旧版覆盖 |
| `backups/m0-061-original-images/` | 06.1 覆盖前的原始 81 张图片、原始 manifest 与 `SHA256SUMS.txt`；被 `.gitignore` 忽略，不纳入 Git |

## 演示数据约定

- 分类：数码电子、服饰鞋包、家居生活、食品饮料、美妆个护、文具办公，各 6 件商品，共 36 件。
- 固定商品 **101** 为「横线笔记本」，SKU：A5 单本 `350` 分（¥3.50）、B5 单本 `450` 分、A5 三本装 `990` 分；最低可售价格为 `350` 分。
- 至少部分商品有多个 SKU（颜色、尺寸、容量、规格等），所有商品至少有一个 SKU。
- 栏目：`special` 特惠推荐、`hot` 爆款推荐、`bundle` 一站买全、`recommend` 猜你喜欢；`recommend` 包含全部 36 件不同商品。
- 轮播：3 条，目标保持不变：`banner-1.png` → `PRODUCT 101` 横线笔记本；`banner-2.png` → `SECTION 1 special`；`banner-3.png` → `SECTION 3 bundle`。
- 数据库中的图片路径为相对资源路径，例如 `/images/products/101-1.png`，对应本地文件 `fixtures/images/products/101-1.png`，不保存本机绝对路径。

## 演示数据导入与复现

演示数据使用固定 ID 与 `INSERT ... ON DUPLICATE KEY UPDATE`，重复执行会更新相同 ID 商品的价格与库存。仅在完成 Flyway 迁移且尚无交易数据的演示库中导入：

```powershell
# 示例：以 root 在容器内导入 amall_dev（正式环境请使用对应应用账号，避免在命令行明文传密码）
Get-Content -Raw -Encoding UTF8 .\fixtures\catalog.sql |
  docker exec -i mysql-dev sh -c 'export MYSQL_PWD=$(cat $MYSQL_ROOT_PASSWORD_FILE); exec mysql -uroot --default-character-set=utf8mb4 amall_dev'
```

`amall_test` 的演示数据由 `CatalogSchemaTest` 在测试中通过同一份 `fixtures/catalog.sql` 导入并验证重复导入。日常本地开发与测试凭据只写入根目录被 `.gitignore` 忽略的 `.env`（模板见 `.env.example`）。第 06.1 步未修改 `catalog.sql`、数据库业务数据或权限。

## 图片素材来源、授权与规格

- 全部图片由项目内脚本原创生成：
  - 商品/分类/轮播底图：Blender 5.2.3 LTS Cycles（CUDA）3D 建模与棚拍灯光渲染；
  - 轮播中文排版、分类缩放与总览：Python Pillow + 微软雅黑字体；
  - 图片为**原创 3D 渲染生成，不是实拍照片，也不是 AI 扩散模型生成**；未使用第三方版权图片、商业平台抓取图片、随机图片服务或外部图片链接。
- 授权说明：项目原创生成，仅用于 Amall 课程演示与开发；完整逐项清单（含来源、授权、用途、生成方式、尺寸、大小、SHA-256）见 `fixtures/images/manifest.csv`。
- 规格：商品 72 张 `640×640`；分类 6 张 `240×240`；轮播 3 张 `1200×420`；共 81 张有效 PNG。
- 图片路径与数据库记录一一对应：`cover_url` 指向 `products/{id}-1.png`，`images` 数组包含 `{id}-1.png` 与 `{id}-2.png`；分类图标与轮播图同理。`CatalogSchemaTest` 校验数据库引用路径均存在；`verify_images.py` 进一步校验解码、尺寸、无完全重复/近似重复、封面详情差异与 manifest。
- 总览审核图（仅审核用，含编号/名称；正式商品图不含文字）：
  - `docs/screenshots/m0-061-products-overview.png`
  - `docs/screenshots/m0-061-details-overview.png`
  - `docs/screenshots/m0-061-categories-overview.png`
  - `docs/screenshots/m0-061-banners-overview.png`

## 生成、校验与发布

新流水线默认只输出到被忽略的暂存目录 `fixtures/.staging/images-061/`，不会直接覆盖正式素材；仅当校验通过且显式传入 `-Publish` 时，才在确认原素材备份存在后发布到 `fixtures/images` 与 `docs/screenshots`：

```powershell
# 生成并校验到暂存目录
powershell -NoProfile -ExecutionPolicy Bypass -File .\fixtures\generate_images.ps1
# 校验通过后发布
powershell -NoProfile -ExecutionPolicy Bypass -File .\fixtures\generate_images.ps1 -Publish
# 单独校验正式素材
python .\fixtures\scripts\verify_images.py --images-root .\fixtures\images
```

- 依赖本机已有的 Blender 5.2.3 LTS 与带 Pillow/numpy 的 Python；可用环境变量 `AMALL_BLENDER_EXE`、`AMALL_PYTHON_EXE` 覆盖路径，无需安装新的大型软件。
- 历史备用：`fixtures/legacy/generate_images_v1.ps1` 保留第 03 步扁平矢量生成能力；脚本默认检测到现有图片即拒绝覆盖，只有显式加 `-ForceLegacyOverwrite` 才会执行旧版生成。
- 后续若替换为真实商品图，请同步更新图片、`manifest.csv`、本说明与验证结果，不得直接引入来源不明素材。

## 原素材备份与恢复

- 第 06.1 步覆盖之前已备份原始素材至 `fixtures/backups/m0-061-original-images/`：
  - `images/`：原始 81 张 PNG 与原始 `manifest.csv`
  - `SHA256SUMS.txt`：82 条 SHA-256（81 PNG + manifest）
- 该目录位于静态开放目录 `fixtures/images` 之外，且被 `.gitignore` 忽略。
- 恢复方法：

```powershell
Copy-Item -LiteralPath 'fixtures\backups\m0-061-original-images\images\*' -Destination 'fixtures\images' -Recurse -Force
```

更多生成细节、36 件商品对照表与对比数据见 [docs/商品素材说明.md](../docs/商品素材说明.md)。
