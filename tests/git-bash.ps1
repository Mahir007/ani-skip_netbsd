# Usage: tests/git-bash.ps1 [-Unelevated] <command>
#
# Runs a command in $env:GIT_BASH in the current folder, prints its output
# and exits with its exit code. GitHub's Windows runners run steps
# elevated. -Unelevated runs the command as a normally opened Git Bash
# would: runas /trustlevel:0x20000 makes Administrators deny-only, as UAC
# does. runas doesn't wait, so the command writes a log to poll.

param(
    [switch] $Unelevated,
    [Parameter(Mandatory, Position = 0)] [string] $Command
)

if (-not $Unelevated) {
    & $env:GIT_BASH --login -c $Command
    exit $LASTEXITCODE
}

$dir = 'C:\unelevated'
$log = "$dir\out.txt"
New-Item -ItemType Directory -Force $dir | Out-Null
Remove-Item -Force -ErrorAction Ignore $log, "$log.part"
@(
    '@echo off'
    "set `"PATH=$env:Path`""
    "cd /d `"$PWD`""
    "`"$env:GIT_BASH`" --login -c `"$Command`" >`"$log.part`" 2>&1"
    ">>`"$log.part`" echo exit %ERRORLEVEL%"
    "move /y `"$log.part`" `"$log`" >nul"
) | Set-Content "$dir\run.cmd"
runas /trustlevel:0x20000 "$dir\run.cmd"

$deadline = (Get-Date).AddMinutes(20)
while (-not (Test-Path $log)) {
    if ((Get-Date) -gt $deadline) {
        Get-Content -ErrorAction Ignore "$log.part"
        Write-Output "timed out: $Command"
        exit 124
    }
    Start-Sleep 2
}
$lines = @(Get-Content $log)
$lines | Select-Object -SkipLast 1
exit [int]($lines[-1] -replace '^exit\s*')
