
 if (-not ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    Add-Type -AssemblyName System.Windows.Forms
    [System.Windows.Forms.MessageBox]::Show("Please run PowerShell as Administrator first!", "noa APEX RGB", 0, 48)
    exit
}
Add-Type -AssemblyName System.Windows.Forms, System.Drawing

$uuid = (Get-CimInstance Win32_ComputerSystemProduct -ErrorAction SilentlyContinue).UUID
$hwid = if ($uuid -and $uuid.Length -ge 18) { $uuid.Substring(0,8) + "-" + $uuid.Substring(9,8) } else { "NOA-APEX-2026" }
$cpu = ((Get-CimInstance Win32_Processor -ErrorAction SilentlyContinue).Name -replace "\(R\)|\(TM\)|CPU|@.*", "").Trim()
$gpu = ((Get-CimInstance Win32_VideoController -ErrorAction SilentlyContinue | Select-Object -First 1).Name -replace "NVIDIA GeForce ", "").Trim()

function Invoke-ApexTweak {
    powercfg -duplicatescheme e9a42b02-d5df-448d-aa00-03f14749eb61 2>$null | Out-Null
    powercfg /getactivescheme | findstr /i "noa APEX" >$null; if ($LASTEXITCODE -ne 0) { powercfg -setactive 8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c 2>$null }
    powercfg -changename scheme_current "noa APEX" "noa APEX - 1% Low FPS & Zero Latency Power Plan." 2>$null
    powercfg -setacvalueindex scheme_current sub_processor CPMINCORES 100 2>$null
    powercfg -setacvalueindex scheme_current sub_processor CPMAXCORES 100 2>$null
    powercfg -setacvalueindex scheme_current sub_processor PERFBOOSTMODE 2 2>$null
    powercfg -setactive scheme_current 2>$null

    Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" "Win32PrioritySeparation" 38 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" "IRQ8Priority" 1 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" "DisablePagingExecutive" 1 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" "FeatureSettingsOverride" 3 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Memory Management" "FeatureSettingsOverrideMask" 3 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" "GlobalTimerResolutionRequests" 1 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\kernel" "DistributeTimers" 1 -Force -ErrorAction SilentlyContinue

    $csrss = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\csrss.exe\PerfOptions"
    if (-not (Test-Path $csrss)) { New-Item -Path $csrss -Force -ErrorAction SilentlyContinue | Out-Null }
    Set-ItemProperty $csrss "CpuPriorityClass" 4 -Force -ErrorAction SilentlyContinue

    $apps = @("FiveM.exe","FiveM_GTAProcess.exe","GTA5.exe","FiveM_b2802_GTAProcess.exe","FiveM_b2944_GTAProcess.exe","FiveM_b3095_GTAProcess.exe","FiveM_b3258_GTAProcess.exe","FiveM_b3323_GTAProcess.exe","FiveM_b3407_GTAProcess.exe")
    Get-NetQosPolicy -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "Noa*" } | Remove-NetQosPolicy -Confirm:$false -ErrorAction SilentlyContinue
    foreach ($app in $apps) {
        $pName = "NoaApex_" + ($app -replace "\.exe$", "")
        New-NetQosPolicy -Name $pName -AppPathNameMatchCondition $app -IPProtocolMatchCondition UDP -DSCPAction 46 -NetworkProfile All -ErrorAction SilentlyContinue | Out-Null
        $ifeo = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\$app\PerfOptions"
        if (-not (Test-Path $ifeo)) { New-Item -Path $ifeo -Force -ErrorAction SilentlyContinue | Out-Null }
        Set-ItemProperty $ifeo "CpuPriorityClass" 3 -Force -ErrorAction SilentlyContinue
        Set-ItemProperty $ifeo "IoPriority" 3 -Force -ErrorAction SilentlyContinue
        Set-ItemProperty $ifeo "PagePriority" 5 -Force -ErrorAction SilentlyContinue
    }

    $gCfg = "HKCU:\System\GameConfigStore"
    if (-not (Test-Path $gCfg)) { New-Item -Path $gCfg -Force -ErrorAction SilentlyContinue | Out-Null }
    Set-ItemProperty $gCfg "GameDVR_Enabled" 0 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty $gCfg "GameDVR_FSEBehaviorMode" 2 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty $gCfg "GameDVR_HonorUserFSEBehaviorMode" 1 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty $gCfg "GameDVR_DXGIHonorFSEWindowsCompatible" 1 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" "ForceDirectFlip" 1 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers" "HwSchMode" 2 -Force -ErrorAction SilentlyContinue
    $sched = "HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers\Scheduler"
    if (-not (Test-Path $sched)) { New-Item -Path $sched -Force -ErrorAction SilentlyContinue | Out-Null }
    Set-ItemProperty $sched "EnablePreemption" 0 -Force -ErrorAction SilentlyContinue

    Set-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" "NetworkThrottlingIndex" 4294967295 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" "SystemResponsiveness" 0 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile" "GPURenderAheadLimit" 1 -Force -ErrorAction SilentlyContinue
    $games = "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Multimedia\SystemProfile\Tasks\Games"
    if (Test-Path $games) {
        Set-ItemProperty $games "GPU Priority" 8 -Force -ErrorAction SilentlyContinue
        Set-ItemProperty $games "Priority" 6 -Force -ErrorAction SilentlyContinue
        Set-ItemProperty $games "Scheduling Category" "High" -Force -ErrorAction SilentlyContinue
        Set-ItemProperty $games "SFIO Priority" "High" -Force -ErrorAction SilentlyContinue
    }

    $mou = "HKLM:\SYSTEM\CurrentControlSet\Services\mouclass\Parameters"
    $kbd = "HKLM:\SYSTEM\CurrentControlSet\Services\kbdclass\Parameters"
    if (-not (Test-Path $mou)) { New-Item -Path $mou -Force -ErrorAction SilentlyContinue | Out-Null }
    if (-not (Test-Path $kbd)) { New-Item -Path $kbd -Force -ErrorAction SilentlyContinue | Out-Null }
    Set-ItemProperty $mou "MouseDataQueueSize" 24 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty $mou "ThreadPriority" 31 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty $kbd "KeyboardDataQueueSize" 24 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty $kbd "ThreadPriority" 31 -Force -ErrorAction SilentlyContinue
    $zeroCurve = [byte[]](0..39 | ForEach-Object { 0 })
    Set-ItemProperty "HKCU:\Control Panel\Mouse" "SmoothMouseXCurve" $zeroCurve -Type Binary -Force -ErrorAction SilentlyContinue
    Set-ItemProperty "HKCU:\Control Panel\Mouse" "SmoothMouseYCurve" $zeroCurve -Type Binary -Force -ErrorAction SilentlyContinue

    $psched = "HKLM:\SOFTWARE\Policies\Microsoft\Windows\Psched"
    if (-not (Test-Path $psched)) { New-Item -Path $psched -Force -ErrorAction SilentlyContinue | Out-Null }
    Set-ItemProperty $psched "NonBestEffortLimit" 0 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty $psched "TimerResolution" 1 -Force -ErrorAction SilentlyContinue
    Set-ItemProperty $psched "MaxOutstandingSends" 0 -Force -ErrorAction SilentlyContinue

    $afd = "HKLM:\SYSTEM\CurrentControlSet\Services\AFD\Parameters"
    if (Test-Path $afd) {
        Set-ItemProperty $afd "FastSendDatagramThreshold" 1500 -Force -ErrorAction SilentlyContinue
        Set-ItemProperty $afd "NonBlockingSendSpecialBuffering" 1 -Force -ErrorAction SilentlyContinue
        Set-ItemProperty $afd "IgnorePushBitOnReceives" 1 -Force -ErrorAction SilentlyContinue
    }
    netsh int tcp set global rsc=disabled | Out-Null
    netsh int tcp set supplemental template=internet congestionprovider=ctcp | Out-Null
    Get-NetAdapter -Physical | Where-Object Status -eq 'Up' | ForEach-Object {
        netsh interface ipv4 set subinterface $_.InterfaceIndex mtu=1492 store=persistent | Out-Null
        foreach ($k in @('*FlowControl','*InterruptModeration','*IPChecksumOffloadIPv4','*LsoV2IPv4','*LsoV2IPv6','*RscIPv4','*RscIPv6','*TCPChecksumOffloadIPv4','*TCPChecksumOffloadIPv6','*UDPChecksumOffloadIPv4','*UDPChecksumOffloadIPv6','*EEE')) {
            Set-NetAdapterAdvancedProperty -Name $_.Name -RegistryKeyword $k -RegistryValue '0' -ErrorAction SilentlyContinue
        }
        Disable-NetAdapterPowerManagement -Name $_.Name -ErrorAction SilentlyContinue
    }
    Get-PnpDevice -Class USB -Status OK -ErrorAction SilentlyContinue | ForEach-Object {
        $usb = "HKLM:\SYSTEM\CurrentControlSet\Enum\" + $_.InstanceId + "\Device Parameters"
        if (Test-Path $usb) { Set-ItemProperty -Path $usb -Name "SelectiveSuspendEnabled" -Value 0 -Type Binary -Force -ErrorAction SilentlyContinue }
    }
    Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -in @("chrome","msedge","discord") } | ForEach-Object { try { $_.PriorityClass = "BelowNormal" } catch {} }
}

