#requires -Version 7
# Thin wrapper: finds Git Bash and delegates all logic to ./dev. Usage: ./scripts/dev.ps1 <command> [arguments]
# Copied unchanged into every project; there are no markers to replace.
# PowerShell consumes a bare "--": quote it ('--') when a command needs it.
$ErrorActionPreference = 'Stop'

function Find-Bash {
    if (-not $IsWindows) { return (Get-Command bash -ErrorAction SilentlyContinue)?.Source }

    # Preference: Git Bash. git.exe may sit in cmd\, bin\ or mingw64\bin\, so walk up until bash is found.
    $git = Get-Command git -ErrorAction SilentlyContinue
    $directory = if ($git) { Split-Path $git.Source -Parent }
    while ($directory) {
        foreach ($relative in 'bin\bash.exe', 'usr\bin\bash.exe') {
            $candidate = Join-Path $directory $relative
            if (Test-Path $candidate) { return $candidate }
        }
        $directory = Split-Path $directory -Parent
    }

    # The bash.exe in System32 and WindowsApps is the WSL launcher: it would run the script in another
    # environment, without the Windows docker and devcontainer.
    $other = Get-Command bash -All -ErrorAction SilentlyContinue |
        Where-Object { $_.Source -notmatch '\\(Windows\\System32|WindowsApps)\\' } | Select-Object -First 1
    return $other?.Source
}

$bash = Find-Bash
if (-not $bash) {
    [Console]::Error.WriteLine('error: Bash not found. Install Git for Windows (includes Git Bash) and try again. The WSL bash.exe is not used.')
    exit 1
}

# PowerShell splits "-p:Name=value" into "-p:" and "Name=value" and loses the first part when splatting.
$forward = [System.Collections.Generic.List[string]]::new()
for ($i = 0; $i -lt $args.Count; $i++) {
    $item = $args[$i]
    $isParameter = $item -is [string] -and $item.PSObject.Properties['<CommandParameterName>']
    if ($isParameter -and $item.EndsWith(':') -and $i + 1 -lt $args.Count) {
        $forward.Add($item + ($args[++$i] -join ','))
    }
    else {
        foreach ($value in @($item)) { $forward.Add([string]$value) }
    }
}

$script = (Join-Path $PSScriptRoot 'dev') -replace '\\', '/'
& $bash $script @forward
exit $LASTEXITCODE
