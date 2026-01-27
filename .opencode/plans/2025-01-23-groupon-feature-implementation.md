# 拼团购买功能实施计划

> **For Claude:** REQUIRED SUB-SKILL: Use superpowers:executing-plans to implement this plan task-by-task.

**Goal:** 为 litemall 电商系统实现类似拼多多的拼团购买功能，支持用户发起拼团或参与他人拼团，享受拼团优惠价格。

**Architecture:** 在 litemall_goods 表增加拼团配置字段，复用现有 litemall_groupon 表存储拼团活动记录，通过商品详情页的双按钮设计和订单提交流程修改实现拼团购买功能。

**Tech Stack:** Spring Boot 2.1.5, MyBatis, MySQL 8.0, Vue 2.x, 微信小程序, Maven

---

## Phase 1: 数据库扩展

### Task 1.1: 创建数据库迁移脚本

**Files:**
- Create: `litemall-db/sql/2025-01-23-add-groupon-fields.sql`

**Step 1: Write SQL migration script**

```sql
-- 为 litemall_goods 表增加拼团配置字段
ALTER TABLE litemall_goods
ADD COLUMN is_groupon_enabled tinyint(1) DEFAULT 0 COMMENT '是否开启拼团：0=关闭，1=开启',
ADD COLUMN groupon_price decimal(10,2) DEFAULT NULL COMMENT '拼团价格',
ADD COLUMN groupon_member int(11) DEFAULT NULL COMMENT '最小成团人数',
ADD COLUMN groupon_expire int(11) DEFAULT 24 COMMENT '拼团有效期(小时)';
```

**Step 2: Verify SQL syntax**

Run: `cat litemall-db/sql/2025-01-23-add-groupon-fields.sql`
Expected: Display SQL content without syntax errors

**Step 3: Commit**

```bash
git add litemall-db/sql/2025-01-23-add-groupon-fields.sql
git commit -m "feat: add groupon fields to litemall_goods table"
```

### Task 1.2: 执行数据库迁移

**Files:**
- None (execution only)

**Step 1: Execute migration SQL**

```bash
mysql -u litemall -plitemall123456 litemall < litemall-db/sql/2025-01-23-add-groupon-fields.sql
```

Expected: No error output, tables updated successfully

**Step 2: Verify columns added**

```bash
mysql -u litemall -plitemall123456 -e "DESCRIBE litemall.litemall_goods" | grep groupon
```

Expected: Show groupon columns with correct types and defaults

**Step 3: Commit (no changes, just verification)**

```bash
echo "Migration verified, no commit needed"
```

---

## Phase 2: 后端 API - 数据层

### Task 2.1: 更新 LitemallGoods Domain 类

**Files:**
- Modify: `litemall-db/src/main/java/org/linlinjava/litemall/db/domain/LitemallGoods.java`

**Step 1: Add groupon fields to LitemallGoods class**

```java
private Byte isGrouponEnabled;
private BigDecimal grouponPrice;
private Integer grouponMember;
private Integer grouponExpire;

public Byte getIsGrouponEnabled() {
    return isGrouponEnabled;
}

public void setIsGrouponEnabled(Byte isGrouponEnabled) {
    this.isGrouponEnabled = isGrouponEnabled;
}

public BigDecimal getGrouponPrice() {
    return grouponPrice;
}

public void setGrouponPrice(BigDecimal grouponPrice) {
    this.grouponPrice = grouponPrice;
}

public Integer getGrouponMember() {
    return grouponMember;
}

public void setGrouponMember(Integer grouponMember) {
    this.grouponMember = grouponMember;
}

public Integer getGrouponExpire() {
    return grouponExpire;
}

public void setGrouponExpire(Integer grouponExpire) {
    this.grouponExpire = grouponExpire;
}
```

**Step 2: Compile to verify no syntax errors**

Run: `cd litemall-db && mvn compile`
Expected: BUILD SUCCESS

**Step 3: Commit**

```bash
git add litemall-db/src/main/java/org/linlinjava/litemall/db/domain/LitemallGoods.java
git commit -m "feat: add groupon fields to LitemallGoods domain"
```

### Task 2.2: 更新 MyBatis Mapper XML