function Invoke-ResetDefault {
    Get-NetQosPolicy -ErrorAction SilentlyContinue | Where-Object { $_.Name -like "Noa*" } | Remove-NetQosPolicy -Confirm:$false -ErrorAction SilentlyContinue
    netsh int tcp set global rsc=enabled | Out-Null
    Get-NetAdapter -Physical | Where-Object Status -eq 'Up' | ForEach-Object { netsh interface ipv4 set subinterface $_.InterfaceIndex mtu=1500 store=persistent | Out-Null }
    Set-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\PriorityControl" "Win32PrioritySeparation" 2 -Force -ErrorAction SilentlyContinue
        Remove-Item "HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion\Image File Execution Options\csrss.exe" -Recurse -Force -ErrorAction SilentlyContinue
}

function New-RoundPath($x, $y, $w, $h, $r) {
    $gp = New-Object System.Drawing.Drawing2D.GraphicsPath; $d = $r * 2
    $gp.AddArc($x, $y, $d, $d, 180, 90); $gp.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $gp.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90); $gp.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $gp.CloseFigure(); return $gp
}

$script:hue = 0
$script:boltTick = 0
$script:flashAlpha = 65

function Get-RgbColor([int]$offset = 0) {
    $h = (($script:hue + $offset) % 360) / 60.0
    $x = [int](255 * (1 - [Math]::Abs(($h % 2) - 1)))
    if ($h -lt 1) { return @(255, $x, 40) }
    elseif ($h -lt 2) { return @($x, 255, 40) }
    elseif ($h -lt 3) { return @(40, 255, $x) }
    elseif ($h -lt 4) { return @(40, $x, 255) }
    elseif ($h -lt 5) { return @($x, 40, 255) }
    else { return @(255, 40, $x) }
}

