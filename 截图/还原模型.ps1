$ErrorActionPreference = 'Stop'
$folder = Split-Path -Parent $MyInvocation.MyCommand.Path
$manifest = Get-Content -LiteralPath (Join-Path $folder '还原校验.json') -Raw -Encoding UTF8 | ConvertFrom-Json
foreach ($entry in $manifest) {
    $target = Join-Path $folder $entry.file
    if (Test-Path -LiteralPath $target) {
        throw "目标文件已存在：$target"
    }
    $output = [System.IO.File]::Create($target)
    try {
        foreach ($part in $entry.parts) {
            $partPath = Join-Path $folder $part.file
            $actualPartHash = (Get-FileHash -LiteralPath $partPath -Algorithm SHA256).Hash.ToLowerInvariant()
            if ($actualPartHash -ne $part.sha256) { throw "分段校验失败：$partPath" }
            $input = [System.IO.File]::OpenRead($partPath)
            try { $input.CopyTo($output) }
            finally { $input.Dispose() }
        }
    }
    finally { $output.Dispose() }
    $actualHash = (Get-FileHash -LiteralPath $target -Algorithm SHA256).Hash.ToLowerInvariant()
    if ($actualHash -ne $entry.sha256) { throw "还原文件校验失败：$target" }
    Write-Output "已还原：$target"
}
