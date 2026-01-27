# 拼团购买功能设计文档

## 一、需求概述

为 litemall 电商系统增加类似拼多多的拼团购买功能，支持用户发起拼团或参与他人拼团，享受拼团优惠价格。

### 功能点
1. 后台商品管理增加拼团配置
2. 前端商城支持单独购买和拼团购买两种模式
3. 支持发起新拼团或参与他人拼团
4. 拼团活动状态管理（进行中/成功/失败）

### 设计原则
- 最小改动：基于现有代码结构扩展
- 独立功能：新的拼团购买与现有团购减免功能完全独立
- 渐进实现：可分阶段开发

---

## 二、数据库设计

### 1. litemall_goods 表扩展

在商品表中增加拼团配置字段：

| 字段名 | 类型 | 说明 | 默认值 |
|--------|------|------|--------|
| is_groupon_enabled | tinyint(1) | 是否开启拼团：0=关闭，1=开启 | 0 |
| groupon_price | decimal(10,2) | 拼团价格 | NULL |
| groupon_member | int(11) | 最小成团人数 | NULL |
| groupon_expire | int(11) | 拼团有效期（小时） | 24 |

**SQL 迁移脚本：**
```sql
ALTER TABLE litemall_goods
ADD COLUMN is_groupon_enabled tinyint(1) DEFAULT 0 COMMENT '是否开启拼团',
ADD COLUMN groupon_price decimal(10,2) DEFAULT NULL COMMENT '拼团价格',
ADD COLUMN groupon_member int(11) DEFAULT NULL COMMENT '最小成团人数',
ADD COLUMN groupon_expire int(11) DEFAULT 24 COMMENT '拼团有效期(小时)';
```

### 2. 复用现有表结构

- `litemall_groupon` 表：存储拼团活动记录
  - 发起拼团：`groupon_id = 0`
  - 参与拼团：`groupon_id = 发起人的记录ID`
  - `rules_id` 字段复用，存储商品ID

- `litemall_groupon_rules` 表：保留用于原有团购减免功能

---

## 三、后台管理设计

### 1. 商品管理页面修改

#### 后端 API

**修改 `GoodsAllinone` DTO：**
```java
// 增加拼团配置字段
private Boolean isGrouponEnabled;
private BigDecimal grouponPrice;
private Integer grouponMember;
private Integer grouponExpire;
```

**修改 `AdminGoodsService`：**
- `create()`: 保存商品时同时保存拼团配置
- `update()`: 更新商品时同时更新拼团配置
- `list()`: 返回商品列表时包含拼团状态

#### 前端页面

在 `litemall-admin/src/views/goods/create.vue` 和 `edit.vue` 中增加"拼团设置"表单：

**表单项：**
- 开启拼团（开关）
  - 关闭时不显示其他拼团配置
- 拼团价格（输入框）
  - 默认值：商品零售价
  - 验证：不能高于零售价
- 最小成团人数（下拉选择）
  - 选项：2人、3人、5人、10人
  - 默认值：2人
- 拼团有效期（输入框）
  - 单位：小时
  - 默认值：24
  - 范围：1-168

### 2. 拼团活动管理（可选）

新增"商品管理 > 拼团活动"菜单：

**功能：**
- 拼团活动列表查询（按商品、状态、时间筛选）
- 拼团活动详情（参团成员、关联订单）
- 取消未支付或超时的拼团活动

---

## 四、小程序端设计

### 1. 商品详情页

#### API 增强

**修改 `WxGoodsController.detail()` 接口：**

返回数据增加：
```json
{
  "isGrouponEnabled": true,
  "grouponPrice": 99.00,
  "grouponMember": 2,
  "grouponExpire": 24,
  "activeGrouponList": [
    {
      "id": 123,
      "creatorAvatar": "url",
      "creatorNickname": "用户A",
      "currentMember": 1,
      "grouponMember": 2,
      "remainingTime": 3600
    }
  ]
}
```

