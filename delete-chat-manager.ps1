# Claude Code Chat Manager
param(
    [Parameter(Position=0)]
    [string]$Action = "list",
    [Parameter(Position=1)]
    [string]$Target = ""
)

$claudePath = "$env:USERPROFILE\.claude\projects"

function Get-JsonValue {
    param($Line, $Key)
    $regex = '"' + $Key + '"\s*:\s*"([^"]*)"'
    if ($Line -match $regex) {
        return $matches[1]
    }
    return $null
}

function Get-ChatInfo {
    param($FilePath)
    $uuid = [System.IO.Path]::GetFileNameWithoutExtension($FilePath)
    $title = "No title"
    $firstMsg = ""
    Get-Content -Path $FilePath -First 50 | ForEach-Object {
        if ($_.Contains('ai-title')) {
            $val = Get-JsonValue -Line $_ -Key "aiTitle"
            if ($val) { $title = $val }
        }
        if ($null -eq $firstMsg -and $_.Contains('"type":"user"')) {
            if ($_.Contains('"role":"user"')) {
                $val = Get-JsonValue -Line $_ -Key "content"
                if ($val) { $firstMsg = $val }
            }
        }
    }
    if ($firstMsg.Length -gt 60) {
        $firstMsg = $firstMsg.Substring(0, 57) + "..."
    }
    $fileInfo = Get-Item $FilePath
    return @{
        UUID = $uuid
        Title = $title
        FirstMessage = $firstMsg
        LastModified = $fileInfo.LastWriteTime
        SizeKB = [math]::Round($fileInfo.Length / 1KB, 1)
        FilePath = $FilePath
    }
}

function Get-ChatList {
    param($Filter = "")
    $allChats = @()
    $index = 1
    Get-ChildItem -Path $claudePath -Directory | ForEach-Object {
        $projectName = $_.Name
        $projectDir = $_.FullName
        if ($Filter -and $projectName -notlike "*$Filter*") {
            return
        }
        Get-ChildItem -Path $projectDir -Filter "*.jsonl" | ForEach-Object {
            $info = Get-ChatInfo -FilePath $_.FullName
            $allChats += @{
                Index = $index
                UUID = $info.UUID
                Title = $info.Title
                Project = $projectName
                FilePath = $_.FullName
                DirPath = Join-Path $projectDir $info.UUID
                SizeKB = $info.SizeKB
            }
            $index++
        }
    }
    return $allChats
}

function List-Chats {
    param($Filter = "")
    Write-Host ""
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "  Claude Code Chat List" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
    $globalIndex = 1
    Get-ChildItem -Path $claudePath -Directory | ForEach-Object {
        $projectName = $_.Name
        $projectDir = $_.FullName
        if ($Filter -and $projectName -notlike "*$Filter*") {
            return
        }
        $chatFiles = Get-ChildItem -Path $projectDir -Filter "*.jsonl"
        if ($chatFiles.Count -gt 0) {
            Write-Host ""
            Write-Host "Project: $projectName" -ForegroundColor Green
            Write-Host "   ----------------------------------------" -ForegroundColor DarkGray
            foreach ($file in $chatFiles) {
                $info = Get-ChatInfo -FilePath $file.FullName
                Write-Host "   [$globalIndex] $($info.UUID)" -ForegroundColor White
                Write-Host "       Title: $($info.Title)" -ForegroundColor Yellow
                if ($info.FirstMessage) {
                    Write-Host "       Message: $($info.FirstMessage)" -ForegroundColor Gray
                }
                Write-Host "       Time: $($info.LastModified.ToString('yyyy-MM-dd HH:mm'))  Size: $($info.SizeKB)KB" -ForegroundColor DarkCyan
                Write-Host ""
                $globalIndex++
            }
        }
    }
    Write-Host "========================================" -ForegroundColor Cyan
    Write-Host "  Total: $($globalIndex - 1) chats" -ForegroundColor Cyan
    Write-Host "========================================" -ForegroundColor Cyan
}

function Remove-ByIndex {
    param($IndexSpec)
    $allChats = Get-ChatList
    $indicesToDelete = @()
    foreach ($part in $IndexSpec -split ',') {
        $part = $part.Trim()
        if ($part -match '^\d+$') {
            $indicesToDelete += [int]$part
        } elseif ($part -match '^(\d+)\s*-\s*(\d+)$') {
            $start = [int]$matches[1]
            $end = [int]$matches[2]
            $start..$end | ForEach-Object { $indicesToDelete += $_ }
        }
    }
    $indicesToDelete = $indicesToDelete | Sort-Object -Unique
    $chatsToDelete = @()
    foreach ($idx in $indicesToDelete) {
        $chat = $allChats | Where-Object { $_.Index -eq $idx }
        if ($chat) {
            $chatsToDelete += $chat
        }
    }
    if ($chatsToDelete.Count -eq 0) {
        Write-Host "No valid chat indices found" -ForegroundColor Red
        return
    }
    Write-Host ""
    Write-Host "Warning: About to delete chats:" -ForegroundColor Yellow
    Write-Host "----------------------------------------" -ForegroundColor DarkGray
    foreach ($chat in $chatsToDelete) {
        Write-Host "   [$($chat.Index)] $($chat.Title) ($($chat.UUID))" -ForegroundColor White
    }
    Write-Host "----------------------------------------" -ForegroundColor DarkGray
    Write-Host "Total: $($chatsToDelete.Count) chats will be deleted" -ForegroundColor Yellow
    Write-Host ""
    $confirm = Read-Host "Confirm delete? (y/n)"
    if ($confirm -eq 'y' -or $confirm -eq 'Y') {
        $deleted = 0
        foreach ($chat in $chatsToDelete) {
            Remove-Item -Path $chat.FilePath -Force
            if (Test-Path $chat.DirPath) {
                Remove-Item -Path $chat.DirPath -Recurse -Force
            }
            $deleted++
        }
        Write-Host "Deleted $deleted chats successfully" -ForegroundColor Green
    } else {
        Write-Host "Delete cancelled" -ForegroundColor Red
    }
}

switch ($Action.ToLower()) {
    "list" {
        List-Chats -Filter $Target
    }
    "del" {
        if (-not $Target) {
            Write-Host "Please provide index (e.g., 1,3,5 or 1-5)" -ForegroundColor Red
        } else {
            Remove-ByIndex -IndexSpec $Target
        }
    }
    "help" {
        Write-Host ""
        Write-Host "Claude Code Chat Manager" -ForegroundColor Cyan
        Write-Host "========================" -ForegroundColor Cyan
        Write-Host ""
        Write-Host "Usage:" -ForegroundColor Yellow
        Write-Host "  .\delete-chat-manager.ps1 list [filter]  - List all chats" -ForegroundColor White
        Write-Host "  .\delete-chat-manager.ps1 del <spec>     - Delete by index" -ForegroundColor White
        Write-Host "  .\delete-chat-manager.ps1 help           - Show help" -ForegroundColor White
        Write-Host ""
        Write-Host "Delete examples:" -ForegroundColor Yellow
        Write-Host "  .\delete-chat-manager.ps1 del 3          - Delete chat #3" -ForegroundColor Gray
        Write-Host "  .\delete-chat-manager.ps1 del 1,3,5      - Delete chats #1, #3, #5" -ForegroundColor Gray
        Write-Host "  .\delete-chat-manager.ps1 del 1-5        - Delete chats #1 through #5" -ForegroundColor Gray
        Write-Host ""
    }
    default {
        & "$PSCommandPath" help
    }
}
