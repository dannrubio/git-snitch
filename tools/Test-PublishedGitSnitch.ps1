# Requires PowerShell 7. Uses ProcessStartInfo.ArgumentList and raw stdout bytes.
[CmdletBinding()]
param([Parameter(Mandatory)][string]$Executable)
$ErrorActionPreference = 'Stop'
if ($PSVersionTable.PSVersion.Major -lt 7) { throw 'PowerShell 7 required.' }
$exe = (Resolve-Path -LiteralPath $Executable).Path
$root = Join-Path ([IO.Path]::GetTempPath()) ('git-snitch-smoke-' + [guid]::NewGuid())
$utf8 = [Text.UTF8Encoding]::new($false, $true)
function Invoke-CheckedProcess([string]$File, [string[]]$Arguments, [int]$Expected = 0) {
    $start = [Diagnostics.ProcessStartInfo]::new($File)
    $start.WorkingDirectory = $root
    $start.UseShellExecute = $false
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($arg in $Arguments) { $start.ArgumentList.Add($arg) }
    $p = [Diagnostics.Process]::Start($start)
    $bytes = [IO.MemoryStream]::new()
    try {
        $outTask = $p.StandardOutput.BaseStream.CopyToAsync($bytes)
        $errTask = $p.StandardError.ReadToEndAsync()
        if (!$p.WaitForExit(45000)) { throw "Process timeout: $File" }
        if (![Threading.Tasks.Task]::WaitAll([Threading.Tasks.Task[]]@($outTask,$errTask),5000)) { throw 'Output drain timeout.' }
        if ($p.ExitCode -ne $Expected) { throw "Unexpected exit $($p.ExitCode): $($errTask.Result)" }
        $raw = $bytes.ToArray()
        if ($raw.Length -ge 3 -and $raw[0] -eq 239 -and $raw[1] -eq 187 -and $raw[2] -eq 191) { throw 'Unexpected UTF-8 BOM.' }
        [pscustomobject]@{ Out = $utf8.GetString($raw); Err = $errTask.Result }
    } finally {
        try { if (!$p.HasExited) { $p.Kill($true); $null = $p.WaitForExit(5000) } } finally { $p.Dispose(); $bytes.Dispose() }
    }
}
function Assert-True([bool]$Condition,[string]$Message) { if (!$Condition) { throw $Message } }
function Git([string[]]$Arguments) { $null = Invoke-CheckedProcess $git $Arguments }
$git = (Get-Command git -CommandType Application | Select-Object -First 1).Source
$oldPath = $env:PATH
New-Item -ItemType Directory -Path $root | Out-Null
try {
    Git @('init','-q')
    Git @('config','user.name','Smoke')
    Git @('config','user.email','smoke@example.invalid')
    Git @('config','commit.gpgsign','false')
    Git @('config','core.autocrlf','false')
    $name = 'sample file.cs'
    $author = 'Jos' + [char]0xE9
    $code = '// caf' + [char]0xE9 + ' ' + [char]0x65E5 + [char]0x672C + ' ' + [char]::ConvertFromUtf32(0x1F600)
    [IO.File]::WriteAllText((Join-Path $root $name), "$code`n", $utf8)
    Git @('add','--',$name)
    Git @('commit','-q','-m','first','--author',"$author <smoke@example.invalid>")
    [IO.File]::AppendAllText((Join-Path $root $name), "second`nthird`n", $utf8)
    Git @('add','--',$name)
    Git @('commit','-q','-m','second','--author','Alice <smoke@example.invalid>')
    $help = Invoke-CheckedProcess $exe @('--help')
    Assert-True ($help.Out.Contains('Usage: git-snitch')) 'Help missing.'
    $text = Invoke-CheckedProcess $exe @($name)
    Assert-True ($text.Out.Contains($code) -and $text.Out.Contains($author) -and !$text.Err) 'Text Unicode or stderr mismatch.'
    $explicit = Invoke-CheckedProcess $exe @('--format','text','--',$name)
    Assert-True ($explicit.Out -ceq $text.Out) 'Default text mismatch.'
    $json = Invoke-CheckedProcess $exe @('--format','json','--sort','lines','--commits','--',$name)
    $data = $json.Out | ConvertFrom-Json
    Assert-True (!$json.Err -and $data.schemaVersion -eq 1 -and $data.totalLines -eq 3 -and $data.totalAuthors -eq 2) 'JSON counts/schema mismatch.'
    Assert-True ($data.groups[0].author -ceq 'Alice' -and $data.groups[0].lineCount -eq 2 -and $data.groups[1].author -ceq $author -and $data.groups[1].lines[0].code -ceq $code -and $data.groups[1].lines[0].commit -match '^[0-9a-f]{40,64}$') 'JSON attribution mismatch.'
    $filtered = Invoke-CheckedProcess $exe @('--author','alice','--format','json','-w','--',$name)
    Assert-True (($filtered.Out | ConvertFrom-Json).totalLines -eq 2) 'Author filter mismatch.'
    $alias = Invoke-CheckedProcess $exe @('--author','alice','--format','json','--ignore-whitespace','--',$name)
    Assert-True ($alias.Out -ceq $filtered.Out) 'Whitespace alias mismatch.'
    $commits = Invoke-CheckedProcess $exe @('--commits','--',$name)
    Assert-True ($commits.Out -match '\[[0-9a-f]{8}\]') 'Text commit suffix missing.'
    $bad = Invoke-CheckedProcess $exe @('--unknown') 1
    Assert-True (!$bad.Out -and $bad.Err.Contains('git-snitch:')) 'Invalid argument diagnostics mismatch.'
    $missing = Invoke-CheckedProcess $exe @('missing.cs') 1
    Assert-True (!$missing.Out -and $missing.Err.Contains('git-snitch:')) 'Missing file diagnostics mismatch.'
    $env:PATH = (Split-Path $exe -Parent) + [IO.Path]::PathSeparator + $oldPath
    $viaGit = Invoke-CheckedProcess $git @('snitch','--',$name)
    Assert-True (
        ($viaGit.Out -ceq $text.Out) -and !$viaGit.Err
    ) 'Git subcommand output mismatch.'
    Write-Host 'Published executable smoke checks passed.'
} finally {
    $env:PATH = $oldPath
    Remove-Item -LiteralPath $root -Recurse -Force
}