**Files:**
- Modify: `litemall-db/src/main/resources/mapper/LitemallGoodsMapper.xml`

**Step 1: Add groupon fields to base column list**

Locate the `<sql id="Base_Column_List">` section and add:
```xml
is_groupon_enabled, groupon_price, groupon_member, groupon_expire
```

**Step 2: Update insert statement**

Locate the `<insert id="insertSelective">` section and add:
```xml
<if test="isGrouponEnabled != null">
    is_groupon_enabled,
</if>
<if test="grouponPrice != null">
    groupon_price,
</if>
<if test="grouponMember != null">
    groupon_member,
</if>
<if test="grouponExpire != null">
    groupon_expire,
</if>
```

Add to values section:
```xml
<if test="isGrouponEnabled != null">
    #{isGrouponEnabled},
</if>
<if test="grouponPrice != null">
    #{grouponPrice},
</if>
<if test="grouponMember != null">
    #{grouponMember},
</if>
<if test="grouponExpire != null">
    #{grouponExpire},
</if>
```

**Step 3: Update update statement**

Locate the `<update id="updateByPrimaryKeySelective">` section and add:
```xml
<if test="isGrouponEnabled != null">
    is_groupon_enabled = #{isGrouponEnabled},
</if>
<if test="grouponPrice != null">
    groupon_price = #{grouponPrice},
</if>
<if test="grouponMember != null">
    groupon_member = #{grouponMember},
</if>
<if test="grouponExpire != null">
    groupon_expire = #{grouponExpire},
</if>
```

**Step 4: Compile to verify**

Run: `cd litemall-db && mvn compile`
Expected: BUILD SUCCESS

**Step 5: Commit**

```bash
git add litemall-db/src/main/resources/mapper/LitemallGoodsMapper.xml
git commit -m "feat: add groupon fields to MyBatis mapper"
```

---

## Phase 3: 后端 API - 管理后台

### Task 3.1: 更新 GoodsAllinone DTO

**Files:**
- Modify: `litemall-admin-api/src/main/java/org/linlinjava/litemall/admin/dto/GoodsAllinone.java`

**Step 1: Add groupon fields to DTO**

No changes needed - groupon fields are already part of LitemallGoods object in GoodsAllinone.

**Step 2: Skip this task (fields inherited from goods object)**

```bash
echo "Groupon fields are already part of goods object"
```

### Task 3.2: 更新 AdminGoodsService 创建逻辑

**Files:**
- Modify: `litemall-admin-api/src/main/java/org/linlinjava/litemall/admin/service/AdminGoodsService.java`

**Step 1: Add validation for groupon fields in create method**

```java
// Validate groupon settings if enabled
if (goods.getIsGrouponEnabled() != null && goods.getIsGrouponEnabled() == 1) {
    if (goods.getGrouponPrice() == null) {
        return ResponseUtil.fail(401, "拼团价格不能为空");
    }
    if (goods.getRetailPrice() != null && goods.getGrouponPrice().compareTo(goods.getRetailPrice()) > 0) {
        return ResponseUtil.fail(402, "拼团价格不能高于零售价");
    }
    if (goods.getGrouponMember() == null || goods.getGrouponMember() < 2) {
        return ResponseUtil.fail(402, "成团人数不能小于2人");
    }
}
```

**Step 2: Compile to verify**

Run: `cd litemall-admin-api && mvn compile`
Expected: BUILD SUCCESS

**Step 3: Commit**

```bash
git add litemall-admin-api/src/main/java/org/linlinjava/litemall/admin/service/AdminGoodsService.java
git commit -m "feat: add groupon validation in AdminGoodsService.create"
```

### Task 3.3: 更新 AdminGoodsService 更新逻辑

**Files:**
- Modify: `litemall-admin-api/src/main/java/org/linlinjava/litemall/admin/service/AdminGoodsService.java`

**Step 1: Add validation for groupon fields in update method**