#### UI 修改

**在价格区域下方增加两个按钮：**

```
<view class="action-bar">
  <view class="btn-single" bindtap="buySingle">
    <view class="btn-label">单独购买</view>
    <view class="btn-price">￥{{goods.retailPrice}}</view>
  </view>
  <view class="btn-groupon" bindtap="showGrouponModal">
    <view class="btn-label">拼团购买</view>
    <view class="btn-price">￥{{goods.grouponPrice}}</view>
  </view>
</view>
```

**拼团选择弹窗：**
- 发起拼团区域：显示拼团信息 + "发起拼团"按钮
- 参与拼团区域：列表展示进行中的团（用户头像 + "还差X人成团"）

### 2. 结算页面

#### API 修改

**修改 `WxOrderService.checkout()` 接口：**

参数增加：
- `grouponId`: 参与的拼团活动ID（发起拼团时为0）

返回数据增加：
- `grouponPrice`: 拼团优惠金额

#### UI 修改

在"优惠券"行下方增加"拼团优惠"行（如果有优惠）：
```
<view class="order-item" wx:if="{{grouponPrice > 0}}">
  <view class="l">
    <text class="name">拼团优惠</text>
  </view>
  <view class="r">
    <text class="txt">-￥{{grouponPrice}}元</text>
  </view>
</view>
```

### 3. 订单提交流程

#### 修改 `WxOrderService.submit()` 方法

**发起拼团流程（grouponId 为空或0）：**

1. 验证商品是否开启拼团
2. 使用拼团价格计算订单金额
3. 创建订单
4. 创建拼团活动记录（`litemall_groupon`）
   - `groupon_id = 0`（表示发起人）
   - `user_id` = 当前用户ID
   - `creator_user_id` = 当前用户ID
   - `status = 0`（未支付）
   - `rules_id` = 商品ID

**参与拼团流程（grouponId 不为空）：**

1. 验证拼团活动是否存在且有效
   - 活动存在
   - 未满员
   - 未过期
   - 用户未参加该团
2. 使用拼团价格计算订单金额
3. 创建订单
4. 创建拼团参与记录（`litemall_groupon`）
   - `groupon_id` = 发起人的记录ID
   - `user_id` = 当前用户ID
   - `creator_user_id` = 发起人用户ID
   - `status = 0`（未支付）

#### 支付回调处理

在订单支付成功回调中：

1. 更新 `litemall_groupon` 记录状态为 `status = 1`（开团中）
2. 检查当前拼团人数是否达到成团人数
3. 如果达到成团人数，更新所有相关记录状态为 `status = 2`（成功）

### 4. 拼团相关页面

#### 拼团活动列表页

展示所有正在进行中的拼团活动，每个活动显示：
- 商品图、商品名
- 拼团价格、原价
- 成团进度（如"3人团，已有2人"）

#### 拼团详情页

显示拼团活动详细信息：
- 活动状态：进行中/成功/失败
- 参团成员列表（头像、昵称、加入时间）
- 发起人信息高亮显示
- 剩余时间倒计时（进行中）
- 操作按钮：
  - 进行中：邀请好友参团
  - 成功：显示"拼团成功"
  - 失败：显示"拼团失败"

#### 我的拼团页

Tab 切换：我发起的 / 我参与的

每个拼团活动卡片显示：
- 商品信息
- 拼团状态
- 成团进度
- 操作按钮：
  - 未支付：去支付
  - 进行中：邀请好友
  - 成功：查看订单
  - 失败：重新开团

#### 拼团分享功能

- 生成拼团分享图片
- 小程序分享配置：`shareAppMessage()` 返回带 `grouponId` 参数的路径
- 用户点击分享链接进入时，自动选中该拼团活动

---

## 五、定时任务

### 1. 拼团活动状态检查

新增定时任务：

- **检查超时未支付的拼团活动**
  - 条件：`status = 0` 且创建时间超过拼团有效期
  - 操作：更新状态为失败