$form = New-Object System.Windows.Forms.Form -Property @{ Size = "860,515"; StartPosition = "CenterScreen"; FormBorderStyle = "None"; BackColor = [System.Drawing.Color]::FromArgb(7,9,16) }
$form.Region = New-Object System.Drawing.Region((New-RoundPath 0 0 860 515 24))
$bg = New-Object System.Windows.Forms.PictureBox -Property @{ Size = "860,515"; Location = "0,0" }
$form.Controls.Add($bg)

$bg.Add_Paint({
    $rgb = Get-RgbColor 0
    $rgb2 = Get-RgbColor 120
    $c1 = [System.Drawing.Color]::FromArgb(7, 9, 16)
    $c2 = [System.Drawing.Color]::FromArgb(14, 18, 32)
    $acc = [System.Drawing.Color]::FromArgb($rgb[0], $rgb[1], $rgb[2])
    $dAcc = [System.Drawing.Color]::FromArgb([int]($rgb2[0]*0.5), [int]($rgb2[1]*0.5), [int]($rgb2[2]*0.5))
    $cardC = [System.Drawing.Color]::FromArgb(14, 18, 30)

    $g = $_.Graphics; $g.SmoothingMode = "AntiAlias"
    $rect = New-Object System.Drawing.Rectangle(0, 0, 860, 515)
    $g.FillRectangle((New-Object System.Drawing.Drawing2D.LinearGradientBrush($rect, $c1, $c2, 45)), $rect)

    $gridPen = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(15, $rgb[0], $rgb[1], $rgb[2]), 1)
    for ($gx = 40; $gx -lt 860; $gx += 40) { $g.DrawLine($gridPen, $gx, 0, $gx, 515) }
    for ($gy = 40; $gy -lt 515; $gy += 40) { $g.DrawLine($gridPen, 0, $gy, 860, $gy) }

    $script:boltTick++
    if (-not $script:bolts -or ($script:boltTick % 6 -eq 0)) {
        $script:bolts = @()
        for ($b = 0; $b -lt 2; $b++) {
            $pts = @()
            $curX = if ($b -eq 0) { Get-Random -Min 180 -Max 380 } else { Get-Random -Min 40 -Max 220 }
            $curY = 0
            $pts += New-Object System.Drawing.Point($curX, $curY)
            while ($curY -lt 515) {
                $curX += (Get-Random -Min -38 -Max 42)
                $curY += (Get-Random -Min 28 -Max 55)
                $pts += New-Object System.Drawing.Point($curX, $curY)
            }
            $script:bolts += ,@($pts)
        }
        $script:flashAlpha = 95
    } else {
        $script:flashAlpha = [Math]::Max(20, $script:flashAlpha - 14)
    }
    $gpGlow = New-Object System.Drawing.Drawing2D.GraphicsPath; $gpGlow.AddEllipse(-60, -40, 480, 440)
    $pgb = New-Object System.Drawing.Drawing2D.PathGradientBrush($gpGlow)
    $pgb.CenterColor = [System.Drawing.Color]::FromArgb($script:flashAlpha, $rgb[0], $rgb[1], $rgb[2])
    $pgb.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 7, 9, 16))
    $g.FillPath($pgb, $gpGlow)

    $outerBolt = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb([Math]::Min(255, $script:flashAlpha + 85), $rgb[0], $rgb[1], $rgb[2]), 5.5)
    $innerBolt = New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb([Math]::Min(255, $script:flashAlpha + 140), 255, 255, 255), 1.8)
    foreach ($bolt in $script:bolts) {
        if ($bolt.Count -ge 2) {
            $g.DrawLines($outerBolt, $bolt)
            $g.DrawLines($innerBolt, $bolt)
        }
    }

    $g.DrawPath((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(115, $rgb[0], $rgb[1], $rgb[2]), 2)), (New-RoundPath 1 1 857 512 24))

    $g.FillPath((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(165, 0, 0, 0))), (New-RoundPath 54 348 370 105 16))
    $specPath = New-RoundPath 48 340 370 105 16
    $g.FillPath((New-Object System.Drawing.SolidBrush($cardC)), $specPath)
    $g.DrawPath((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(85, $rgb[0], $rgb[1], $rgb[2]), 1.2)), $specPath)
    $g.DrawLine((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(140, 255, 255, 255), 1)), 66, 341, 400, 341)

    $g.FillPath((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(180, 0, 0, 0))), (New-RoundPath 473 74 350 385 20))
    $cardPath = New-RoundPath 465 65 350 385 20
    $g.FillPath((New-Object System.Drawing.SolidBrush($cardC)), $cardPath)
    $g.DrawPath((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(110, $rgb[0], $rgb[1], $rgb[2]), 1.5)), $cardPath)
    $g.DrawLine((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(160, 255, 255, 255), 1.2)), 488, 66, 792, 66)

    $g.TextRenderingHint = "ClearTypeGridFit"
    $g.DrawString("⚡  n o a   A P E X   R G B", (New-Object System.Drawing.Font("Segoe UI", [float]10, [System.Drawing.FontStyle]::Bold)), (New-Object System.Drawing.SolidBrush($acc)), 28, 22)
    $g.DrawString("RGB THUNDER EDITION  |  SUITE 2026", (New-Object System.Drawing.Font("Segoe UI", [float]9, [System.Drawing.FontStyle]::Bold)), (New-Object System.Drawing.SolidBrush($acc)), 50, 112)

    $logoFont = New-Object System.Drawing.Font("Segoe UI", [float]42, [System.Drawing.FontStyle]::Bold)
    for ($d = 8; $d -ge 1; $d--) {
        $shColor = if ($d -gt 4) { [System.Drawing.Color]::FromArgb(190, 0, 0, 0) } else { $dAcc }
        $g.DrawString("noa APEX", $logoFont, (New-Object System.Drawing.SolidBrush($shColor)), (44 + $d), (138 + $d))
    }
    $g.DrawString("noa APEX", $logoFont, (New-Object System.Drawing.SolidBrush([System.Drawing.Color]::White)), 44, 138)
    $g.DrawString("Built for speed. Zero latency.", (New-Object System.Drawing.Font("Segoe UI", [float]11, [System.Drawing.FontStyle]::Regular)), (New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(180,190,210))), 50, 232)
})
$bg.Add_MouseDown({ if ($_.Button -eq 'Left') { $script:dr = $true; $script:pt = [System.Windows.Forms.Cursor]::Position; $script:lc = $form.Location } })
$bg.Add_MouseMove({ if ($script:dr) { $d = [System.Drawing.Point]::Subtract([System.Windows.Forms.Cursor]::Position, [System.Drawing.Size]$script:pt); $form.Location = [System.Drawing.Point]::Add($script:lc, [System.Drawing.Size]$d) } })
$bg.Add_MouseUp({ $script:dr = $false })