```java
// Validate groupon settings if enabled
if (goods.getIsGrouponEnabled() != null && goods.getIsGrouponEnabled() == 1) {
    if (goods.getGrouponPrice() == null) {
        return ResponseUtil.fail(401, "拼团价格不能为空");
    }
    if (goods.getRetailPrice() != null && goods.getGrouponPrice().compareTo(goods.getRetailPrice()) > 0) {
        return ResponseUtil.fail(402, "拼团价格不能高于零售价");
    }
    if (goods.getGrouponMember() == null || goods.getGrouponMember() < 2) {
        return ResponseUtil.fail(402, "成团人数不能小于2人");
    }
}
```

**Step 2: Compile to verify**

Run: `cd litemall-admin-api && mvn compile`
Expected: BUILD SUCCESS

**Step 3: Commit**

```bash
git add litemall-admin-api/src/main/java/org/linlinjava/litemall/admin/service/AdminGoodsService.java
git commit -m "feat: add groupon validation in AdminGoodsService.update"
```

---

## Phase 4: 前端 - 管理后台

### Task 4.1: 商品创建页面增加拼团配置表单

**Files:**
- Modify: `litemall-admin/src/views/goods/create.vue`
- Create: `litemall-admin/src/components/GrouponForm.vue`

**Step 1: Create GrouponForm component**

```vue
<template>
  <el-card class="box-card">
    <h3>拼团设置</h3>
    <el-form ref="grouponForm" :model="goods" label-width="150px">
      <el-form-item label="开启拼团">
        <el-switch v-model="goods.isGrouponEnabled" :active-value="1" :inactive-value="0" />
      </el-form-item>

      <template v-if="goods.isGrouponEnabled === 1">
        <el-form-item label="拼团价格" prop="grouponPrice">
          <el-input v-model="goods.grouponPrice" type="number" step="0.01">
            <template slot="append">元</template>
          </el-input>
        </el-form-item>

        <el-form-item label="最小成团人数" prop="grouponMember">
          <el-select v-model="goods.grouponMember" placeholder="请选择">
            <el-option label="2人" :value="2" />
            <el-option label="3人" :value="3" />
            <el-option label="5人" :value="5" />
            <el-option label="10人" :value="10" />
          </el-select>
        </el-form-item>

        <el-form-item label="拼团有效期" prop="grouponExpire">
          <el-input v-model="goods.grouponExpire" type="number" min="1" max="168">
            <template slot="append">小时</template>
          </el-input>
        </el-form-item>
      </template>
    </el-form>
  </el-card>
</template>

<script>
export default {
  name: 'GrouponForm',
  props: {
    goods: {
      type: Object,
      default: () => ({})
    }
  }
}
</script>
```

**Step 2: Import and add GrouponForm to create.vue**

Add to template after goods basic info section:
```vue
<groupon-form :goods="goods" />
```

Add to script imports:
```javascript
import GrouponForm from '@/components/GrouponForm'

export default {
  components: {
    GrouponForm,
    // existing components
  }
  // existing code
}
```

**Step 3: Add validation rules in create.vue data**

```javascript
grouponPrice: [
  { required: true, message: '请输入拼团价格', trigger: 'blur' },
  { type: 'number', min: 0.01, message: '价格必须大于0', trigger: 'blur' }
],
grouponMember: [
  { required: true, message: '请选择成团人数', trigger: 'change' }
],
grouponExpire: [
  { required: true, message: '请输入有效期', trigger: 'blur' },
  { type: 'number', min: 1, max: 168, message: '有效期为1-168小时', trigger: 'blur' }
]
```

**Step 4: Test component in development**

Run: `cd litemall-admin && npm run dev`
Expected: Component renders without errors

**Step 5: Commit**

```bash
git add litemall-admin/src/components/GrouponForm.vue
git add litemall-admin/src/views/goods/create.vue
git commit -m "feat: add groupon configuration form to goods create page"
```

### Task 4.2: 商品编辑页面增加拼团配置表单

**Files:**
- Modify: `litemall-admin/src/views/goods/edit.vue`

**Step 1: Import and add GrouponForm to edit.vue**

Same changes as create.vue:
- Add component import
- Add to template
- Add validation rules

**Step 2: Load groupon data when page loads**

