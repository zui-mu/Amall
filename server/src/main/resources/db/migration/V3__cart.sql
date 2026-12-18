-- 拾光优选购物车表结构 V3
CREATE TABLE cart_items (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '购物车条目ID',
    user_id BIGINT UNSIGNED NOT NULL COMMENT '所属用户ID',
    sku_id BIGINT UNSIGNED NOT NULL COMMENT '商品SKU ID',
    quantity INT NOT NULL COMMENT '购买数量',
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3),
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3),
    PRIMARY KEY (id),
    UNIQUE KEY uk_cart_items_user_sku (user_id, sku_id),
    KEY idx_cart_items_user (user_id),
    KEY idx_cart_items_sku (sku_id),
    CONSTRAINT fk_cart_items_user FOREIGN KEY (user_id) REFERENCES users (id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT fk_cart_items_sku FOREIGN KEY (sku_id) REFERENCES product_skus (id)
        ON UPDATE RESTRICT ON DELETE RESTRICT,
    CONSTRAINT chk_cart_items_quantity CHECK (quantity >= 1)
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='购物车条目表';
