# Android 出包：Godot 导出（不签名）+ zipalign + apksigner 签名
#
# 用法（PowerShell 5.1）：
#   powershell -ExecutionPolicy Bypass -File D:\Projects\z-world\godot\tools\build_android.ps1
#   powershell ... -File ... -Out D:\Projects\z-world\godot\build\zworld.apk
#
# 为什么不在编辑器里填密钥：密钥库路径和口令不进仓库（.keys/ 已 gitignore），
# 由本脚本从 .keys\password.txt 读口令，签名这一步自己做。

param(
    [string]$Out = "D:\Projects\z-world\godot\build\zworld.apk"
)

$ErrorActionPreference = 'Continue'
$proj = 'D:\Projects\z-world\godot'
$keys = 'D:\Projects\z-world\.keys'
$jdk = 'D:\SoftWare\jdk17\jdk-17.0.21.1+2'
$sdk = 'D:\SoftWare\android-sdk'
$godot = 'C:\Users\Jarrett\Downloads\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64_console.exe'
$bt = Join-Path $sdk 'build-tools\34.0.0'

$env:JAVA_HOME = $jdk
$env:PATH = "$jdk\bin;$sdk\platform-tools;$bt;$env:PATH"

foreach ($p in @($jdk, $sdk, $godot, (Join-Path $keys 'zworld-release.jks'), (Join-Path $keys 'password.txt'))) {
    if (-not (Test-Path -LiteralPath $p)) { Write-Output "MISSING: $p"; exit 1 }
}

$pw = (Get-Content -LiteralPath (Join-Path $keys 'password.txt') -Raw).Trim()
$unsigned = Join-Path (Split-Path $Out -Parent) 'zworld-unsigned.apk'
$aligned = Join-Path (Split-Path $Out -Parent) 'zworld-aligned.apk'
foreach ($f in @($Out, $unsigned, $aligned)) { if (Test-Path -LiteralPath $f) { Remove-Item -LiteralPath $f -Force } }

# 1) 导出：预设里没填发布密钥库，Godot 会在"签名"这一步报失败但 APK 已经写出来了
Write-Output '== export (unsigned) =='
& $godot --headless --path $proj --export-release 'Android' $unsigned 2>&1 |
    Select-String -Pattern 'ERROR|WARNING|DONE|正在' | ForEach-Object { $_.Line }
if (-not (Test-Path -LiteralPath $unsigned)) { Write-Output 'EXPORT FAILED: no apk'; exit 1 }
Write-Output ("unsigned MB=" + [math]::Round((Get-Item -LiteralPath $unsigned).Length / 1MB, 1))

# 2) 对齐（apksigner 要求先对齐）
Write-Output '== zipalign =='
& (Join-Path $bt 'zipalign.exe') -f -p 4 $unsigned $aligned
if ($LASTEXITCODE -ne 0) { Write-Output "ZIPALIGN FAILED $LASTEXITCODE"; exit 1 }

# 3) 签名（v1+v2+v3，TapTap 认 v2 以上）
Write-Output '== apksigner =='
& (Join-Path $bt 'apksigner.bat') sign --ks (Join-Path $keys 'zworld-release.jks') `
    --ks-key-alias zworld --ks-pass "pass:$pw" --key-pass "pass:$pw" `
    --v1-signing-enabled true --v2-signing-enabled true --v3-signing-enabled true `
    --out $Out $aligned
if ($LASTEXITCODE -ne 0) { Write-Output "APKSIGNER FAILED $LASTEXITCODE"; exit 1 }

# 4) 校验
Write-Output '== verify =='
& (Join-Path $bt 'apksigner.bat') verify --print-certs $Out | Select-Object -First 4

Remove-Item -LiteralPath $unsigned, $aligned -Force -ErrorAction SilentlyContinue
Write-Output ("OK " + $Out + "  MB=" + [math]::Round((Get-Item -LiteralPath $Out).Length / 1MB, 1))
