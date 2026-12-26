# Keep this file ASCII: Windows PowerShell 5.1 misreads UTF-8 without a BOM.

# --- Helpers ---
function Get-TT {
    <#
        .SYNOPSIS
        Outputs a list of helpful, context-specific PowerShell commands for a developer.
    #>
    $Esc = [char]27
    $Reset = "$Esc[0m"
    $HotPink = "$Esc[38;2;255;105;180m"
    $LightPink = "$Esc[38;2;255;182;193m"
    $DeepPink = "$Esc[38;2;139;10;80m"
    $DarkRed = "$Esc[38;2;139;0;0m"

    # Single quotes keep $_ as text
    $CommandList = @(
        [PSCustomObject]@{ Command = 'Get-NetTCPConnection | Where-Object { $_.LocalPort -eq 8000 }'; Description = "Finds which process is using a specific port (e.g., Django runserver)."},
        [PSCustomObject]@{ Command = "Get-Process -Name 'python' | Stop-Process -Force"; Description = "Finds and forcefully terminates a process by name (e.g., stuck Gunicorn/Python)."},
        [PSCustomObject]@{ Command = "Get-Service -Name 'MyDjangoService'"; Description = "Checks the current status (Running/Stopped) of a specific Windows Service."},
        [PSCustomObject]@{ Command = "Restart-Service -Name 'MyDjangoService'"; Description = "Stops and restarts a Windows service (often needs Administrator rights)."},
        [PSCustomObject]@{ Command = "Test-NetConnection -ComputerName '127.0.0.1' -Port 8000"; Description = "Tests network connectivity to a host and specific port (like curl/telnet)."},
        [PSCustomObject]@{ Command = "Get-Content -Path 'C:\path\to\app.log' -Tail 10 -Wait"; Description = "Views the last 10 lines of a log file and waits for new content (like 'tail -f')."}
    )

    $Width = ($CommandList.Command | Measure-Object -Maximum -Property Length).Maximum + 4

    Write-Host "`n$DeepPink-- Useful Commands --$Reset"
    Write-Host "$HotPink$('Command'.PadRight($Width))Description$Reset"
    Write-Host "$DarkRed$('-------'.PadRight($Width))-----------$Reset"

    foreach ($Cmd in $CommandList) {
        Write-Host "$HotPink$($Cmd.Command.PadRight($Width))$LightPink$($Cmd.Description)$Reset"
    }
}

function printenv { Get-ChildItem env: }

function touch {
    if ($args.Count -eq 0) {
        throw "No filename supplied"
    }
    foreach ($File in $args) {
        if (Test-Path -LiteralPath $File) {
            (Get-Item -LiteralPath $File -Force).LastWriteTime = Get-Date
        } else {
            New-Item -ItemType File -Path $File | Out-Null
        }
    }
}

# exit is a keyword, so an alias to it does not work
function x { exit }

# --- Navigation ---
function ~ { Set-Location ~ }
function .. { Set-Location .. }
function ... { Set-Location ..\.. }
function .... { Set-Location ..\..\.. }

# --- Aliases ---
Set-Alias -Name 'grep' -Value 'Select-String'
Set-Alias -Name 'll' -Value 'Get-ChildItem' # not really equivalent, but at least it doesn't error out
Set-Alias -Name 'tt' -Value 'Get-TT'
Set-Alias -Name 'c' -Value 'Clear-Host'

# --- Prompt ---
# Uses ~\.config\starship.toml, which ps1_setup.sh copies from the dotfiles repo
if (Get-Command starship -CommandType Application -ErrorAction SilentlyContinue) {
    $IsElevated = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    $TitlePrefix = "$(if ($IsElevated) { 'Administrator: ' })$(if ($IsCoreCLR) { 'pwsh' } else { 'Windows PowerShell' }) - "

    # Starship runs this before drawing each prompt
    function Invoke-Starship-PreCommand {
        $Host.UI.RawUI.WindowTitle = "$TitlePrefix$PWD"
        # Point .NET methods at the current folder too
        [Environment]::CurrentDirectory = (Get-Location -PSProvider FileSystem).ProviderPath
    }

    Invoke-Expression (& starship init powershell --print-full-init | Out-String)
} else {
    Write-Host "Starship is not installed. Run: winget install --id Starship.Starship" -ForegroundColor Yellow
}

# --- Line editing ---
Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
Set-PSReadLineOption -ContinuationPrompt '> '

# --- Chocolatey tab completion, see https://ch0.co/tab-completion ---
$ChocolateyProfile = "$env:ChocolateyInstall\helpers\chocolateyProfile.psm1"
if ($env:ChocolateyInstall -and (Test-Path $ChocolateyProfile)) {
    Import-Module $ChocolateyProfile
}