```javascript
created() {
  if (this.$route.query.id) {
    this.getInfo(this.$route.query.id)
  }
},
methods: {
  getInfo(id) {
    const that = this
    getInfo(id).then(response => {
      const data = response.data.data
      that.goods = {
        ...data.goods,
        isGrouponEnabled: data.goods.isGrouponEnabled || 0,
        grouponPrice: data.goods.grouponPrice,
        grouponMember: data.goods.grouponMember || 2,
        grouponExpire: data.goods.grouponExpire || 24
      }
      // existing code
    })
  }
}
```

**Step 3: Test component in development**

Run: `cd litemall-admin && npm run dev`
Expected: Component renders with existing groupon data

**Step 4: Commit**

```bash
git add litemall-admin/src/views/goods/edit.vue
git commit -m "feat: add groupon configuration form to goods edit page"
```

---

## Phase 5: 后端 API - 小程序

### Task 5.1: 增强 WxGoodsController detail 接口

**Files:**
- Modify: `litemall-wx-api/src/main/java/org/linlinjava/litemall/wx/web/WxGoodsController.java`

**Step 1: Add active groupon list to detail response**

```java
@GetMapping("detail")
public Object detail(@NotNull Integer id) {
    // existing code to get goods info

    // Add active groupon list if groupon enabled
    if (goods.getIsGrouponEnabled() != null && goods.getIsGrouponEnabled() == 1) {
        List<LitemallGroupon> activeGroupons = grouponService.queryActiveGrouponByGoodsId(id);
        result.put("activeGrouponList", activeGroupons);
        result.put("isGrouponEnabled", true);
        result.put("grouponPrice", goods.getGrouponPrice());
        result.put("grouponMember", goods.getGrouponMember());
        result.put("grouponExpire", goods.getGrouponExpire());
    } else {
        result.put("isGrouponEnabled", false);
        result.put("activeGrouponList", new ArrayList<>());
    }

    // existing code
    return ResponseUtil.ok(result);
}
```

**Step 2: Compile to verify**

Run: `cd litemall-wx-api && mvn compile`
Expected: BUILD SUCCESS

**Step 3: Commit**

```bash
git add litemall-wx-api/src/main/java/org/linlinjava/litemall/wx/web/WxGoodsController.java
git commit -m "feat: add groupon info to goods detail API"
```

### Task 5.2: 在 LitemallGrouponService 增加查询进行中拼团的方法

**Files:**
- Modify: `litemall-db/src/main/java/org/linlinjava/litemall/db/service/LitemallGrouponService.java`
- Modify: `litemall-db/src/main/java/org/linlinjava/litemall/db/dao/LitemallGrouponMapper.java`
- Modify: `litemall-db/src/main/resources/mapper/LitemallGrouponMapper.xml`

**Step 1: Add method signature to LitemallGrouponService.java**

```java
List<LitemallGroupon> queryActiveGrouponByGoodsId(Integer goodsId);
```

**Step 2: Add method signature to LitemallGrouponMapper.java**

```java
List<LitemallGroupon> queryActiveGrouponByGoodsId(Integer goodsId);
```

**Step 3: Add SQL to LitemallGrouponMapper.xml**

```xml
<select id="queryActiveGrouponByGoodsId" resultMap="BaseResultMap">
    SELECT *
    FROM litemall_groupon
    WHERE status = 1
      AND creator_user_time > DATE_SUB(NOW(), INTERVAL 24 HOUR)
      AND rules_id = #{goodsId}
      AND groupon_id = 0
    ORDER BY creator_user_time DESC
    LIMIT 3
</select>
```

**Step 4: Implement method in LitemallGrouponService.java**

```java
@Override
public List<LitemallGroupon> queryActiveGrouponByGoodsId(Integer goodsId) {
    LitemallGrouponExample example = new LitemallGrouponExample();
    example.createCriteria()
        .andStatusEqualTo((short) 1)
        .andRulesIdEqualTo(goodsId)
        .andGrouponIdEqualTo(0);
    example.setOrderByClause("creator_user_time DESC");
    List<LitemallGroupon> list = grouponMapper.selectByExample(example);
    // Filter by expire time in Java
    return list.stream()
        .filter(g -> {
            if (g.getCreatorUserTime() == null) return false;
            LocalDateTime expireTime = g.getCreatorUserTime().plusHours(24);
            return LocalDateTime.now().isBefore(expireTime);
        })
        .limit(3)
        .collect(Collectors.toList());
}
```

