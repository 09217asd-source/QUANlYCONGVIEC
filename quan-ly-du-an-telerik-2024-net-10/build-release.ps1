<#
.SYNOPSIS
  Đóng gói phát hành SmartBee cho «Quản trị Cập nhật & Phục hồi Hệ thống» (cập nhật không gián đoạn, 11/12/2026).

.DESCRIPTION
  1. dotnet publish BE và/hoặc FE (Release) vào thư mục tạm — lỗi build → dừng, báo đỏ, KHÔNG tạo zip.
  2. Loại bỏ: *.cs, obj/, bin/Debug/, node_modules/, appsettings*.json, web.config, *.lic (cấu hình kết nối thật),
     thư mục tệp tải lên dùng chung (BE wwwroot/Files, wwwroot/File; FE wwwroot/uploads, viewer-cache, viewer-temp, TempViewer), Logs, tệp ._* của Mac.
  3. Kèm script SQL (chỉ khi có BE) từ -SqlDir vào sql/ (chạy theo thứ tự tên; mỗi script một transaction, đã chạy cùng tên + SHA thì bỏ qua).
  4. Sinh manifest.json (version, scope, hasBackend, hasFrontend, sha256 tổng hợp, files…) và nén release-v<Version>-<Scope>.zip.

  SHA-256 tổng hợp (khớp BE/Helper/CapNhat/GoiCapNhat.TinhSha): mỗi tệp (trừ manifest.json ở gốc) một dòng
  "<sha256 thường> <đường/dẫn/tương/đối>\n", sắp theo thứ tự Ordinal; băm SHA-256 chuỗi UTF-8 → hex thường.

.EXAMPLE
  .\build-release.ps1 -Scope Full
  .\build-release.ps1 -Scope Backend -Version 2026.12.12-b1 -SqlDir .\DOCUMENTS\HeThong\phat-hanh-12-12 -Notes "Sửa lương T12"
  .\build-release.ps1 -Scope Frontend -Notes "Giao diện Việc của tôi"
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][ValidateSet('Full', 'Backend', 'Frontend')][string]$Scope,
    [string]$Version = (Get-Date -Format 'yyyy.MM.dd-HHmm'),
    [string]$Configuration = 'Release',
    [string]$Notes = '',
    [string]$SqlDir = '',
    [string]$OutDir = (Join-Path $PSScriptRoot 'release')
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0

function Write-Loi([string]$m) { Write-Host ""; Write-Host "✗ $m" -ForegroundColor Red; Write-Host "  Không tạo gói zip." -ForegroundColor Red }
function Write-Buoc([string]$m) { Write-Host "▶ $m" -ForegroundColor Cyan }

if ($Version -notmatch '^[0-9A-Za-z][0-9A-Za-z._-]{0,59}$') { Write-Loi "Phiên bản «$Version» không hợp lệ (chỉ chữ, số, . _ -; tối đa 60 ký tự)."; exit 1 }

$coBE = $Scope -in @('Full', 'Backend')
$coFE = $Scope -in @('Full', 'Frontend')
$phamVi = @{ Full = 'FullStack'; Backend = 'BackendOnly'; Frontend = 'FrontendOnly' }[$Scope]

$goc = $PSScriptRoot
$beProj = Join-Path $goc 'PROJECTBASE\BE\BE.csproj'
$feProj = Join-Path $goc 'PROJECTBASE\FE\FE.csproj'
foreach ($p in @(@{ Co = $coBE; Tep = $beProj }, @{ Co = $coFE; Tep = $feProj })) {
    if ($p.Co -and -not (Test-Path $p.Tep)) { Write-Loi "Không thấy $($p.Tep)"; exit 1 }
}
if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) { Write-Loi 'Chưa cài .NET SDK (dotnet).'; exit 1 }

