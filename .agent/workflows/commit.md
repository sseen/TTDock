---
description: 使用 Gemini 3 Flash 模型分析暂存区变更并生成规范的 commit message
---

# Commit Message 生成工作流

本工作流会分析 Git 暂存区的变更，使用 Gemini 3 Flash 模型生成规范格式的 commit message。

## 提交格式规范

**格式**: 
- `emoji + en（英文单词） + 日文描述`
- (ひらがな読み)
- <Chinaese translation>
- <English translation>

**类型列表**:
- ✨ add - 新增功能/文件
- 🛠 fix - 修复问题
- ⚙️ refactor - 重构代码
- 🧹 chore - 杂项任务（依赖更新、配置调整等）
- 📚 docs - 文档更新
- 🎨 style - 代码格式/样式调整
- ⚡️ perf - 性能优化
- 🧪 test - 测试相关
- 🔧 config - 配置文件修改


## 执行步骤

### 1. 查看暂存区变更
// turbo
```bash
git diff --cached --stat
```

### 2. 查看详细变更内容（仅分析用）
// turbo
```bash
git diff --cached
```

### 3. 分析变更并生成 commit message

根据上述变更内容，使用 **Gemini 3 Flash** 模型分析并生成符合规范的 commit message：

- 分析变更的文件和代码
- 识别变更类型（add/fix/refactor/chore/docs 等）
- 生成简洁明了的日文描述
- 输出格式：
- `emoji + en（英文单词） + 日文描述`
- (ひらがな読み)
- <Chinaese translation>
- <English translation>

**注意**：此步骤仅分析和生成 message，不执行 commit。

### 4. 执行 Commit（需用户确认）

生成 message 后，询问用户是否执行 commit：

```bash
git commit -m "生成的commit message"
```

## 配置说明

- **模型**: Gemini 3 Flash（指定使用此模型进行分析）
- **模式**: 仅分析暂存区变更，不自动 commit
- **输出**: 生成规范格式的 commit message 供用户确认