**Step 5: Compile to verify**

Run: `cd litemall-db && mvn compile`
Expected: BUILD SUCCESS

**Step 6: Commit**

```bash
git add litemall-db/src/main/java/org/linlinjava/litemall/db/service/LitemallGrouponService.java
git add litemall-db/src/main/java/org/linlinjava/litemall/db/dao/LitemallGrouponMapper.java
git add litemall-db/src/main/resources/mapper/LitemallGrouponMapper.xml
git commit -m "feat: add method to query active groupon by goods id"
```

### Task 5.3: 修改 WxOrderService 支持拼团订单提交

**Files:**
- Modify: `litemall-wx-api/src/main/java/org/linlinjava/litemall/wx/service/WxOrderService.java`

**Step 1: Modify submit method to handle groupon orders**

Locate the submit method and add groupon handling logic after line 300:

```java
// Handle groupon order
Integer grouponRulesId = JacksonUtil.parseInteger(body, "grouponRulesId");
Integer grouponLinkId = JacksonUtil.parseInteger(body, "grouponLinkId");

// For new groupon feature (not using groupon_rules table)
boolean isGrouponOrder = false;
if (grouponRulesId != null && grouponRulesId > 0) {
    // Check if grouponRulesId is actually a goods ID (new feature)
    LitemallGoods goods = goodsService.findById(grouponRulesId);
    if (goods != null && goods.getIsGrouponEnabled() != null && goods.getIsGrouponEnabled() == 1) {
        isGrouponOrder = true;

        // Validate groupon price
        if (goods.getGrouponPrice() == null) {
            return ResponseUtil.fail(402, "拼团价格未设置");
        }

        // Calculate groupon price for order
        BigDecimal grouponPrice = goods.getGrouponPrice();
        // Apply groupon price to order calculation
        // ... modify order price calculation logic
    }
}
```

**Step 2: Add groupon record creation after order creation**

After order is created successfully:

```java
// Create groupon record if this is a groupon order
if (isGrouponOrder) {
    LitemallGroupon groupon = new LitemallGroupon();
    groupon.setOrderId(order.getId());
    groupon.setUserId(userId);

    if (grouponLinkId != null && grouponLinkId > 0) {
        // Join existing groupon
        groupon.setGrouponId(grouponLinkId);
        LitemallGroupon creatorGroupon = grouponService.queryById(userId, grouponLinkId);
        if (creatorGroupon != null) {
            groupon.setCreatorUserId(creatorGroupon.getCreatorUserId());
            groupon.setCreatorUserTime(creatorGroupon.getCreatorUserTime());
        }
    } else {
        // Create new groupon
        groupon.setGrouponId(0);
        groupon.setCreatorUserId(userId);
        groupon.setCreatorUserTime(LocalDateTime.now());
    }

    groupon.setRulesId(grouponRulesId); // Use goodsId as rulesId
    groupon.setStatus((short) 0); // Unpaid
    grouponService.add(groupon);
}
```

**Step 3: Compile to verify**

Run: `cd litemall-wx-api && mvn compile`
Expected: BUILD SUCCESS

**Step 4: Commit**

```bash
git add litemall-wx-api/src/main/java/org/linlinjava/litemall/wx/service/WxOrderService.java
git commit -m "feat: add groupon order support in WxOrderService.submit"
```

---

## Phase 6: 前端 - 小程序商品详情页

### Task 6.1: 商品详情页增加拼团按钮

**Files:**
- Modify: `litemall-wx/pages/goods/goods.wxml`
- Modify: `litemall-wx/pages/goods/goods.js`
- Modify: `litemall-wx/pages/goods/goods.wxss`

**Step 1: Update WXML to add action buttons**