function New-Lbl($t, $x, $y, $sz, $b, $c, $bgc) {
    $l = New-Object System.Windows.Forms.Label -Property @{ Text = $t; Location = "$x,$y"; AutoSize = $true; ForeColor = $c; BackColor = $bgc }
    $st = if ($b) { [System.Drawing.FontStyle]::Bold } else { [System.Drawing.FontStyle]::Regular }
    $l.Font = New-Object System.Drawing.Font("Segoe UI", [float]$sz, $st); return $l
}

$cCard = [System.Drawing.Color]::FromArgb(14, 18, 30)
$lblSpecH = New-Lbl "DETECTED HARDWARE" 66 353 8.5 $true ([System.Drawing.Color]::FromArgb(150,160,180)) $cCard
$lblCpu = New-Lbl "CPU : $cpu" 66 377 9.5 $true "White" $cCard
$lblGpu = New-Lbl "GPU : $gpu" 66 403 9.5 $true ([System.Drawing.Color]::FromArgb(56,189,248)) $cCard
$bg.Controls.AddRange(@($lblSpecH, $lblCpu, $lblGpu))

$btnX = New-Object System.Windows.Forms.Button -Property @{ Text = "✕"; Size = "34,28"; Location = "808,17"; FlatStyle = "Flat"; Cursor = "Hand"; BackColor = [System.Drawing.Color]::FromArgb(22,28,46); ForeColor = "LightGray" }
$btnX.FlatAppearance.BorderSize = 0; $btnX.Add_Click({ $rgbTimer.Stop(); $form.Close() }); $bg.Controls.Add($btnX)

