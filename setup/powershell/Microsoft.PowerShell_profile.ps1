# Used by both PowerShell 7 (pwsh) and Windows PowerShell 5.1 (powershell).
# Keep this file ASCII: 5.1 misreads UTF-8 without a BOM.

# --- Helpers ---
function Get-TT {
    <#
        .SYNOPSIS
        Shows a PowerShell cheatsheet. Pass a word to search it, such as: tt port
    #>
    param(
        [string]$Word,
        [int]$Width = $(try { $Host.UI.RawUI.WindowSize.Width - 1 } catch { 0 })
    )
    if ($Width -lt 40) { $Width = 100 }

    # A line starting with @ is a title, the others are: command -> what it does
    # Without " -> ", the next line says what it does. Single quotes keep $_ as text
    $Sheet = @'
@your shortcuts
tt port -> search this sheet
.. ... .... ~ -> up 1, 2, 3 folders, home
z name -> jump to a folder you use often
ll -> list files
c  x -> clear, exit
touch a.txt -> create, or update its time
printenv -> all environment variables
@coming from bash
ls -Force -> ls -a
gc f.txt -Tail 10 -Wait -> tail -f
gc f.txt -TotalCount 5 -> head -5
ls -Recurse -Filter *.py -Name -> find -name
ls -Recurse -File | sls 'text' -> grep -rn
(gc f.txt) -replace 'a', 'b' -> sed 's/a/b/g'
(gc f.txt).Count -> wc -l
rm dir -Recurse -Force -> rm -rf
mkdir a\b\c -> mkdir -p
gcm git -> which
$env:NAME = 'value' -> export
cmd1; if ($?) { cmd2 } -> cmd1 && cmd2 (5.1)
cmd > $null -> cmd > /dev/null
cmd | tee f.txt -> tee
Measure-Command { cmd } -> time
diff (gc a.txt) (gc b.txt) -> diff
. .\script.ps1 -> source
h  r 5 -> history, !5
help ls -Examples -> man
@git
gs  ga  gcl  gll -> status, add, last commit, graph
gb  gbr -> recent branches, with tracking
gco  gcob x -> pick a branch, switch or create
gpull  gpush -> with rebase, sets upstream
gpushf  gpf -> force push after a rebase
gf  gss  gspop -> fetch, stash, stash pop
gbd x  grn old new -> delete, rename a branch
greset  grr -> drop changes, reset --hard
gclean  gconflicts -> delete untracked, conflicts
@keys
Right -> accept the gray suggestion
F2 -> suggestions as a list, and back
Up  Down -> history that starts like this
Ctrl+r -> search history (fuzzy)
Ctrl+t -> pick files to insert (fuzzy)
Alt+c -> pick a folder to go to (fuzzy)
Tab  Ctrl+Space -> complete, from a menu
Alt+. -> last argument used
Ctrl+Left  Ctrl+Right
-> move by word
Ctrl+Backspace -> delete a word
Esc -> clear the line
@everything is an object
ps | gm -> what it has
ps | select -First 1 * -> every value of one
ps | ? CPU -gt 100 -> filter
ls | ? { $_.Length -gt 1MB -and !$_.IsReadOnly }
-> filter on more than one thing
ls | % { $_.Name.ToUpper() } -> do for each
ps | sort CPU -Descending -> sort
ls | group Extension -> count by kind
ls | measure Length -Sum -> add up
ls | select Name, @{n='MB'; e={$_.Length / 1MB}}
-> make your own column
@show & save
... | ft -AutoSize  ... | fl * -> table, list
... | Out-GridView -> searchable window
... | clip -> copy
... | Export-Csv f.csv -NoTypeInformation
-> for Excel, Import-Csv reads it
... | ConvertTo-Json -Depth 5 -> to json
gc f.json -Raw | ConvertFrom-Json
-> json to objects
@processes & ports
Get-NetTCPConnection -LocalPort 8000
-> is it in use? (e.g., Django runserver)
$c = Get-NetTCPConnection -LocalPort 8000
ps -Id $c.OwningProcess -> which program uses it
ps python -> find by name
ps python | kill -Force -> stop, also when stuck
tnc 127.0.0.1 -Port 8000 -> can I connect to it?
Start-Process notepad f.txt -Wait
-> run, wait for it
@services & system
Get-Service MyDjangoService -> running or stopped?
Restart-Service MyDjangoService
-> needs admin
Get-WinEvent System -MaxEvents 20
-> newest events
(gcim Win32_OperatingSystem).LastBootUpTime
-> when it last started
Get-PSDrive C -> free disk space
Start-Process powershell -Verb RunAs
-> open as admin
@web & network
irm https://api.github.com -> get json, as objects
iwr https://x.com/f.zip -OutFile f.zip
-> download
irm $url -Method Post -Body $json `
   -ContentType 'application/json'
-> send json
Resolve-DnsName github.com -> dns lookup
Get-NetIPAddress -AddressFamily IPv4
-> your addresses
Clear-DnsClientCache -> forget dns answers
@find out more
gcm *service* -> find commands
gal gc  gal -Definition Get-Content
-> alias, and back
help about_Splatting -> explains a topic
code $PROFILE -> edit your profile
@text & values
"Hi $name, $($user.Id)" -> '' leaves it as is
'{0:N2}' -f 3.14159 -> 3.14
'a,b' -split ','  1, 2 -join '-'
-> split, join
'v1.2' -match 'v(\d+)'; $Matches[1]
-> 1
$list = 1, 2; $list += 3; $list[-1]
-> 3
$map = @{ a = 1 }; $map.b = 2
-> key and value pairs
Get-Date -Format yyyy-MM-dd
-> date as text
(Get-Date).AddDays(-7) -> a week ago
$env:PATH -split ';' -> one folder per line
setx NAME value -> keep it, for new windows
@scripts
param([Parameter(Mandatory)][string]$Name)
-> arguments
foreach ($f in ls *.txt) { $f.Name }
-> loop
if ($a -eq 1 -and $b -like 'x*') { }
-> -ne -lt -match
try { gc x -ErrorAction Stop } catch { $_ }
-> without Stop, many errors are not caught
$ErrorActionPreference = 'Stop'
-> stop at the first error
$LASTEXITCODE -> exit code of a program
$opts = @{ Path = 'a'; Force = $true }; ls @opts
-> many options, tidy (splatting)
& 'C:\Program Files\x\x.exe' arg
-> path with spaces
$PSScriptRoot -> folder of the script
rm *.log -WhatIf -> only show what it would do
Start-Job { cmd } | Receive-Job -Wait
-> in the background
@packages
winget search x -> find
winget install --id X.Y -> install
winget upgrade --all -> update everything
winget export -o apps.json -> list, for another pc
choco outdated  choco upgrade all
-> same, for choco
@wsl
wsl -> open Linux in this folder
wsl ls -la -> run one Linux command
wsl -l -v -> which are running
wsl --shutdown -> restart it, frees memory
explorer \\wsl.localhost -> Linux files in Explorer
@traps
gc  gl  gu -> not git here, see gal gc
pwsh  powershell -> version 7, old version 5.1
curl  wget -> really iwr in 5.1, use curl.exe
-eq ignores case -> -ceq does not
cmd | Out-File f.txt -Encoding utf8
-> for 5.1 without this profile, > is UTF-16
$null -eq $x -> null first, $x may be a list
functions return all output
-> | Out-Null hides it
&&  ||  ?? -> only in 7
Set-ExecutionPolicy RemoteSigned -Scope CurrentUser
-> for "running scripts is disabled"
'@

    # Read the sheet: each section is a list of (command, description)
    $Sections = @()
    $Section = $null
    foreach ($Line in $Sheet -split '\r?\n') {
        if ($Line.StartsWith('@')) {
            $Section = [PSCustomObject]@{ Title = $Line.Substring(1); Rows = @(); Lines = @(); Width = 0 }
            $Sections += $Section
        } elseif ($Line.StartsWith('-> ')) {
            $Section.Rows[-1].Below = $Line.Substring(3)
        } else {
            $Parts = $Line -split ' -> ', 2
            $Section.Rows += [PSCustomObject]@{ Command = $Parts[0]; Text = $Parts[1]; Below = $null }
        }
    }

    if ($Word) {
        foreach ($Section in $Sections) {
            if ($Section.Title.IndexOf($Word, [StringComparison]::OrdinalIgnoreCase) -lt 0) {
                $Section.Rows = @($Section.Rows | Where-Object {
                    "$($_.Command) $($_.Text) $($_.Below)".IndexOf($Word, [StringComparison]::OrdinalIgnoreCase) -ge 0
                })
            }
        }
        $Sections = @($Sections | Where-Object { $_.Rows.Count })
        if (-not $Sections.Count) {
            Write-Host "Nothing matches '$Word'. Run tt to see everything."
            return
        }
    }

    $Esc = [char]27
    $Reset = "$Esc[0m"
    $HotPink = "$Esc[38;2;255;105;180m"
    $LightPink = "$Esc[38;2;255;182;193m"
    $DarkRed = "$Esc[38;2;139;0;0m"
    $Cyan = "$Esc[38;2;0;255;255m"
    $Arrow = "$Cyan$([char]0x2192)"
    $Gap = 3

    # Turn each section into lines: (text, visible length), with the arrows lined up
    foreach ($Section in $Sections) {
        $Pad = ($Section.Rows | Where-Object { $_.Text } | ForEach-Object { $_.Command.Length } | Measure-Object -Maximum).Maximum
        $Lines = @(, @("$Cyan$($Section.Title):$Reset", ($Section.Title.Length + 1)))
        foreach ($Row in $Section.Rows) {
            if ($Row.Text) {
                $Lines += , @("  $HotPink$($Row.Command.PadRight($Pad))  $Arrow $LightPink$($Row.Text)$Reset", ($Pad + $Row.Text.Length + 6))
            } else {
                $Lines += , @("  $HotPink$($Row.Command)$Reset", ($Row.Command.Length + 2))
            }
            if ($Row.Below) {
                $Lines += , @("      $Arrow $LightPink$($Row.Below)$Reset", ($Row.Below.Length + 8))
            }
        }
        $Section.Lines = $Lines
        $Section.Width = ($Lines | ForEach-Object { $_[1] } | Measure-Object -Maximum).Maximum
    }

    # Try 1 to 3 columns, keeping the order, and use the shortest layout that fits
    $Best = $null
    $Last = $Sections.Count - 1
    $Cuts = @(, @($Last))
    for ($a = 0; $a -lt $Last; $a++) {
        $Cuts += , @($a, $Last)
        for ($b = $a + 1; $b -lt $Last; $b++) { $Cuts += , @($a, $b, $Last) }
    }
    foreach ($Cut in $Cuts) {
        $From = 0; $Total = -$Gap; $Tallest = 0; $Widths = @()
        foreach ($To in $Cut) {
            $Height = 0; $Wide = 0
            for ($i = $From; $i -le $To; $i++) {
                $Height += $Sections[$i].Lines.Count + 1
                if ($Sections[$i].Width -gt $Wide) { $Wide = $Sections[$i].Width }
            }
            if ($Height -gt $Tallest) { $Tallest = $Height }
            $Widths += $Wide
            $Total += $Wide + $Gap
            $From = $To + 1
        }
        if (($Cut.Count -eq 1 -or $Total -le $Width) -and (-not $Best -or $Tallest -lt $Best.Height)) {
            $Best = @{ Height = $Tallest; Cut = $Cut; Widths = $Widths; Total = $Total }
        }
    }

    $Columns = @()
    $From = 0
    for ($c = 0; $c -lt $Best.Cut.Count; $c++) {
        $Column = @()
        for ($i = $From; $i -le $Best.Cut[$c]; $i++) {
            $Rule = [Math]::Min($Best.Widths[$c], $Width)
            $Column += , @("$DarkRed$('-' * $Rule)$Reset", $Rule)
            $Column += $Sections[$i].Lines
        }
        $Columns += , $Column
        $From = $Best.Cut[$c] + 1
    }

    Write-Host "${HotPink}powershell cheatsheet$Reset"
    for ($i = 0; $i -lt $Best.Height; $i++) {
        $Text = ''
        $Missing = 0
        for ($c = 0; $c -lt $Columns.Count; $c++) {
            $Used = 0
            if ($i -lt $Columns[$c].Count) {
                $Text += (' ' * $Missing) + $Columns[$c][$i][0]
                $Used = $Columns[$c][$i][1]
                $Missing = 0
            }
            $Missing += $Best.Widths[$c] - $Used + $Gap
        }
        Write-Host $Text
    }
    Write-Host "$DarkRed$('-' * [Math]::Min($Best.Total, $Width))$Reset"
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

# --- Git, the same names as in bash ---
# gc, gl and gu are left out: PowerShell has its own aliases with those names
function gs { git status @args }
function ga { git add @args }
function gf { git fetch @args }
function gcl { git show --stat @args }
function gll { git log --graph --abbrev-commit '--pretty=format:%C(magenta)%h%Creset -%C(green)%d%Creset %s %C(dim)(%cr) %C(green)[%an]%Creset' @args }
function gb { git branch --sort=-committerdate '--format=%(committerdate:short)  %(objectname:short)  %(refname:short)' @args }
function gbr { git branch -vv @args }
function gbd { git branch -D @args }
function gss { git stash @args }
function gspop { git stash pop @args }
function grr { git reset --hard @args }
function greset { git reset --hard HEAD }
function gclean { git clean -f @args }
function gclone { git clone @args }
function gconflicts { git diff --name-only --diff-filter=U }

# Current branch, or an error message when there is none
function Get-GitBranch {
    $Branch = git rev-parse --abbrev-ref HEAD
    if (-not $Branch -or $Branch -eq 'HEAD') {
        Write-Host "Not on a branch" -ForegroundColor Red
        return
    }
    $Branch
}

function gpull {
    $Branch = Get-GitBranch
    if ($Branch) { git pull --rebase --autostash --prune origin $Branch }
}

function gpush {
    $Branch = Get-GitBranch
    if ($Branch) { git push -u origin $Branch }
}

# Git push after a rebase or amend, stops if origin has commits you have not fetched
function gpushf {
    $Branch = Get-GitBranch
    if (-not $Branch) { return }
    if ($Branch -in 'main', 'master') {
        Write-Host "Refusing to force push core branch: $Branch" -ForegroundColor Red
        return
    }
    git push --force-with-lease -u origin $Branch
}
Set-Alias -Name 'gpf' -Value 'gpushf'

# Switch to a branch, or pick one
function gco {
    param([string]$Branch)
    if (-not $Branch) {
        if (-not (Get-Command fzf -CommandType Application -ErrorAction SilentlyContinue)) {
            git branch -vv
            Write-Host "Usage: gco <branch_name>. With fzf installed, gco alone shows a menu"
            return
        }
        $Branch = git branch --sort=-committerdate '--format=%(refname:short)' | fzf --height=40% --reverse
        if (-not $Branch) { return }
    }
    git switch $Branch
}

# Switch to a branch, create it if it doesn't exist
function gcob {
    param([string]$Branch)
    if (-not $Branch) {
        Write-Host "Usage: gcob <branch_name>"
        return
    }
    if (git for-each-ref "refs/heads/$Branch" "refs/remotes/origin/$Branch") { git switch $Branch } else { git switch -c $Branch }
}

function grn {
    param([string]$Old, [string]$New)
    if (-not $Old -or -not $New) {
        Write-Host "Usage: grn <old_branch_name> <new_branch_name>"
    } elseif ($Old -in 'main', 'master') {
        Write-Host "Refusing to rename core branch: $Old" -ForegroundColor Red
    } else {
        git branch -m $Old $New
    }
}

# --- Files ---
# 5.1 writes > as UTF-16, which bash and git have trouble with. 7 uses UTF-8 already
if ($PSVersionTable.PSVersion.Major -lt 6) {
    $PSDefaultParameterValues['Out-File:Encoding'] = 'utf8'
}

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

# zoxide: z <name> jumps to a folder you use often. Has to come after the prompt
if (Get-Command zoxide -CommandType Application -ErrorAction SilentlyContinue) {
    Invoke-Expression (& zoxide init powershell | Out-String)
}

# --- Line editing ---
Set-PSReadLineKeyHandler -Key Tab -Function MenuComplete
Set-PSReadLineKeyHandler -Key UpArrow -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward
Set-PSReadLineOption -ContinuationPrompt '> ' -HistoryNoDuplicates -HistorySearchCursorMovesToEnd -MaximumHistoryCount 20000

# Keep commands with secrets out of the history file. Up still finds them in this window
Set-PSReadLineOption -AddToHistoryHandler {
    param([string]$Line)
    if ($Line -match 'password|passwd|secret|token|api[-_]?key|connectionstring') {
        return [Microsoft.PowerShell.AddToHistoryOption]::MemoryOnly
    }
    return [Microsoft.PowerShell.AddToHistoryOption]::MemoryAndFile
}

# Suggest from history while typing. Needs a newer PSReadLine than 5.1 comes with, and
# a real window, so don't complain without one
if ((Get-Command Set-PSReadLineOption).Parameters.ContainsKey('PredictionSource')) {
    try { Set-PSReadLineOption -PredictionSource History -ErrorAction Stop } catch { }
}

# fzf: the same keys as in bash
if (Get-Command fzf -CommandType Application -ErrorAction SilentlyContinue) {
    # Run fzf and return what was picked, with UTF-8 both ways
    function Invoke-Fzf {
        $OutputEncoding = New-Object System.Text.UTF8Encoding $false
        $OldEncoding = [Console]::OutputEncoding
        try {
            [Console]::OutputEncoding = $OutputEncoding
            if ($MyInvocation.ExpectingInput) {
                $input | fzf --height=40% --reverse @args
            } else {
                fzf --height=40% --reverse @args
            }
        } finally {
            [Console]::OutputEncoding = $OldEncoding
        }
    }

    Set-PSReadLineKeyHandler -Key Ctrl+r -BriefDescription 'Search history with fzf' -ScriptBlock {
        $Line = $null
        $Cursor = $null
        [Microsoft.PowerShell.PSConsoleReadLine]::GetBufferState([ref]$Line, [ref]$Cursor)

        # Newest first, each command once. fzf works by line, so skip longer ones
        $Seen = New-Object 'System.Collections.Generic.HashSet[string]'
        $Commands = @([Microsoft.PowerShell.PSConsoleReadLine]::GetHistoryItems().CommandLine)
        [array]::Reverse($Commands)
        if ($PSVersionTable.PSVersion.Major -lt 6) { $Line = $Line.Replace('"', '\"') } # 5.1 loses quotes
        $Pick = $Commands | Where-Object { $_ -and $_ -notmatch "`n" -and $Seen.Add($_) } |
            Invoke-Fzf --scheme=history "--query=$Line"

        [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
        if ($Pick) {
            [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
            [Microsoft.PowerShell.PSConsoleReadLine]::Insert($Pick)
        }
    }

    Set-PSReadLineKeyHandler -Key Ctrl+t -BriefDescription 'Insert files picked with fzf' -ScriptBlock {
        $Files = Invoke-Fzf --multi | ForEach-Object {
            if ($_ -match "[^\w.\\/:-]") { "'" + $_.Replace("'", "''") + "'" } else { $_ }
        }
        [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
        if ($Files) { [Microsoft.PowerShell.PSConsoleReadLine]::Insert($Files -join ' ') }
    }

    Set-PSReadLineKeyHandler -Key Alt+c -BriefDescription 'Go to a folder picked with fzf' -ScriptBlock {
        $Folder = Invoke-Fzf --walker=dir
        if ($Folder) { Set-Location -LiteralPath $Folder }
        [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
    }
}

# --- Chocolatey tab completion, see https://ch0.co/tab-completion ---
$ChocolateyProfile = "$env:ChocolateyInstall\helpers\chocolateyProfile.psm1"
if ($env:ChocolateyInstall -and (Test-Path $ChocolateyProfile)) {
    Import-Module $ChocolateyProfile
}