Add after price section:
```xml
<view class="action-bar">
  <view class="btn btn-single" bindtap="buySingle">
    <view class="btn-label">单独购买</view>
    <view class="btn-price">￥{{goods.retailPrice}}</view>
  </view>
  <view class="btn btn-groupon" bindtap="showGrouponModal" wx:if="{{goods.isGrouponEnabled}}">
    <view class="btn-label">拼团购买</view>
    <view class="btn-price">￥{{goods.grouponPrice}}</view>
  </view>
</view>

<!-- Groupon Modal -->
<view class="groupon-modal" hidden="{{!showGrouponModal}}">
  <view class="modal-mask" bindtap="hideGrouponModal"></view>
  <view class="modal-content">
    <view class="modal-title">选择拼团方式</view>

    <view class="groupon-option" bindtap="startGroupon">
      <view class="option-header">
        <view class="option-title">发起拼团</view>
        <view class="option-price">￥{{goods.grouponPrice}}</view>
      </view>
      <view class="option-desc">{{goods.grouponMember}}人成团，有效期{{goods.grouponExpire}}小时</view>
    </view>

    <view class="groupon-list" wx:if="{{activeGrouponList.length > 0}}">
      <view class="groupon-subtitle">参与拼团</view>
      <view class="groupon-item" wx:for="{{activeGrouponList}}" wx:key="id" bindtap="joinGroupon" data-id="{{item.id}}">
        <view class="item-left">
          <image class="avatar" src="{{item.creatorAvatar || '/static/images/default-avatar.png'}}" />
          <view class="item-info">
            <view class="item-nickname">{{item.creatorNickname || '用户'}}</view>
            <view class="item-progress">还差{{item.grouponMember - item.currentMember}}人成团</view>
          </view>
        </view>
        <view class="item-right">
          <view class="item-price">￥{{goods.grouponPrice}}</view>
          <view class="item-time">剩余{{item.remainingTime}}分钟</view>
        </view>
      </view>
    </view>

    <view class="modal-close" bindtap="hideGrouponModal">关闭</view>
  </view>
</view>
```

**Step 2: Update JS data and methods**

Add to data:
```javascript
showGrouponModal: false,
activeGrouponList: [],
```

Add methods:
```javascript
// Show groupon modal
showGrouponModal: function() {
  this.setData({
    showGrouponModal: true
  });
},

// Hide groupon modal
hideGrouponModal: function() {
  this.setData({
    showGrouponModal: false
  });
},

// Start groupon
startGroupon: function() {
  this.hideGrouponModal();
  wx.setStorageSync('grouponRulesId', this.data.goods.id);
  wx.setStorageSync('grouponLinkId', 0);
  this.navigateToCheckout();
},

// Join groupon
joinGroupon: function(e) {
  const grouponId = e.currentTarget.dataset.id;
  this.hideGrouponModal();
  wx.setStorageSync('grouponRulesId', this.data.goods.id);
  wx.setStorageSync('grouponLinkId', grouponId);
  this.navigateToCheckout();
},
```

**Step 3: Update WXSS for action bar and modal**

```css
.action-bar {
  position: fixed;
  bottom: 0;
  left: 0;
  right: 0;
  display: flex;
  background: #fff;
  padding: 10px;
  box-shadow: 0 -2px 10px rgba(0,0,0,0.1);
}

.btn {
  flex: 1;
  height: 48px;
  border-radius: 24px;
  display: flex;
  flex-direction: column;
  justify-content: center;
  align-items: center;
  margin: 0 5px;
}

.btn-single {
  background: #f5f5f5;
  color: #333;
}

.btn-groupon {
  background: linear-gradient(135deg, #ff4d4f, #ff7875);
  color: #fff;
}

.btn-label {
  font-size: 14px;
}

.btn-price {
  font-size: 18px;
  font-weight: bold;
  margin-top: 2px;
}

.groupon-modal {
  position: fixed;
  bottom: 0;
  left: 0;
  right: 0;
  top: 0;
  z-index: 1000;
}

.modal-mask {
  position: absolute;
  top: 0;
  left: 0;
  right: 0;
  bottom: 0;
  background: rgba(0,0,0,0.5);
}

.modal-content {
  position: absolute;
  bottom: 0;
  left: 0;
  right: 0;
  background: #fff;
  border-radius: 20px 20px 0 0;
  padding: 20px;
  max-height: 80vh;
  overflow-y: auto;
}

.modal-title {
  text-align: center;
  font-size: 18px;
  font-weight: bold;
  margin-bottom: 20px;
}

.groupon-option {
  background: linear-gradient(135deg, #ff4d4f, #ff7875);
  border-radius: 12px;
  padding: 20px;
  margin-bottom: 15px;
}

.option-header {
  display: flex;
  justify-content: space-between;
  align-items: center;
  margin-bottom: 10px;
}

.option-title {
  font-size: 18px;
  color: #fff;
  font-weight: bold;
}

.option-price {
  font-size: 24px;
  color: #fff;
  font-weight: bold;
}

.option-desc {
  font-size: 14px;
  color: rgba(255,255,255,0.9);
}

.groupon-subtitle {
  font-size: 16px;
  font-weight: bold;
  margin: 20px 0 10px;
}

.groupon-item {
  display: flex;
  justify-content: space-between;
  align-items: center;
  padding: 15px;
  background: #f9f9f9;
  border-radius: 8px;
  margin-bottom: 10px;
}

.item-left {
  display: flex;
  align-items: center;
}

.avatar {
  width: 40px;
  height: 40px;
  border-radius: 50%;
  margin-right: 10px;
}

.item-info {
  display: flex;
  flex-direction: column;
}

.item-nickname {
  font-size: 14px;
  margin-bottom: 5px;
}

.item-progress {
  font-size: 12px;
  color: #999;
}

.item-right {
  text-align: right;
}

.item-price {
  font-size: 18px;
  color: #ff4d4f;
  font-weight: bold;
  margin-bottom: 5px;
}

.item-time {
  font-size: 12px;
  color: #999;
}

.modal-close {
  text-align: center;
  padding: 15px;
  margin-top: 20px;
  background: #f5f5f5;
  border-radius: 8px;
  font-size: 16px;
}
```

