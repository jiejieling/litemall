-- 调整拼团逻辑：将固定价格改为折扣比例

-- 删除原来的拼团价格字段
ALTER TABLE litemall_goods DROP COLUMN groupon_price;

-- 添加拼团折扣比例字段（1-99，表示1%-99%的折扣）
ALTER TABLE litemall_goods
ADD COLUMN groupon_discount int(11) DEFAULT NULL COMMENT '拼团折扣比例(1-99)' AFTER is_groupon_enabled;
