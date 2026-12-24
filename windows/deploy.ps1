param([string]$Router = '192.168.1.1', [ValidateSet('auto','offline','online')][string]$Mode)
$ErrorActionPreference = 'Stop'
if ($Router -notmatch '^[a-zA-Z0-9][a-zA-Z0-9.-]*$') { throw 'Invalid router hostname or IPv4 address' }
$kit = Split-Path -Parent $PSScriptRoot
if (-not $Mode) {
    Write-Host '1) Auto (use bundle if present)'
    Write-Host '2) Offline (existing bundle)'
    Write-Host '3) Online (router downloads)'
    Write-Host '4) Fetch fresh bundle and deploy offline'
    switch (Read-Host 'Select mode [1]') {
        '' { $Mode = 'auto' }
        '1' { $Mode = 'auto' }
        '2' { $Mode = 'offline' }
        '3' { $Mode = 'online' }
        '4' { & (Join-Path $PSScriptRoot 'fetch-apks.ps1'); $Mode = 'offline' }
        default { throw 'Invalid selection' }
    }
}
$target = "root@$Router"
$files = @(Get-ChildItem (Join-Path $kit 'apks') -Filter '*.apk' -File)
if ($Mode -eq 'auto') { if ($files.Count) { $Mode = 'offline' } else { $Mode = 'online' } }
if ($Mode -eq 'offline' -and -not $files.Count) { throw 'No bundled APKs. Run fetch-apks.ps1 first.' }
$remote = '/tmp/openwrt-bootstrap-' + [guid]::NewGuid().ToString('N')
ssh $target "mkdir -p $remote/apks"
if ($LASTEXITCODE) { throw 'SSH setup failed' }
scp -O (Join-Path $kit 'bootstrap.sh') "${target}:$remote/"
if ($LASTEXITCODE) { throw 'Bootstrap transfer failed' }
if ($Mode -eq 'offline') {
    $paths = @($files | ForEach-Object { $_.FullName })
    scp -O @paths "${target}:$remote/apks/"
    if ($LASTEXITCODE) { throw 'APK transfer failed' }
}
ssh -t $target "sh $remote/bootstrap.sh $Mode && rm -rf $remote"
if ($LASTEXITCODE) { throw "Bootstrap failed; files retained at $remote" }
Write-Host "Complete. Open http://$Router or https://$Router"
