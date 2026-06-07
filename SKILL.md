---
name: delete-chat
description: 管理本地 Claude Code 对话 - 列出所有对话、查看对话详情、单独删除或批量删除对话。使用此 skill 可以浏览和清理无效的对话记录。
---

# Claude Code 对话管理工具

使用此 skill 来管理本地存储的 Claude Code 对话记录。

## 功能概述

- 列出所有本地对话及其标题和元数据
- 查看单个对话的详细信息
- 单独删除指定对话
- 批量删除多个对话
- 按项目或时间筛选对话

## 对话存储结构

Claude Code 对话存储在以下位置：

```
~/.claude/projects/
├── {项目路径编码}/
│   ├── {uuid}.jsonl          # 对话文件
│   ├── {uuid}/               # 对话相关数据
│   │   └── subagents/        # 子代理记录
│   └── memory/               # 项目记忆
```

- 项目目录名是工作目录路径的编码（如 `C--D-pan-temp-zuoye`）
- 对话文件是 JSONL 格式，每行一个 JSON 对象
- 对话标题存储在 `type: "ai-title"` 的记录中

## 工作流程

### 1. 列出所有对话

当用户要求查看对话时，执行以下步骤：

1. 扫描 `~/.claude/projects/` 目录
2. 读取每个 `.jsonl` 文件的元数据：
   - 提取 `ai-title` 记录获取对话标题
   - 提取第一条 `user` 类型记录获取初始问题
   - 获取文件的最后修改时间
   - 获取文件大小
3. 按项目分组显示对话列表

**输出格式：**

```
=== 对话列表 ===

📁 项目: C:\D_pan\temp_zuoye
  [1] UUID: 471cc766-147a-42b8-92e9-f25f6db307e3
      标题: Check Claude Code Python environment
      首条消息: 帮我查看Claudecode全局python运行环境
      时间: 2026-06-06 07:38
      大小: 24.5 KB

  [2] UUID: ...
      ...

📁 项目: C:\D_pan\temp_zuoye\wulianwang
  ...
```

### 2. 查看对话详情

当用户想查看某个对话的详细信息时：

1. 读取指定的 `.jsonl` 文件
2. 提取关键信息：
   - 对话标题
   - 创建时间
   - 最后活跃时间
   - 消息数量
   - 使用的模型
   - 首条和末条用户消息摘要

**输出格式：**

```
=== 对话详情 ===

UUID: 471cc766-147a-42b8-92e9-f25f6db307e3
标题: Check Claude Code Python environment
项目: C:\D_pan\temp_zuoye
创建时间: 2026-06-06 07:38:50
最后活跃: 2026-06-06 07:46:38
消息数: 42
模型: mimo-v2.5-pro

首条消息:
  帮我查看Claudecode全局python运行环境

最后消息:
  已完成设置。今后每次完成任务后，我会使用中文进行总结回顾。
```

### 3. 删除对话

#### 单独删除

当用户指定删除某个对话时：

1. 确认要删除的对话 UUID
2. 显示对话标题和首条消息供确认
3. 用户确认后执行删除：
   - 删除 `{uuid}.jsonl` 文件
   - 删除 `{uuid}/` 目录（如果存在）
4. 报告删除结果

#### 批量删除

当用户要求批量删除时：

1. 显示可删除的对话列表（带编号）
2. 用户指定要删除的对话（支持格式）：
   - 单个：`1`, `3`, `5`
   - 范围：`1-5`
   - 多个：`1,3,5-8`
   - 全部：`all`
3. 显示将要删除的对话列表，请求最终确认
4. 执行删除操作
5. 报告删除结果（成功/失败数量）

**确认提示格式：**

```
⚠️ 即将删除以下对话：

  [1] Check Claude Code Python environment (471cc766...)
  [3] Python环境配置问题 (dca60b88...)

共 2 个对话将被永久删除。确认删除？(y/n):
```

### 4. 筛选对话

支持以下筛选方式：

