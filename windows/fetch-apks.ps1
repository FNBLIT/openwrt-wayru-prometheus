$ErrorActionPreference = 'Stop'
$root = 'https://downloads.openwrt.org/snapshots'
$arch = 'aarch64_cortex-a53'
$repos = @("$root/targets/mediatek/filogic/packages", "$root/packages/$arch/base", "$root/packages/$arch/luci", "$root/packages/$arch/packages", "$root/packages/$arch/routing")
$packages = @('luci','luci-app-attendedsysupgrade','luci-app-firewall','luci-app-package-manager','luci-app-usteer','luci-app-wifihistory','luci-base','luci-lib-uqr','luci-light','luci-mod-admin-full','luci-mod-network','luci-mod-status','luci-mod-system','luci-proto-ipv6','luci-proto-ppp','luci-ssl','luci-theme-bootstrap','cgi-io','liblucihttp-ucode','rpcd-mod-luci','rpcd-mod-ucode','ucode-mod-html','ucode-mod-log','rpcd-mod-iwinfo','libiwinfo20230701','rpcd-mod-rrdns','uhttpd','uhttpd-mod-ubus','usteer','px5g-mbedtls','libiwinfo-data','liblucihttp0')
$kit = Split-Path -Parent $PSScriptRoot
$dest = Join-Path $kit 'apks'
if (Test-Path $dest) { if (Get-ChildItem $dest -Filter '*.apk') { throw 'Move existing APKs to a backup folder before fetching a fresh bundle.' } }
New-Item -ItemType Directory -Force $dest | Out-Null
$indexes = @{}
foreach ($repo in $repos) {
    $indexes[$repo] = (curl.exe -fsSL --retry 3 "$repo/") -join "`n"
    if ($LASTEXITCODE -ne 0) { throw "Cannot read $repo" }
}
$manifest = foreach ($pkg in $packages) {
    $found = $false
    foreach ($repo in $repos) {
        $pattern = 'href="(' + [regex]::Escape($pkg) + '-[0-9][^"]*\.apk)"'
        $match = [regex]::Match($indexes[$repo], $pattern)
        if ($match.Success) {
            $file = $match.Groups[1].Value
            $path = Join-Path $dest $file
            Write-Host "Downloading $file"
            curl.exe -fsSL --retry 3 "$repo/$file" -o "$path.part"
            if ($LASTEXITCODE -ne 0) { throw "Download failed: $file" }
            Move-Item "$path.part" $path
            [pscustomobject]@{ Package=$pkg; File=$file; URL="$repo/$file"; SHA256=(Get-FileHash $path -Algorithm SHA256).Hash }
            $found = $true
            break
        }
    }
    if (-not $found) { throw "Package not found: $pkg" }
}
$manifest | Export-Csv (Join-Path $kit 'manifest.csv') -NoTypeInformation
Write-Host 'Downloaded all 32 known packages. Verify compatibility on router before installation.'
