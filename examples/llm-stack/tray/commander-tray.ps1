# Commander LLM in the Windows notification area: start, stop, unload VRAM, and monitor GPU.
#
# Built on WinForms NotifyIcon (no compiler, no installer, single-instance mutex, cached GDI
# icons, non-blocking async WSL polling). Lives right next to docker-compose.yml and resolves
# its own WSL distro and stack path automatically from $PSScriptRoot.
#
# Run directly:  powershell -ExecutionPolicy Bypass -File tray\commander-tray.ps1
# Windowless:    tray\commander-tray.cmd
# Auto-logon:    powershell -ExecutionPolicy Bypass -File tray\install-commander-tray.ps1

Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing

$ErrorActionPreference = 'Stop'

# Single instance only: prevent duplicate tray icons.
$script:mutex = New-Object System.Threading.Mutex($false, 'Local\CommanderLlmTray')
if (-not $script:mutex.WaitOne(0)) {
    [System.Windows.Forms.MessageBox]::Show(
        "Commander LLM tray is already running.`n`nIf you cannot see the coloured dot, " +
        "click the ^ arrow next to the clock and drag it onto the taskbar.",
        'Commander LLM', 'OK', 'Information') | Out-Null
    exit 0
}

# Resolve WSL distro and Linux stack directory dynamically from $PSScriptRoot.
$Distro = 'Ubuntu'
$TrayDirWsl = ''
$StackDirWsl = ''
if ($PSScriptRoot -match '^\\\\wsl(?:\.localhost|\$)\\([^\\]+)\\(.+)$') {
    $Distro = $Matches[1]
    $TrayDirWsl = '/' + ($Matches[2] -replace '\\', '/')
    $StackDirWsl = ($TrayDirWsl -replace '/[^/]+$', '')
} else {
    # Fallback when copied to a Windows drive: convert via wslpath.
    $p = New-Object System.Diagnostics.ProcessStartInfo
    $p.FileName = 'wsl.exe'
    $escaped = $PSScriptRoot -replace '\\', '/'
    $p.Arguments = "-d $Distro -- wslpath -u `"$escaped`""
    $p.UseShellExecute = $false
    $p.CreateNoWindow = $true
    $p.RedirectStandardOutput = $true
    $proc = [System.Diagnostics.Process]::Start($p)
    $TrayDirWsl = $proc.StandardOutput.ReadToEnd().Trim()
    $proc.WaitForExit()
    $StackDirWsl = ($TrayDirWsl -replace '/[^/]+$', '')
}

$Compose = "$StackDirWsl/docker-compose.yml"
$StatusScript = "$TrayDirWsl/commander-status.sh"
$Endpoint = 'http://127.0.0.1:9292'

# Run WSL commands completely windowless (no console flash).
function New-WslProcess([string]$BashLine, [bool]$Capture) {
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = 'wsl.exe'
    $psi.Arguments = "-d $Distro -- bash -lc `"$BashLine`""
    $psi.UseShellExecute = $false
    $psi.CreateNoWindow = $true
    $psi.RedirectStandardOutput = $Capture
    $psi.RedirectStandardError = $Capture
    return [System.Diagnostics.Process]::Start($psi)
}

function Invoke-Wsl([string]$BashLine) {
    [void](New-WslProcess $BashLine $false)
}

# Build dot icons ONCE at startup so GetHicon() never leaks GDI handles.
function New-DotIcon([System.Drawing.Color]$Fill) {
    $bmp = New-Object System.Drawing.Bitmap 16, 16
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.SmoothingMode = 'AntiAlias'
    $g.Clear([System.Drawing.Color]::Transparent)
    $brush = New-Object System.Drawing.SolidBrush $Fill
    $g.FillEllipse($brush, 1, 1, 14, 14)
    $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::FromArgb(90, 0, 0, 0)), 1
    $g.DrawEllipse($pen, 1, 1, 14, 14)
    $brush.Dispose(); $pen.Dispose(); $g.Dispose()
    $icon = [System.Drawing.Icon]::FromHandle($bmp.GetHicon())
    $bmp.Dispose()
    return $icon
}

