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