$tenZip = "release-v$Version-$Scope.zip"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null
$tepZip = Join-Path $OutDir $tenZip
$tam = Join-Path ([IO.Path]::GetTempPath()) ("sb-release-" + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$sach = Join-Path $tam 'goi'
New-Item -ItemType Directory -Force -Path $sach | Out-Null

try {
    # ───── 1. publish ─────
    if ($coBE) {
        Write-Buoc "Publish BE ($Configuration)…"
        & dotnet publish $beProj -c $Configuration -r win-x64 --self-contained false -o (Join-Path $sach 'backend') --nologo -v minimal   # 12/12: luôn x64 (máy build ARM sinh BE.exe ARM64 → cổng điều phối hỏng trên máy chủ x64)
        if ($LASTEXITCODE -ne 0) { Write-Loi "Build/publish BE lỗi (mã $LASTEXITCODE)."; exit 1 }
    }
    if ($coFE) {
        Write-Buoc "Publish FE ($Configuration)…"
        & dotnet publish $feProj -c $Configuration -r win-x64 --self-contained false -o (Join-Path $sach 'frontend') --nologo -v minimal
        if ($LASTEXITCODE -ne 0) { Write-Loi "Build/publish FE lỗi (mã $LASTEXITCODE)."; exit 1 }
    }

    # ───── 2. loại bỏ tệp không được phát hành ─────
    Write-Buoc 'Loại bỏ mã nguồn, cấu hình kết nối thật, thư mục tải lên…'
    $boThuMuc = @(
        @{ Tp = 'backend'; Rel = 'wwwroot\Files' }, @{ Tp = 'backend'; Rel = 'wwwroot\File' }, @{ Tp = 'backend'; Rel = 'Logs' }, @{ Tp = 'backend'; Rel = 'App_Data' },
        @{ Tp = 'frontend'; Rel = 'wwwroot\uploads' }, @{ Tp = 'frontend'; Rel = 'wwwroot\viewer-cache' }, @{ Tp = 'frontend'; Rel = 'wwwroot\viewer-temp' },
        @{ Tp = 'frontend'; Rel = 'wwwroot\TempViewer' }, @{ Tp = 'frontend'; Rel = 'Logs' }, @{ Tp = 'frontend'; Rel = 'App_Data' }
    )
    foreach ($b in $boThuMuc) {
        $d = Join-Path (Join-Path $sach $b.Tp) $b.Rel
        if (Test-Path $d) { Remove-Item -Recurse -Force $d }
    }
    Get-ChildItem -Path $sach -Recurse -Directory -Force | Where-Object { $_.Name -in @('obj', 'node_modules') -or ($_.Name -eq 'Debug' -and $_.Parent.Name -eq 'bin') } |
        Sort-Object { $_.FullName.Length } -Descending | ForEach-Object { if (Test-Path $_.FullName) { Remove-Item -Recurse -Force $_.FullName } }
    Get-ChildItem -Path $sach -Recurse -File -Force | Where-Object {
        $_.Extension -eq '.cs' -or $_.Extension -eq '.lic' -or $_.Name -like '._*' -or $_.Name -eq '.DS_Store' -or
        $_.Name -like 'appsettings*.json' -or $_.Name -ieq 'web.config'
    } | Remove-Item -Force

    foreach ($tp in @(@{ Co = $coBE; Thu = 'backend'; Dll = 'BE.dll' }, @{ Co = $coFE; Thu = 'frontend'; Dll = 'FE.dll' })) {
        if ($tp.Co -and -not (Test-Path (Join-Path (Join-Path $sach $tp.Thu) $tp.Dll))) { Write-Loi "Không thấy $($tp.Thu)/$($tp.Dll) sau khi publish."; exit 1 }
    }

    # ───── 3. script SQL ─────
    $dsSql = @()
    if ($SqlDir) {
        if (-not $coBE) { Write-Loi 'Gói chỉ FE không được kèm script SQL (bỏ -SqlDir hoặc dùng -Scope Backend/Full).'; exit 1 }
        if (-not (Test-Path $SqlDir -PathType Container)) { Write-Loi "Không thấy thư mục SQL: $SqlDir"; exit 1 }
        $thuSql = Join-Path $sach 'sql'
        New-Item -ItemType Directory -Force -Path $thuSql | Out-Null
        $tepSql = @(Get-ChildItem -Path $SqlDir -Filter '*.sql' -File | Where-Object { $_.Name -notlike '._*' })
        $ten = [string[]]($tepSql | ForEach-Object { $_.Name })
        if ($ten.Length -gt 0) {
            [Array]::Sort($ten, [StringComparer]::Ordinal)
            foreach ($t in $ten) { Copy-Item (Join-Path $SqlDir $t) (Join-Path $thuSql $t); $dsSql += "sql/$t" }
        }
        Write-Host "  $($dsSql.Count) script SQL" -ForegroundColor DarkGray
    }

    # ───── 4. SHA-256 + manifest ─────
    Write-Buoc 'Tính SHA-256…'
    $gocDai = (Get-Item -LiteralPath $sach).FullName.TrimEnd('\', '/')
    $tung = @{}
    foreach ($f in Get-ChildItem -LiteralPath $gocDai -Recurse -File -Force) {
        $rel = $f.FullName.Substring($gocDai.Length + 1).Replace('\', '/')
        if ($rel -ieq 'manifest.json') { continue }
        $tung[$rel] = (Get-FileHash -Algorithm SHA256 -LiteralPath $f.FullName).Hash.ToLowerInvariant()
    }
    if ($tung.Count -eq 0) { Write-Loi 'Gói rỗng.'; exit 1 }
    $khoa = [string[]]@($tung.Keys)
    [Array]::Sort($khoa, [StringComparer]::Ordinal)
    $sb = New-Object System.Text.StringBuilder
    $files = [ordered]@{}
    foreach ($k in $khoa) { [void]$sb.Append($tung[$k]).Append(' ').Append($k).Append("`n"); $files[$k] = $tung[$k] }
    $sha = [System.Security.Cryptography.SHA256]::Create()
    try { $tong = -join ($sha.ComputeHash([Text.Encoding]::UTF8.GetBytes($sb.ToString())) | ForEach-Object { $_.ToString('x2') }) } finally { $sha.Dispose() }

    $commit = ''
    try { $commit = (& git -C $goc rev-parse --short HEAD 2>$null) } catch { }
    $manifest = [ordered]@{
        version     = $Version
        scope       = $phamVi
        hasBackend  = $coBE
        hasFrontend = $coFE
        sha256      = $tong
        builtAt     = (Get-Date -Format 's')
        builtBy     = "$env:USERDOMAIN\$env:USERNAME"
        gitCommit   = "$commit"
        notes       = $Notes
        sqlScripts  = @($dsSql)
        files       = $files
    }
    [IO.File]::WriteAllText((Join-Path $sach 'manifest.json'), ($manifest | ConvertTo-Json -Depth 6), (New-Object System.Text.UTF8Encoding $false))

    # ───── 5. nén (tên mục dùng «/», không phụ thuộc phiên bản PowerShell) ─────
    Write-Buoc "Nén $tenZip…"
    Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem
    if (Test-Path $tepZip) { Remove-Item -Force $tepZip }
    $zip = [System.IO.Compression.ZipFile]::Open($tepZip, [System.IO.Compression.ZipArchiveMode]::Create)
    try {
        foreach ($f in Get-ChildItem -LiteralPath $gocDai -Recurse -File -Force) {
            $rel = $f.FullName.Substring($gocDai.Length + 1).Replace('\', '/')
            [void][System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $f.FullName, $rel, [System.IO.Compression.CompressionLevel]::Optimal)
        }
    } finally { $zip.Dispose() }

    $mb = [Math]::Round((Get-Item $tepZip).Length / 1MB, 1)
    Write-Host ""
    Write-Host "✓ $tepZip" -ForegroundColor Green
    Write-Host "  Phiên bản $Version · $phamVi · $($tung.Count) tệp · $mb MB · SHA-256 $tong" -ForegroundColor Green
    Write-Host "  Tải lên: Cấu hình hệ thống › Cập nhật & Phục hồi (hoặc /CauHinhHeThong/CapNhatHeThong) bằng tài khoản quản trị." -ForegroundColor DarkGray
}
catch {
    Write-Loi $_.Exception.Message
    if (Test-Path $tepZip) { Remove-Item -Force $tepZip -ErrorAction SilentlyContinue }
    exit 1
}
finally {
    if (Test-Path $tam) { Remove-Item -Recurse -Force $tam -ErrorAction SilentlyContinue }
}