$IconDown     = New-DotIcon ([System.Drawing.Color]::FromArgb(120, 120, 128)) # Stopped (grey)
$IconStarting = New-DotIcon ([System.Drawing.Color]::FromArgb(230, 170, 40))  # Starting (amber)
$IconIdle     = New-DotIcon ([System.Drawing.Color]::FromArgb(60, 190, 90))   # Up & idle (green)
$IconLoaded   = New-DotIcon ([System.Drawing.Color]::FromArgb(233, 84, 32))   # Model hot in VRAM (Ubuntu orange)
$IconBroken   = New-DotIcon ([System.Drawing.Color]::FromArgb(215, 70, 70))   # Error / unhealthy (red)

$notify = New-Object System.Windows.Forms.NotifyIcon
$notify.Icon = $IconDown
$notify.Text = 'Commander LLM: checking...'
$notify.Visible = $true

$menu = New-Object System.Windows.Forms.ContextMenuStrip
$notify.ContextMenuStrip = $menu

function Add-Item([string]$Text, [scriptblock]$OnClick) {
    $item = New-Object System.Windows.Forms.ToolStripMenuItem
    $item.Text = $Text
    if ($OnClick) { $item.add_Click($OnClick) } else { $item.Enabled = $false }
    [void]$menu.Items.Add($item)
    return $item
}
function Add-Sep { [void]$menu.Items.Add((New-Object System.Windows.Forms.ToolStripSeparator)) }

# Live status readout (disabled items)
$itemState = Add-Item 'Commander LLM: checking...' $null
$itemModel = Add-Item '  model: —' $null
$itemGpu   = Add-Item '  GPU: —' $null
Add-Sep

$script:containerName = 'commander-llama-swap'

$itemStart = Add-Item 'Start LLM stack' {
    Invoke-Wsl "cd '$StackDirWsl' && docker compose -f '$Compose' up -d"
    $notify.ShowBalloonTip(3500, 'Commander LLM', 'Starting llama-swap on :9292...', 'Info')
}
$itemUnload = Add-Item 'Unload model (free VRAM now)' {
    Invoke-Wsl "curl -sf -X POST '$Endpoint/unload' >/dev/null 2>&1 || true"
    $notify.ShowBalloonTip(3000, 'Commander LLM', 'Unloading active model to free GPU VRAM (server stays up).', 'Info')
}
$itemStop = Add-Item 'Stop LLM stack' {
    Invoke-Wsl "cd '$StackDirWsl' && docker compose -f '$Compose' down"
    $notify.ShowBalloonTip(3500, 'Commander LLM', 'Stopping llama-swap container.', 'Info')
}
Add-Sep