**Step 4: Test in WeChat Developer Tools**

Run: Open litemall-wx in WeChat Developer Tools
Expected: Buttons display and modal opens/closes correctly

**Step 5: Commit**

```bash
git add litemall-wx/pages/goods/goods.wxml
git add litemall-wx/pages/goods/goods.js
git add litemall-wx/pages/goods/goods.wxss
git commit -m "feat: add groupon buttons and modal to goods detail page"
```

---

## Phase 7: 前端 - 小程序结算页面

### Task 7.1: 结算页面显示拼团优惠

**Files:**
- Modify: `litemall-wx/pages/checkout/checkout.wxml`
- Modify: `litemall-wx/pages/checkout/checkout.js`

**Step 1: Update WXML to show groupon discount**

Add after coupon item:
```xml
<view class="order-item" wx:if="{{grouponPrice > 0}}">
  <view class="l">
    <text class="name">拼团优惠</text>
  </view>
  <view class="r">
    <text class="txt discount">-￥{{grouponPrice}}元</text>
  </view>
</view>
```

**Step 2: Update JS to handle groupon price**

Add to data:
```javascript
grouponPrice: 0,
```

Modify getCheckoutInfo method to include groupon price:
```javascript
getCheckoutInfo: function() {
  let that = this;
  util.request(api.CartCheckout, {
    cartId: that.data.cartId,
    addressId: that.data.checkedAddress.id,
    couponId: that.data.couponId,
    grouponRulesId: that.data.grouponRulesId,
    grouponLinkId: that.data.grouponLinkId
  }).then(function(res) {
    if (res.errno === 0) {
      that.setData({
        grouponPrice: res.data.grouponPrice || 0
      });
    }
  });
}
```

**Step 3: Test in WeChat Developer Tools**

Run: Open litemall-wx in WeChat Developer Tools
Expected: Groupon discount shows when applicable

**Step 4: Commit**

```bash
git add litemall-wx/pages/checkout/checkout.wxml
git add litemall-wx/pages/checkout/checkout.js
git commit -m "feat: show groupon discount in checkout page"
```

---

## Phase 8: 测试与验证

### Task 8.1: 运行后端编译测试

**Files:**
- None (execution only)

**Step 1: Clean and compile all modules**

```bash
cd /Users/Seven/workspace/zzrc/litemall
mvn clean compile
```

Expected: BUILD SUCCESS for all modules

**Step 2: Run backend services**

```bash
java -Dfile.encoding=UTF-8 -jar litemall-all/target/litemall-all-0.1.0-exec.jar
```

Expected: Backend services start without errors

### Task 8.2: 运行前端开发服务器

