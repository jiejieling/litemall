# litemall 编码指南

## 项目概览

litemall 是一个小型电商系统，采用 Spring Boot + Vue + 微信小程序技术栈。项目理念是"小而美"：技术简单、架构清晰、安全可用。

主要模块：
- `litemall-core`：核心工具类
- `litemall-db`：数据库访问层
- `litemall-wx-api`：微信小程序后端 API
- `litemall-admin-api`：管理后台后端 API
- `litemall-all`：后端聚合模块
- `litemall-admin`：管理后台前端（Vue + Element UI）
- `litemall-vue`：轻商城前端（Vue + Vant）
- `litemall-wx`：微信小程序前端

## 构建命令

### Java 后端
```bash
# 完整构建
mvn install
mvn clean package

# 运行单个测试
mvn test -Dtest=ClassName

# 运行后端服务
java -Dfile.encoding=UTF-8 -jar litemall-all/target/litemall-all-0.1.0-exec.jar
```

### 管理后台前端（litemall-admin）
```bash
cd litemall-admin

# 开发模式
npm run dev

# 构建
npm run build
npm run build:prod

# 代码检查
npm run lint

# 单元测试
npm run test:unit

# 运行单个测试
npm run test:unit -- --testNamePattern="testName"
```

### 轻商城前端（litemall-vue）
```bash
cd litemall-vue

# 开发模式
npm run dev

# 构建
npm run build
npm run build:prod

# 代码检查
npm run lint
```

## 代码风格规范

### Java 后端

**缩进与格式**
- 使用 4 空格缩进
- 每行最大长度 120 字符
- 左大括号不换行

**命名规范**
- 类名：PascalCase，如 `WxAuthController`
- 方法名：驼峰命名，动词开头，如 `loginByWeixin`, `getUserInfo`
- 变量名：驼峰命名，如 `userName`, `userId`
- 常量名：全大写下划线分隔，如 `MAX_RETRY_COUNT`
- 包名：全小写，如 `org.linlinjava.litemall.wx.web`

**导入顺序**
1. JDK 标准库
2. 第三方库
3. 项目内部包
4. 同包内的类（可选）

**错误处理**
- 统一使用 `ResponseUtil` 工具类返回响应
- 成功：`ResponseUtil.ok()` 或 `ResponseUtil.ok(data)`
- 列表：`ResponseUtil.okList(list)`
- 参数错误：`ResponseUtil.badArgument()`
- 参数值错误：`ResponseUtil.badArgumentValue()`
- 未登录：`ResponseUtil.unlogin()`
- 自定义错误：`ResponseUtil.fail(errno, errmsg)`

**注释**
- 类注释使用 Javadoc 格式，说明类的用途
- 方法注释说明参数、返回值、业务逻辑
- 代码注释使用中文

**日志**
- 使用 `LogFactory.getLog(ClassName.class)` 创建 logger
- 不同级别日志：logger.info(), logger.error(), logger.debug()
- 异常信息记录包含堆栈跟踪

### Vue 前端

**组件规范**
- 组件名使用 PascalCase，如 `Dashboard`
- 组件文件使用 kebab-case，如 `dashboard/index.vue`
- 使用单引号
- 使用 2 空格缩进
- 结尾不使用分号

**命名规范**
- 组件：PascalCase，如 `UserCard`
- 变量/函数：驼峰命名，如 `getUserInfo`, `userList`
- 常量：全大写下划线分隔，如 `MAX_RETRY_COUNT`
- CSS 类名：kebab-case，如 `user-card-wrapper`

**导入顺序**
1. Vue 核心
2. 第三方库
3. 项目内部组件
4. API 调用
5. 工具函数

**代码风格**
- 遵循 ESLint 规则（见 `.eslintrc.js`）
- 使用 `export default` 导出组件
- `data()` 返回对象包含响应式数据
- `methods` 包含方法
- `computed` 包含计算属性
- `watch` 包含监听器

**组件模板**
- 使用语义化 HTML 标签
- 样式使用 SCSS 或 CSS
- 作用域样式使用 `scoped`

## 技术选型原则

- 优先使用项目已采用的技术栈，避免引入新依赖
- 功能简单时自己实现 util 类，不引入额外库
- 保持简单性，避免过度设计
- 优先考虑技术广度而非深度

## API 设计规范

**请求格式**
- GET 请求使用查询参数
- POST/PUT 请求使用 JSON body
- JSON 字段名使用驼峰命名

**响应格式**
```json
{
  "errno": 0,
  "errmsg": "成功",
  "data": {}
}
```

错误码规范：
- 0：成功
- 401：参数错误
- 402：参数值错误
- 501：未登录
- 502：系统内部错误
- 503：业务不支持
- 504：更新数据失效
- 505：更新数据失败
- 6xx：小商场业务错误
- 7xx：管理后台业务错误

## 数据库规范

- 表名使用前缀 `litemall_`，如 `litemall_user`
- 字段名使用下划线分隔，如 `user_id`, `created_at`
- 主键统一为 `id`
- 必须有 `add_time` 和 `update_time` 字段
- 逻辑删除使用 `deleted` 字段

## 测试规范

- 测试类与被测试类同包，放在 `src/test/java` 下
- 测试方法以 `test` 开头
- 单元测试不依赖外部服务
- 集成测试使用 `@SpringBootTest`

## 提交代码前检查

1. 运行代码检查：`npm run lint` (Vue) 或手动检查 Java 代码
2. 运行单元测试：`npm run test:unit`
3. 确保 Java 代码编译通过：`mvn clean compile`
4. 检查新增功能是否影响现有功能

## 常见问题

**如何运行单个 Java 测试**
```bash
mvn test -Dtest=ClassName
```

**如何运行单个 Vue 测试**
```bash
npm run test:unit -- --testNamePattern="testName"
```

**后端端口**
- 管理后台后端：8080
- 微信小程序后端：8081
- 管理后台前端：9527
- 轻商城前端：6255