- **检查超时未成团的拼团活动**
  - 条件：`status = 1` 且发起时间超过拼团有效期
  - 操作：更新所有相关记录状态为失败

---

## 六、实现优先级

### 第一阶段（核心功能）

1. 数据库字段扩展
2. 后台商品管理增加拼团配置
3. 商品详情页显示单独购买/拼团购买按钮
4. 发起拼团和参与拼团的订单提交流程
5. 支付回调中拼团状态更新

### 第二阶段（完善功能）

1. 拼团活动详情页
2. 我的拼团页面
3. 拼团分享功能
4. 进行中拼团列表

### 第三阶段（优化增强）

1. 后台拼团活动管理
2. 拼团超时自动取消定时任务
3. 拼团活动统计报表

---

## 七、文件修改清单

### 后端

#### 数据库
- `litemall-db/sql/`: 数据库迁移脚本

#### litemall-db 模块
- `litemall-db/src/main/java/org/linlinjava/litemall/db/domain/LitemallGoods.java`
- `litemall-db/src/main/java/org/linlinjava/litemall/db/dao/LitemallGoodsMapper.java`
- `litemall-db/src/main/resources/mapper/LitemallGoodsMapper.xml`

#### litemall-admin-api 模块
- `litemall-admin-api/src/main/java/org/linlinjava/litemall/admin/dto/GoodsAllinone.java`
- `litemall-admin-api/src/main/java/org/linlinjava/litemall/admin/service/AdminGoodsService.java`

#### litemall-wx-api 模块
- `litemall-wx-api/src/main/java/org/linlinjava/litemall/wx/web/WxGoodsController.java`
- `litemall-wx-api/src/main/java/org/linlinjava/litemall/wx/service/WxOrderService.java`

### 前端

#### 管理后台
- `litemall-admin/src/views/goods/create.vue`
- `litemall-admin/src/views/goods/edit.vue`
- `litemall-admin/src/api/goods.js`

#### 小程序
- `litemall-wx/pages/goods/goods.wxml`
- `litemall-wx/pages/goods/goods.js`
- `litemall-wx/pages/checkout/checkout.wxml`
- `litemall-wx/pages/checkout/checkout.js`
- `litemall-wx/pages/groupon/grouponDetail/grouponDetail.wxml`
- `litemall-wx/pages/groupon/grouponDetail/grouponDetail.js`
- `litemall-wx/pages/groupon/myGroupon/myGroupon.wxml`
- `litemall-wx/pages/groupon/myGroupon/myGroupon.js`

---

## 八、注意事项

1. **数据一致性**：拼团活动记录与订单记录需要保持一致性，使用事务处理

2. **并发控制**：
   - 防止拼团人数超员（乐观锁或分布式锁）
   - 防止重复参团（数据库唯一约束）

3. **状态流转**：
   - 拼团状态：未支付(0) → 进行中(1) → 成功(2) 或 失败(3)
   - 确保状态流转的合法性

4. **兼容性**：
   - 保留现有团购减免功能
   - 新拼团功能不影响现有业务

5. **性能优化**：
   - 商品列表查询时避免大量关联查询
   - 进行中拼团列表增加缓存

---

## 九、测试要点

### 功能测试
- [ ] 商品开启/关闭拼团配置
- [ ] 发起拼团流程
- [ ] 参与拼团流程
- [ ] 拼团成功状态
- [ ] 拼团超时失败状态
- [ ] 拼团人数超员验证
- [ ] 重复参团验证

### 边界测试
- [ ] 拼团价格高于零售价
- [ ] 成团人数为1
- [ ] 拼团有效期异常
- [ ] 拼团活动不存在

### 并发测试
- [ ] 多人同时参团
- [ ] 拼团最后一秒参团

### 用户体验测试
- [ ] 分享链接跳转
- [ ] 剩余时间倒计时
- [ ] 拼团状态展示
