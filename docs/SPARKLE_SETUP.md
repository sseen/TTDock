# Sparkle 自动更新集成指南

## 概述

本文档记录了 TTDock 集成 Sparkle 自动更新框架的步骤。

---

## 步骤 1：在 Xcode 中添加 Sparkle 依赖

1. 打开 Xcode 项目
2. **File → Add Package Dependencies...**
3. 输入 URL：`https://github.com/sparkle-project/Sparkle`
4. 选择版本 **2.x**（推荐 Up to Next Major Version）
5. 点击 **Add Package**

---

## 步骤 2：配置 Info.plist

在 Xcode 中 **Target → Build Settings → Info.plist** 添加以下键：

| 键 | 说明 | 示例值 |
|---|---|---|
| `SUFeedURL` | appcast.xml 的 URL | `https://raw.githubusercontent.com/<your-github-username>/TTDock/main/appcast.xml` |
| `SUPublicEDKey` | EdDSA 公钥（步骤 3 生成） | `xxxxx...` |

> **说明**：官方版本的 Releases 与 `appcast.xml` 均托管在 [`sseen/TTDock`](https://github.com/sseen/TTDock)（`https://raw.githubusercontent.com/sseen/TTDock/main/appcast.xml`）。Fork 或自建分发时请替换为你自己的仓库地址。

---

## 步骤 3：生成 EdDSA 密钥对（仅首次）

构建项目后，在终端运行：

```bash
# 查找 generate_keys 工具
find ~/Library/Developer/Xcode/DerivedData -name "generate_keys" -type f 2>/dev/null | head -1

# 运行工具生成密钥
/path/to/generate_keys
```

**输出示例：**
```
A network request is required to access data from the keychain. Do you want to allow this? [Y/n]
Private key successfully generated and stored in Keychain.
Public key: xxxxx...
Add the public key to your app's Info.plist as the value for the SUPublicEDKey key.
```

将输出的**公钥**添加到 Info.plist 的 `SUPublicEDKey` 键。

---

## 步骤 4：发布新版本

### 4.1 打包 DMG

```bash
create-dmg \
  --volname "TTDock" \
  --window-pos 200 120 \
  --window-size 600 400 \
  --icon-size 100 \
  --icon "TTDock.app" 150 190 \
  --app-drop-link 450 190 \
  "./build/TTDock.dmg" \
  "/path/to/TTDock.app"
```

### 4.2 签名 DMG

```bash
# 查找 sign_update 工具
find ~/Library/Developer/Xcode/DerivedData -name "sign_update" -type f 2>/dev/null | head -1

# 签名
/path/to/sign_update ./build/TTDock.dmg
```

**输出示例：**
```
sparkle:edSignature="xxxxx..." length="1234567"
```

### 4.3 上传到 GitHub Releases

1. 在 GitHub 仓库创建新 Release
2. 上传 TTDock.dmg
3. 记录下载 URL：`https://github.com/<your-github-username>/TTDock/releases/download/v1.0.0/TTDock.dmg`

### 4.4 更新 appcast.xml

编辑 `appcast.xml`，更新以下内容：

```xml
<item>
    <title>Version 1.0.1</title>
    <sparkle:version>32</sparkle:version>
    <sparkle:shortVersionString>1.0.1</sparkle:shortVersionString>
    <enclosure 
        url="https://github.com/<your-github-username>/TTDock/releases/download/v1.0.1/TTDock.dmg"
        sparkle:edSignature="上面签名输出的值"
        length="DMG文件大小(字节)"
        type="application/octet-stream"
    />
</item>
```

### 4.5 推送 appcast.xml

```bash
git add appcast.xml
git commit -m "📦 release: update appcast for v1.0.1"
git push
```

---

## 相关文件

| 文件 | 说明 |
|---|---|
| `appcast.xml` | 更新信息 XML（需托管到可访问的 URL） |
| `scripts/sparkle_release.sh` | 发布辅助脚本 |
| `TTDock/AppDelegate.swift` | 已集成 Sparkle 代码 |

---

## 测试

1. 在 Xcode 中构建运行
2. 点击状态栏图标 → **检查更新...**
3. 如果 `appcast.xml` 中有更高版本，会提示更新

---

## 参考链接

- [Sparkle 官方文档](https://sparkle-project.org/documentation/)
- [Sparkle GitHub](https://github.com/sparkle-project/Sparkle)