[void](Add-Item 'Watch llama-swap logs...' {
    $c = $script:containerName
    Start-Process 'wsl.exe' -ArgumentList "-d $Distro -- bash -lc `"docker logs -f --tail 80 $c`""
})
[void](Add-Item 'Open llama-swap UI (:9292)...' {
    Start-Process "$Endpoint/ui/"
})
Add-Sep

[void](Add-Item 'Close this tray (leaves stack running)' {
    $notify.Visible = $false
    [System.Windows.Forms.Application]::Exit()
})

$script:pending = $null
$script:consecutiveFailures = 0

function Update-From([hashtable]$s) {
    if ($s.ContainsKey('container_name') -and $s['container_name']) {
        $script:containerName = $s['container_name']
    }
    $cstate = if ($s.ContainsKey('container')) { $s['container'] } else { 'absent' }
    $health = if ($s.ContainsKey('health')) { $s['health'] } else { '-' }
    $loaded = if ($s.ContainsKey('loaded_model')) { $s['loaded_model'] } else { 'none' }
    $mcount = if ($s.ContainsKey('models_count')) { [int]$s['models_count'] } else { 0 }

    if ($cstate -ne 'running') {
        $state = 'Stopped'
        $icon = $IconDown
        $modelLine = 'server offline (:9292)'
    } elseif ($health -eq 'unhealthy') {
        $state = 'Unhealthy'
        $icon = $IconBroken
        $modelLine = 'check docker logs'
    } elseif ($health -eq 'starting') {
        $state = 'Starting...'
        $icon = $IconStarting
        $modelLine = 'waiting for :9292/health'
    } elseif ($loaded -and $loaded -ne 'none') {
        $state = 'Model loaded'
        $icon = $IconLoaded
        $modelLine = "loaded: $loaded ($mcount available)"
    } else {
        $state = 'Ready (idle)'
        $icon = $IconIdle
        $modelLine = "idle ($mcount profiles on :9292)"
    }

    $gpu = ''
    $gpuShort = ''
    if ($s.ContainsKey('gpu_used_mb') -and $s.ContainsKey('gpu_total_mb')) {
        $usedGb  = [math]::Round([int]$s['gpu_used_mb'] / 1024, 1)
        $totalGb = [math]::Round([int]$s['gpu_total_mb'] / 1024, 1)
        $freeGb  = [math]::Round(([int]$s['gpu_total_mb'] - [int]$s['gpu_used_mb']) / 1024, 1)
        $extra = ''
        if ($s.ContainsKey('gpu_util') -and $s.ContainsKey('gpu_temp')) {
            $extra = " | $($s['gpu_util'])% $($s['gpu_temp'])C"
        }
        $gpu = "VRAM $usedGb/$totalGb GB ($freeGb GB free)$extra"
        $gpuShort = "VRAM $usedGb/$totalGb GB"
    }

    $notify.Icon = $icon
    $itemState.Text = "Commander LLM: $state"
    $itemModel.Text = "  $modelLine"
    $itemGpu.Text   = if ($gpu) { "  $gpu" } else { '  GPU: n/a' }

    $itemStart.Enabled  = ($cstate -ne 'running')
    $itemStop.Enabled   = ($cstate -eq 'running')
    $itemUnload.Enabled = ($cstate -eq 'running' -and $loaded -and $loaded -ne 'none')

    # NotifyIcon.Text throws above 63 chars — always clamp cleanly.
    $tip = if ($loaded -and $loaded -ne 'none') {
        "Commander: $loaded`n$gpuShort"
    } else {
        "Commander LLM: $state`n$gpuShort"
    }
    if ($tip.Length -gt 62) { $tip = $tip.Substring(0, 62) }
    $notify.Text = $tip
}

$notify.ShowBalloonTip(5000, 'Commander LLM',
    'Tray is running. Click the ^ arrow by the clock to drag the dot onto the taskbar.', 'Info')

$timer = New-Object System.Windows.Forms.Timer
$timer.Interval = 3000
$timer.add_Tick({
    if ($null -eq $script:pending) {
        try {
            $script:pending = New-WslProcess "bash '$StatusScript'" $true
        } catch {
            $script:pending = $null
            $notify.Icon = $IconBroken
            $notify.Text = 'Commander LLM: cannot reach WSL'
            $itemState.Text = 'Cannot reach WSL'
        }
        return
    }
    if (-not $script:pending.HasExited) { return }

    $out = $script:pending.StandardOutput.ReadToEnd()
    [void]$script:pending.StandardError.ReadToEnd()
    $script:pending.Dispose()
    $script:pending = $null

    $s = @{}
    foreach ($line in $out -split "`n") {
        $kv = $line.Trim() -split '=', 2
        if ($kv.Count -eq 2 -and $kv[0]) { $s[$kv[0]] = $kv[1] }
    }

    if ($s.Count -eq 0) {
        $script:consecutiveFailures++
        if ($script:consecutiveFailures -ge 2) {
            $notify.Icon = $IconBroken
            $itemState.Text = 'WSL is not answering'
            $itemModel.Text = "  try: wsl.exe -d $Distro"
            $itemGpu.Text = ''
            $notify.Text = 'Commander LLM: WSL not answering'
        }
        return
    }
    $script:consecutiveFailures = 0
    Update-From $s
})
$timer.Start()

$notify.add_MouseClick({
    param($sender, $e)
    if ($e.Button -eq [System.Windows.Forms.MouseButtons]::Left) {
        $menu.Show([System.Windows.Forms.Cursor]::Position)
    }
})

[System.Windows.Forms.Application]::Run((New-Object System.Windows.Forms.ApplicationContext))

$notify.Visible = $false
$notify.Dispose()
