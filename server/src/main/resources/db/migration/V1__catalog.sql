-- 拾光优选商品目录表结构 V1
-- 数据库要求：MySQL 8.0+，InnoDB，utf8mb4

CREATE TABLE categories (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '分类ID',
    name VARCHAR(64) NOT NULL COMMENT '分类名称',
    icon_url VARCHAR(255) NOT NULL DEFAULT '' COMMENT '分类图标相对资源路径',
    sort_order INT NOT NULL DEFAULT 0 COMMENT '排序值，升序展示',
    enabled TINYINT NOT NULL DEFAULT 1 COMMENT '是否启用：1 启用，0 停用',
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '创建时间',
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3) COMMENT '更新时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_categories_name (name),
    KEY idx_categories_enabled_sort (enabled, sort_order),
    CONSTRAINT chk_categories_enabled CHECK (enabled IN (0, 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='商品分类表';

CREATE TABLE products (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '商品ID',
    category_id BIGINT UNSIGNED NOT NULL COMMENT '所属分类ID',
    name VARCHAR(128) NOT NULL COMMENT '商品名称',
    description VARCHAR(1000) NOT NULL DEFAULT '' COMMENT '商品描述',
    cover_url VARCHAR(255) NOT NULL COMMENT '商品封面相对资源路径',
    images JSON NOT NULL COMMENT '商品图集相对资源路径 JSON 数组',
    status VARCHAR(16) NOT NULL DEFAULT 'ON_SALE' COMMENT '商品状态：ON_SALE 在售，OFF_SHELF 下架',
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '创建时间',
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3) COMMENT '更新时间',
    PRIMARY KEY (id),
    KEY idx_products_category_status (category_id, status),
    KEY idx_products_name (name),
    CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES categories (id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT chk_products_status CHECK (status IN ('ON_SALE', 'OFF_SHELF'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='商品基本信息表';

CREATE TABLE product_skus (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT 'SKU ID',
    product_id BIGINT UNSIGNED NOT NULL COMMENT '商品ID',
    spec_name VARCHAR(64) NOT NULL COMMENT '规格名称，无规格商品使用默认规格',
    price_cent INT NOT NULL COMMENT '售价（整数分）',
    stock INT NOT NULL DEFAULT 0 COMMENT '库存数量',
    status VARCHAR(16) NOT NULL DEFAULT 'ON_SALE' COMMENT 'SKU 状态：ON_SALE 在售，OFF_SHELF 下架',
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '创建时间',
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3) COMMENT '更新时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_product_skus_product_spec (product_id, spec_name),
    KEY idx_product_skus_product_price (product_id, status, price_cent),
    CONSTRAINT fk_product_skus_product FOREIGN KEY (product_id) REFERENCES products (id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT chk_product_skus_price_cent CHECK (price_cent >= 0),
    CONSTRAINT chk_product_skus_stock CHECK (stock >= 0),
    CONSTRAINT chk_product_skus_status CHECK (status IN ('ON_SALE', 'OFF_SHELF'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='商品规格表';

CREATE TABLE banners (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '轮播图ID',
    image_url VARCHAR(255) NOT NULL COMMENT '轮播图片相对资源路径',
    target_type VARCHAR(16) NOT NULL COMMENT '跳转目标类型：PRODUCT 商品，SECTION 专题栏目',
    target_id BIGINT UNSIGNED NOT NULL COMMENT '目标ID：商品ID或栏目ID',
    sort_order INT NOT NULL DEFAULT 0 COMMENT '排序值，升序展示',
    enabled TINYINT NOT NULL DEFAULT 1 COMMENT '是否启用：1 启用，0 停用',
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '创建时间',
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3) COMMENT '更新时间',
    PRIMARY KEY (id),
    KEY idx_banners_enabled_sort (enabled, sort_order),
    KEY idx_banners_target (target_type, target_id),
    CONSTRAINT chk_banners_target_type CHECK (target_type IN ('PRODUCT', 'SECTION')),
    CONSTRAINT chk_banners_enabled CHECK (enabled IN (0, 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='首页轮播图表';

CREATE TABLE sections (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '栏目ID',
    code VARCHAR(32) NOT NULL COMMENT '栏目唯一标识，如 special、hot、bundle、recommend',
    name VARCHAR(64) NOT NULL COMMENT '栏目名称',
    sort_order INT NOT NULL DEFAULT 0 COMMENT '排序值，升序展示',
    enabled TINYINT NOT NULL DEFAULT 1 COMMENT '是否启用：1 启用，0 停用',
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '创建时间',
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3) COMMENT '更新时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_sections_code (code),
    KEY idx_sections_enabled_sort (enabled, sort_order),
    CONSTRAINT chk_sections_enabled CHECK (enabled IN (0, 1))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='首页推荐栏目表';

CREATE TABLE section_products (
    section_id BIGINT UNSIGNED NOT NULL COMMENT '栏目ID',
    product_id BIGINT UNSIGNED NOT NULL COMMENT '商品ID',
    sort_order INT NOT NULL DEFAULT 0 COMMENT '栏目内排序值，升序展示',
    PRIMARY KEY (section_id, product_id),
    KEY idx_section_products_product (product_id),
    KEY idx_section_products_section_sort (section_id, sort_order),
    CONSTRAINT fk_section_products_section FOREIGN KEY (section_id) REFERENCES sections (id)
        ON UPDATE RESTRICT ON DELETE CASCADE,
    CONSTRAINT fk_section_products_product FOREIGN KEY (product_id) REFERENCES products (id)
        ON UPDATE RESTRICT ON DELETE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='栏目商品关联表';
