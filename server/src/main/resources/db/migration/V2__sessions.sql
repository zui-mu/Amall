-- 拾光优选账号与会话表结构 V2
-- 数据库要求：MySQL 8.0+，InnoDB，utf8mb4

CREATE TABLE users (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '用户ID',
    account VARCHAR(64) NOT NULL COMMENT '登录账号',
    password_hash VARCHAR(100) NOT NULL COMMENT 'BCrypt 密码哈希',
    nickname VARCHAR(64) NOT NULL COMMENT '展示昵称',
    avatar_url VARCHAR(255) NOT NULL DEFAULT '' COMMENT '头像相对资源路径，空表示默认头像',
    status VARCHAR(16) NOT NULL DEFAULT 'ACTIVE' COMMENT '状态：ACTIVE 正常，DISABLED 停用',
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '创建时间',
    updated_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) ON UPDATE CURRENT_TIMESTAMP(3) COMMENT '更新时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_users_account (account),
    CONSTRAINT chk_users_status CHECK (status IN ('ACTIVE', 'DISABLED'))
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户表';

CREATE TABLE user_sessions (
    id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT COMMENT '会话ID',
    user_id BIGINT UNSIGNED NOT NULL COMMENT '用户ID',
    token_hash CHAR(64) NOT NULL COMMENT '随机会话令牌的 SHA-256 十六进制摘要',
    expires_at DATETIME(3) NOT NULL COMMENT '过期时间',
    revoked_at DATETIME(3) NULL COMMENT '撤销时间，NULL 表示未撤销',
    created_at DATETIME(3) NOT NULL DEFAULT CURRENT_TIMESTAMP(3) COMMENT '创建时间',
    PRIMARY KEY (id),
    UNIQUE KEY uk_user_sessions_token_hash (token_hash),
    KEY idx_user_sessions_user (user_id, revoked_at, expires_at),
    KEY idx_user_sessions_expires (expires_at),
    CONSTRAINT fk_user_sessions_user FOREIGN KEY (user_id) REFERENCES users (id)
        ON UPDATE RESTRICT ON DELETE RESTRICT
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_0900_ai_ci COMMENT='用户会话表';

INSERT INTO users (account, password_hash, nickname, avatar_url, status) VALUES
('demo_a', '$2a$10$ZlviThMC4xafTLR40ayVO.tSDHkD83X8R2P9OpZQcfXj2pc0bTbaW', '拾光用户A', '', 'ACTIVE'),
('demo_b', '$2a$10$/f.TL1LHW0MAx.4SAAlBvOiVnRDoxluXq4s4rZ3V5YLP/xPNQVdV2', '拾光用户B', '', 'ACTIVE');
