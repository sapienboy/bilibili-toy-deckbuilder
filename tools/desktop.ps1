# Usage: run this manually after a Windows build to install a shortcut.
$ErrorActionPreference = 'Stop'
$release = (Resolve-Path -LiteralPath (Join-Path $PSScriptRoot '../build')).Path
$exe = (Resolve-Path -LiteralPath (Join-Path $release 'WhalefallPost.exe')).Path
$icon = (Resolve-Path -LiteralPath (Join-Path $release 'WhalefallPost.ico')).Path
$desktop = [Environment]::GetFolderPath([Environment+SpecialFolder]::DesktopDirectory)
$name = -join ([char[]]@(0x9cb8,0x843d,0x90ae,0x5c40))
$path = Join-Path $desktop ($name + '.lnk')
$shell = New-Object -ComObject WScript.Shell
$link = $shell.CreateShortcut($path)
if ((Test-Path -LiteralPath $path) -and ($link.TargetPath -ne $exe)) {
    throw "An unrelated shortcut with the same name already exists: $path"
}
$link.TargetPath = $exe
$link.Arguments = ''
$link.WorkingDirectory = $release
$link.IconLocation = "$icon,0"
$link.Description = $name
$link.WindowStyle = 1
$link.Save()
$check = $shell.CreateShortcut($path)
if ($check.TargetPath -ne $exe -or $check.IconLocation.Split(',')[0] -ne $icon) {
    throw "Cannot verify link: $path"
}
Write-Output $path
