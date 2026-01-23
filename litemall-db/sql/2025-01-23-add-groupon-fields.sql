-- 添加拼团相关字段到商品表
-- Date: 2025-01-23

ALTER TABLE litemall_goods
ADD COLUMN is_groupon_enabled TINYINT(1) NOT NULL DEFAULT 0 COMMENT '是否开启拼团：0=关闭，1=开启',
ADD COLUMN groupon_price DECIMAL(10,2) DEFAULT NULL COMMENT '拼团价格',
ADD COLUMN groupon_member INT(11) DEFAULT NULL COMMENT '最小成团人数',
ADD COLUMN groupon_expire INT(11) NOT NULL DEFAULT 24 COMMENT '拼团有效期(小时)';