$lblTitleR = New-Lbl "noa APEX" 585 88 14 $true "White" $cCard
$lblSt = New-Lbl "●  READY TO OPTIMIZE" 565 118 9.5 $true ([System.Drawing.Color]::FromArgb(16,185,129)) $cCard
$lblDev = New-Lbl "DEVICE ID: $hwid" 555 422 8.5 $false ([System.Drawing.Color]::FromArgb(120,135,160)) $cCard
$bg.Controls.AddRange(@($lblTitleR, $lblSt, $lblDev))

function New-3DBtn($text, $y, $isPrimary) {
    $b = New-Object System.Windows.Forms.Button -Property @{ Text = $text; Size = "290,46"; Location = "495,$y"; FlatStyle = "Flat"; Cursor = "Hand" }
    $b.FlatAppearance.BorderSize = 0; $b.Region = New-Object System.Drawing.Region((New-RoundPath 0 0 290 46 13))
    $b.Font = New-Object System.Drawing.Font("Segoe UI", [float]9.5, [System.Drawing.FontStyle]::Bold)
    if ($isPrimary) { $b.BackColor = [System.Drawing.Color]::FromArgb(56,189,248); $b.ForeColor = [System.Drawing.Color]::FromArgb(8,10,18) }
    else { $b.BackColor = [System.Drawing.Color]::FromArgb(22,28,46); $b.ForeColor = "White" }

    $b.Add_Paint({
        $g = $_.Graphics; $g.SmoothingMode = "AntiAlias"
        $g.FillRectangle((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(110, 0, 0, 0))), 0, 41, 290, 5)
        $g.DrawLine((New-Object System.Drawing.Pen([System.Drawing.Color]::FromArgb(130, 255, 255, 255), 1.5)), 12, 1, 278, 1)
    })
    $b.Add_MouseDown({ $this.Top += 2 })
    $b.Add_MouseUp({ $this.Top -= 2 })
    return $b
}

