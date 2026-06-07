# delete-chat Skill

Claude Code 对话管理工具，用于浏览和清理本地存储的对话记录。

## 功能

- ✅ 列出所有本地对话及其标题和元数据
- ✅ 按项目筛选对话
- ✅ 查看单个对话的详细信息
- ✅ 单独删除指定对话
- ✅ 批量删除多个对话

## 对话存储位置

Claude Code 对话存储在：
```
~/.claude/projects/
├── {项目路径编码}/
│   ├── {uuid}.jsonl      # 对话文件
│   └── {uuid}/           # 对话相关数据
```

## 使用方法

### 方式一：使用 Skill

在 Claude Code 中直接调用 skill：

```
/delete-chat list
/delete-chat show <uuid>
/delete-chat delete <uuid>
```

### 方式二：使用 PowerShell 脚本

运行 `delete-chat-manager.ps1` 脚本：

```powershell
# 列出所有对话
.\delete-chat-manager.ps1 list

# 按项目筛选
.\delete-chat-manager.ps1 list zuoye

# 查看对话详情
.\delete-chat-manager.ps1 show 471cc766-147a-42b8-92e9-f25f6db307e3

# 删除单个对话
.\delete-chat-manager.ps1 delete 471cc766-147a-42b8-92e9-f25f6db307e3

# 批量删除对话
.\delete-chat-manager.ps1 batch uuid1,uuid2,uuid3

# 显示帮助
.\delete-chat-manager.ps1 help
```

## 输出示例

```
========================================
  Claude Code Chat List
========================================

Project: C--D-pan-temp-zuoye
   ----------------------------------------
   [1] 471cc766-147a-42b8-92e9-f25f6db307e3
       Title: Check Claude Code Python environment
       Time: 2026-06-06 17:09  Size: 138.7KB

Project: C--D-pan-temp-zuoye-wulianwang
   ----------------------------------------
   [1] dca60b88-c0fc-4330-a1ef-cd9007001493
       Title: IoT与工业工程论文选题规划
       Time: 2026-06-06 23:13  Size: 1451.8KB

========================================
  Total: 12 chats
========================================
```

## 注意事项

1. **删除操作不可恢复**：删除对话后无法通过 `resume` 恢复
2. **确认机制**：所有删除操作都需要用户确认
3. **当前对话**：正在进行的对话不应被删除
4. **批量删除**：支持一次删除多个对话，用逗号分隔 UUID

## 文件结构

```
delete-chat/
├── SKILL.md           # Skill 定义文件
├── README.md          # 本文件
└── delete-chat-manager.ps1  # PowerShell 管理脚本
```

## 技术细节

- 对话文件格式：JSONL（每行一个 JSON 对象）
- 对话标题：存储在 `type: "ai-title"` 的记录中
- 首条消息：存储在第一条 `type: "user"` 的记录中
- 项目目录名：工作目录路径的编码（如 `C--D-pan-temp-zuoye`）