- **按项目筛选**：指定项目路径或路径关键词
- **按时间筛选**：今天、本周、本月、指定日期范围
- **按大小筛选**：大于/小于指定大小

## 实现指南

### 读取对话标题

```powershell
# 辅助函数：提取 JSON 字段值
function Get-JsonValue {
    param($Line, $Key)
    $regex = '"' + $Key + '"\s*:\s*"([^"]*)"'
    if ($Line -match $regex) {
        return $matches[1]
    }
    return $null
}

# 从 JSONL 文件提取 ai-title
$jsonlFile = "对话文件路径"
$title = "无标题"

Get-Content -Path $jsonlFile -First 30 | ForEach-Object {
    if ($_.Contains('ai-title')) {
        $val = Get-JsonValue -Line $_ -Key "aiTitle"
        if ($val) { $title = $val }
    }
}

Write-Output "标题: $title"
```

### 读取首条用户消息

```powershell
# 从 JSONL 文件提取首条 user 消息
$jsonlFile = "对话文件路径"
$firstMsg = $null

Get-Content -Path $jsonlFile -First 50 | ForEach-Object {
    if ($null -eq $firstMsg -and $_.Contains('"type":"user"')) {
        if ($_.Contains('"role":"user"')) {
            $val = Get-JsonValue -Line $_ -Key "content"
            if ($val) { $firstMsg = $val }
        }
    }
}

Write-Output "首条消息: $firstMsg"
```

### 删除对话文件

```powershell
# 删除对话文件和相关目录
$uuid = "对话UUID"
$projectPath = "项目目录路径"

# 删除 JSONL 文件
Remove-Item -Path "$projectPath\$uuid.jsonl" -Force

# 删除对话目录（如果存在）
$chatDir = Join-Path $projectPath $uuid
if (Test-Path $chatDir) {
    Remove-Item -Path $chatDir -Recurse -Force
}
```

## 用户交互原则

1. **安全第一**：删除操作必须经过用户确认
2. **信息充分**：显示足够的信息帮助用户识别对话
3. **操作可逆**：在确认前显示将要执行的操作
4. **错误处理**：优雅处理文件不存在或权限问题
5. **批量效率**：支持灵活的批量选择语法

## 使用示例

用户可以这样使用此 skill：

- `/delete-chat` - 列出所有对话
- `/delete-chat list` - 列出所有对话
- `/delete-chat list zuoye` - 列出包含 "zuoye" 的项目对话
- `/delete-chat show <uuid>` - 查看对话详情
- `/delete-chat delete <uuid>` - 删除指定对话（按 UUID）
- `/delete-chat del <序号>` - 删除指定对话（按序号）
- `/delete-chat del 1,3,5` - 批量删除多个对话（按序号）
- `/delete-chat del 1-5` - 删除序号 1 到 5 的对话

## 示例脚本

完整的 PowerShell 脚本示例见 `delete-chat-manager.ps1`，用法：

```powershell
# 列出所有对话
.\delete-chat-manager.ps1 list

# 按项目筛选
.\delete-chat-manager.ps1 list zuoye

# 查看对话详情
.\delete-chat-manager.ps1 show 471cc766-147a-42b8-92e9-f25f6db307e3

# 按序号删除单个对话
.\delete-chat-manager.ps1 del 3

# 按序号批量删除
.\delete-chat-manager.ps1 del 1,3,5

# 按序号范围删除
.\delete-chat-manager.ps1 del 1-5

# 混合格式删除
.\delete-chat-manager.ps1 del 1,3-5,8

# 按 UUID 删除
.\delete-chat-manager.ps1 delete 471cc766-147a-42b8-92e9-f25f6db307e3

# 显示帮助
.\delete-chat-manager.ps1 help
```

## 注意事项

1. 删除操作不可恢复，务必确认后再执行
2. 当前正在进行的对话不应被删除
3. 大批量删除时建议分批进行
4. 删除后无法通过 `resume` 恢复对话