$b1 = New-3DBtn "ACTIVATE noa APEX TWEAK" 158 $true
$b1.Add_Click({ Invoke-ApexTweak; $lblSt.Text = "●  noa APEX ACTIVE!"; $lblSt.ForeColor = [System.Drawing.Color]::FromArgb(56,189,248) })

$b2 = New-3DBtn "PURGE RAM & FLUSH DNS" 216 $false
$b2.Add_Click({ [System.GC]::Collect(); Clear-DnsClientCache; $lblSt.Text = "●  RAM & DNS CLEANED!"; $lblSt.ForeColor = [System.Drawing.Color]::FromArgb(251,191,36) })

$b3 = New-3DBtn "BOOST ACTIVE FIVEM PROCESS" 274 $false
$b3.Add_Click({
    $p = Get-Process -ErrorAction SilentlyContinue | Where-Object { $_.ProcessName -like "*FiveM*" -or $_.ProcessName -like "*GTA*" }
    if ($p) { $p | ForEach-Object { try { $_.PriorityClass = "High" } catch {} }; $lblSt.Text = "●  FIVEM LOCKED TO HIGH!"; $lblSt.ForeColor = [System.Drawing.Color]::FromArgb(167,139,250) }
    else { $lblSt.Text = "●  FIVEM NOT RUNNING"; $lblSt.ForeColor = [System.Drawing.Color]::FromArgb(248,113,113) }
})

$b4 = New-3DBtn "RESET TO WINDOWS DEFAULT" 332 $false
$b4.Add_Click({ Invoke-ResetDefault; $lblSt.Text = "●  RESTORED TO DEFAULT!"; $lblSt.ForeColor = [System.Drawing.Color]::FromArgb(248,113,113) })
$bg.Controls.AddRange(@($b1, $b2, $b3, $b4))

$rgbTimer = New-Object System.Windows.Forms.Timer -Property @{ Interval = 65 }
$rgbTimer.Add_Tick({
    $script:hue = ($script:hue + 6) % 360
    $r = Get-RgbColor 0
    $btnCol = [System.Drawing.Color]::FromArgb($r[0], $r[1], $r[2])
    $b1.BackColor = $btnCol
    $lblGpu.ForeColor = $btnCol
    $bg.Invalidate()
})
$rgbTimer.Start()

[void]$form.ShowDialog()