**Files:**
- None (execution only)

**Step 1: Start admin frontend**

```bash
cd litemall-admin && npm run dev
```

Expected: Admin dashboard runs on http://localhost:9527

**Step 2: Verify groupon configuration in admin**

1. Navigate to 商品管理 > 商品管理
2. Click 创建商品
3. Verify "拼团设置" tab is visible
4. Test toggling groupon enabled switch
5. Test filling groupon fields

### Task 8.3: 测试完整拼团流程

**Files:**
- None (manual testing)

**Step 1: Configure a product for groupon**

1. Login to admin dashboard
2. Create or edit a product
3. Enable groupon and set price, member count, expire time
4. Save product

**Step 2: Test groupon purchase in mini program**

1. Open litemall-wx in WeChat Developer Tools
2. Navigate to product detail page
3. Verify both "单独购买" and "拼团购买" buttons display
4. Click "拼团购买" button
5. Verify modal opens with options
6. Test "发起拼团" option
7. Verify checkout page shows groupon price
8. Complete order submission

**Step 3: Test joining existing groupon**

1. Create a new groupon order (don't complete payment)
2. Use a different user account
3. Navigate to same product
4. Click "拼团购买"
5. Verify active groupon list shows the created groupon
6. Click to join the groupon
7. Verify checkout page shows groupon price

**Step 4: Verify final commit**

```bash
git status
git log --oneline -10
```

Expected: All changes committed with clear commit messages

---

## Phase 9: 文档更新

### Task 9.1: 更新 AGENTS.md

**Files:**
- Modify: `AGENTS.md`

**Step 1: Add groupon feature notes to AGENTS.md**

Add after "前端端口" section:
```markdown
## 拼团功能

### 配置说明
- 商品管理页面可配置拼团：开启/关闭、拼团价格、成团人数、有效期
- 拼团数据存储在 `litemall_groupon` 表
- 发起拼团：`groupon_id = 0`，参与拼团：`groupon_id = 发起人ID`

### API 接口
- GET /wx/goods/detail - 商品详情（返回拼团信息）
- POST /wx/order/submit - 提交订单（支持 grouponRulesId 和 grouponLinkId 参数）
- GET /wx/groupon/list - 拼团规则列表
- GET /wx/groupon/detail - 拼团活动详情
- GET /wx/groupon/join - 参与拼团
- GET /wx/groupon/my - 我的拼团

### 状态说明
- 拼团状态：0=未支付，1=进行中，2=成功，3=失败
- 拼团规则状态：0=正常上线，1=到期自动下线，2=管理手动下线
```

**Step 2: Commit**

```bash
git add AGENTS.md
git commit -m "docs: add groupon feature documentation to AGENTS.md"
```

---

## Implementation Notes

### Important Considerations

1. **Transaction Management**: Ensure order creation and groupon record creation are in the same transaction
2. **Concurrency**: Use database locking or application-level locking to prevent race conditions in groupon joining
3. **Validation**: Always validate groupon eligibility before allowing order submission
4. **State Management**: Ensure groupon status updates are atomic and consistent
5. **Backward Compatibility**: Keep existing groupon_rules functionality intact

### Testing Checklist

- [ ] Product groupon configuration saves correctly
- [ ] Groupon buttons display on product detail page
- [ ] Groupon modal opens and closes correctly
- [ ] Starting a groupon creates correct records
- [ ] Joining a groupon works correctly
- [ ] Groupon price is applied in checkout
- [ ] Groupon status updates on payment
- [ ] Backend services compile and start without errors
- [ ] Frontend components render without errors

### Rollback Plan

If issues arise:
1. Database: Execute `ALTER TABLE litemall_goods DROP COLUMN is_groupon_enabled, DROP COLUMN groupon_price, DROP COLUMN groupon_member, DROP COLUMN groupon_expire;`
2. Code: Git revert to commit before feature implementation
3. Frontend: Remove added components and revert changes

---

## Next Steps After Implementation

1. Add groupon activity list page
2. Add groupon detail page
3. Add "My Groupon" page
4. Implement groupon sharing functionality
5. Add groupon timeout task
6. Add admin groupon management interface
7. Add groupon statistics and reports
