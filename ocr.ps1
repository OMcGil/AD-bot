param([string]$Img, [string]$Out, [switch]$White, [int]$Scale = 3, [switch]$Lines, [int]$Thresh = 215,
      [string]$Serve, [int]$Parent = 0, [switch]$UserLang, [long]$ChannelWindow = 0, [int]$SubAttempt = 0)
# Розпізнає текст на картинці вбудованим у Windows 10 OCR (Windows.Media.Ocr, англійська) і пише його в $Out.
# Викликає RaidBot.ahk: лічильник нагород у бою ("Rewards: 24") і числа під іконками нагород рейду.
# -White: лишити тільки білий текст (числа поверх іконок) - білі пікселі стають чорними на білому тлі.
#   Windows OCR на коротких числах капризний: те саме число читається не при кожному масштабі,
#   тому пробуємо масштаби 2, 3, 1, 4 по черзі, поки не з'являться цифри.
#   -Thresh: з якої яскравості (кожен канал) піксель вважається білим (за замовчуванням 215).
# -Lines: кожен рядок як "y<Tab>текст", де y - центр рядка в пікселях вихідної картинки (список рейдів:
#   бот шукає рядок з назвою рейду і тисне Create під ним).
# -Serve <тека>: режим сервера. Запуск PowerShell і завантаження OCR коштують ~1 с, тож бот запускає
#   сервер один раз і кладе в теку запити *.req (рядки: картинка, файл результату, ключі як у командному
#   рядку). Сервер сам закривається, коли зникає процес бота (-Parent).
try {
    Add-Type -AssemblyName System.Drawing
    Add-Type -AssemblyName System.Runtime.WindowsRuntime
    $null = [Windows.Storage.StorageFile, Windows.Storage, ContentType = WindowsRuntime]
    $null = [Windows.Media.Ocr.OcrEngine, Windows.Foundation, ContentType = WindowsRuntime]
    $null = [Windows.Graphics.Imaging.BitmapDecoder, Windows.Graphics, ContentType = WindowsRuntime]
    $null = [Windows.Globalization.Language, Windows.Globalization, ContentType = WindowsRuntime]
    $asTask = ([System.WindowsRuntimeSystemExtensions].GetMethods() | Where-Object {
        $_.Name -eq 'AsTask' -and $_.GetParameters().Count -eq 1 -and $_.GetParameters()[0].ParameterType.Name -eq 'IAsyncOperation`1' })[0]
    function Await($op, [Type]$t) { $task = $asTask.MakeGenericMethod($t).Invoke($null, @($op)); $task.Wait(-1) | Out-Null; $task.Result }
    $engine = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage([Windows.Globalization.Language]::new("en-US"))
    # -UserLang (08.12): the languages of this Windows user (German, Chinese, Hindi...) - the Subscribe check reads the
    # YouTube page in the player's own language. Everything else stays English.
    $engineUser = [Windows.Media.Ocr.OcrEngine]::TryCreateFromUserProfileLanguages()
    $subLanguages = @()
    $subEngines = @{}
    $useUser = $false
    $initError = ""
} catch {
    $initError = "ERROR " + $_.Exception.Message
}

# Subscription only. Rotate unique installed recognizers, one per frame.
function SelectSubEngine([int]$attempt) {
    if (!$script:subLanguages.Count) {
        $languages = @($engineUser.RecognizerLanguage, $engine.RecognizerLanguage) + @([Windows.Media.Ocr.OcrEngine]::AvailableRecognizerLanguages)
        foreach ($lang in $languages) {
            if ($lang -and $script:subLanguages.LanguageTag -notcontains $lang.LanguageTag) {
                $script:subLanguages += $lang
            }
        }
        foreach ($known in @($engineUser,$engine)) {
            if ($known) { $script:subEngines[$known.RecognizerLanguage.LanguageTag] = $known }
        }
    }
    $count = $script:subLanguages.Count
    for ($i=0; $i -lt $count; $i++) {
        $lang = $script:subLanguages[($attempt-1+$i) % $count]
        $tag = $lang.LanguageTag
        if (!$script:subEngines.ContainsKey($tag)) {
            try { $script:subEngines[$tag] = [Windows.Media.Ocr.OcrEngine]::TryCreateFromLanguage($lang) }
            catch { $script:subEngines[$tag] = $null }
        }
        if ($script:subEngines[$tag]) { return $script:subEngines[$tag] }
    }
}

# Find the two icons of the channel's notification menu, in original pixels.
# The handle/title locates the header. No localized button text is required.
function Test-ChannelIcons($image, $anchors) {
    foreach ($a in $anchors) {
        $x = $a[0]; $y = $a[1]
        if ($y -lt 65 -or $x -lt 8 -or $x+100 -ge $image.Width) { continue }
        $end = [Math]::Min($image.Height-1, $y+300)
        foreach ($offset in 16,14,18,11,21,26,29,30,32,35,38) {
            $col = $x + $offset
            $top = $y+15
            $prev = [int]$image.GetPixel($col,$top).G
            for ($row=$top+1; $row -le $end; $row++) {
                $v = [int]$image.GetPixel($col,$row).G
                if ([Math]::Abs($prev-$v) -le 3) { continue }
                $h = $row-$top
                $bg = $prev; $prev = $v; $start = $top; $top = $row
                if ($h -lt 24 -or $h -gt 92 -or $offset -gt 0.53*$h -or $offset -lt 0.26*$h) { continue }
                $mid = $start + [int](($h-1)/2)
                if (($mid-$y) -lt 0.9*$h -or ($mid-$y) -gt 4.8*$h) { continue }
                # Follow the solid fill just above the glyphs to both rounded ends.
                $band = $start + [int](0.135*$h)
                $left = $col; $right = $col
                while ($left -gt 0 -and [Math]::Abs($image.GetPixel($left-1,$band).G-$bg) -le 5) { $left-- }
                if ([Math]::Abs($left-$x) -gt 0.42*$h) { continue }
                $limit = [Math]::Min($image.Width-1,$x+10*$h)
                while ($right -lt $limit -and [Math]::Abs($image.GetPixel($right+1,$band).G-$bg) -le 5) { $right++ }
                if ($right-$left -lt 2.5*$h -or $right -ge $limit) { continue }
                # A clipped edge can shift the expected chevron into the text.
                $pad = [int](0.08*$h)
                if ($left -lt $pad -or $right+$pad -ge $image.Width -or
                    [Math]::Abs($image.GetPixel($left-$pad,$mid).G-$bg) -gt 6 -or
                    [Math]::Abs($image.GetPixel($right+$pad,$mid).G-$bg) -gt 6) { continue }
                $scale = $h/40.0
                $inset = [int](22.0*$scale)
                foreach ($dir in 1,-1) {
                    $bell = $left+$inset; $arrow = $right-$inset
                    if ($dir -lt 0) { $bell,$arrow = $arrow,$bell }
                    if ((Test-ChannelGlyph $image $bell $mid $scale $bg $true) -and
                        (Test-ChannelGlyph $image $arrow $mid $scale $bg $false)) { return $true }
                }
            }
        }
    }
    return $false
}

function Test-ChannelGlyph($image,$cx,$cy,$scale,$bg,$bell) {
    # Points on the bell rim and clapper, or on both arms of the V.
    $dots = if ($bell) { -6,-4, 6,-4, -6,0, 6,0, -7,4, 7,4, -5,6, 0,6, 5,6, 0,10, 0,-10 }
            else { -6,-3, -4,-1, -2,1, 0,3, 2,1, 4,-1, 6,-3 }
    $gap = if ($bell) { -11,0, 11,0, -10,-8, 10,-8, 0,-14, 0,14 }
           else { 0,-4, -6,4, 6,4, 0,8, 0,-8 }
    $radius = [int][Math]::Ceiling(2.5*$scale)
    foreach ($dx in (-$radius)..$radius) {
        foreach ($dy in -1,0,1,-2,2,-3,3) {
            $miss = 0
            foreach ($points in @($dots,$gap)) {
                $ink = [object]::ReferenceEquals($points,$dots)
                for ($i=0; $i -lt $points.Length; $i+=2) {
                    $tx = $cx+$dx+[int]($points[$i]*$scale)
                    $ty = $cy+$dy+[int]($points[$i+1]*$scale)
                    if (([Math]::Abs($image.GetPixel($tx,$ty).G-$bg) -gt 72) -ne $ink) { $miss++ }
                    if ($miss -gt 2) { break }
                }
                if ($miss -gt 2) { break }
            }
            if ($miss -le 2) { return $true }
        }
    }
    return $false
}

function Recognize([System.Drawing.Bitmap]$bmpIn, [string]$tmp, [bool]$lines, [int]$scale) {
    $bmpIn.Save($tmp, [System.Drawing.Imaging.ImageFormat]::Png)
    $file = Await ([Windows.Storage.StorageFile]::GetFileFromPathAsync($tmp)) ([Windows.Storage.StorageFile])
    $stream = Await ($file.OpenAsync([Windows.Storage.FileAccessMode]::Read)) ([Windows.Storage.Streams.IRandomAccessStream])
    $dec = Await ([Windows.Graphics.Imaging.BitmapDecoder]::CreateAsync($stream)) ([Windows.Graphics.Imaging.BitmapDecoder])
    $sb = Await ($dec.GetSoftwareBitmapAsync()) ([Windows.Graphics.Imaging.SoftwareBitmap])
    $e = if ($script:useUser -and $engineUser) { $engineUser } else { $engine }
    if ($script:SubAttempt -gt 0) {
        $script:anchors = [System.Collections.ArrayList]::new()
        $e = SelectSubEngine $script:SubAttempt
        if (!$e) { throw 'No OCR language available' }
        $script:subTag = $e.RecognizerLanguage.LanguageTag
    }
    $res = Await ($e.RecognizeAsync($sb)) ([Windows.Media.Ocr.OcrResult])
    $stream.Dispose()
    if ($lines) {
        return (($res.Lines | ForEach-Object {
            $r = ($_.Words | Select-Object -First 1).BoundingRect
            if ($script:SubAttempt -gt 0 -and $r.Y/$scale -gt 70 -and $script:anchors.Count -lt 4 -and
                $_.Text -match '^\s*@?\s*sa(m|rn)[o0]gub(?=\s|$)' -and $_.Text -notmatch '[-|]\s*YouTube') {
                $null = $script:anchors.Add(@([int]($r.X/$scale),[int](($r.Y+$r.Height/2)/$scale)))
            }
            "{0}`t{1}" -f [int](($r.Y + $r.Height / 2) / $scale), $_.Text }) -join "`n")
    }
    return (($res.Lines | ForEach-Object { $_.Text }) -join "`n")
}

# одна картинка -> текст у файл $out
# Read only visible browser button names near the channel header. No clicks.
function ChannelButtons([long]$windowId) {
    if (!$windowId) { return }
    try {
        Add-Type -AssemblyName UIAutomationClient,UIAutomationTypes,WindowsBase -ErrorAction Stop
        $root = [System.Windows.Automation.AutomationElement]::FromHandle([IntPtr]$windowId)
        if ($root.Current.Name -notmatch '^\s*(\(\d+\)\s*)?Samogub(\s*[-|\u2013\u2014]|$)') { return }
        $prop = [System.Windows.Automation.AutomationElement]::ControlTypeProperty
        $docs = [System.Windows.Automation.PropertyCondition]::new($prop,[System.Windows.Automation.ControlType]::Document)
        $buttons = [System.Windows.Automation.PropertyCondition]::new($prop,[System.Windows.Automation.ControlType]::Button)
        $scope = [System.Windows.Automation.TreeScope]::Descendants
        $doc = $root.FindFirst($scope,$docs)
        if (!$doc -or $doc.Current.IsOffscreen) { return }
        $box = $doc.Current.BoundingRectangle
        foreach ($el in $doc.FindAll($scope,$buttons)) {
            $info = $el.Current
            $r = $info.BoundingRectangle
            if ($info.IsOffscreen -or $r.IsEmpty -or $r.Top -lt $box.Top -or $r.Top -gt ($box.Top + 0.7*$box.Height)) { continue }
            $name = $info.Name -replace '[\r\n\t]', ' '
            if ($name -match '(?i)\bSamogub\b' -or ($name.Length -lt 40 -and $r.Left -lt ($box.Left + 0.65*$box.Width))) {
                "BTN`t$name"
            }
        }
    } catch { return }
}

function OcrFile([string]$img, [string]$out, [bool]$white, [int]$scale, [bool]$lines, [int]$thresh) {
    try {
        if ($initError) { throw $initError }
        $tmp = [IO.Path]::ChangeExtension($img, ".ocr.png")
        $src = [System.Drawing.Bitmap]::FromFile($img)
        if ($white) {
            # поріг на рідному розмірі: білий текст -> чорний, решта -> біле
            $bw = New-Object System.Drawing.Bitmap $src.Width, $src.Height
            for ($y = 0; $y -lt $src.Height; $y++) {
                for ($x = 0; $x -lt $src.Width; $x++) {
                    $c = $src.GetPixel($x, $y)
                    $v = if ($c.R -gt $thresh -and $c.G -gt $thresh -and $c.B -gt $thresh) { 0 } else { 255 }
                    $bw.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($v, $v, $v))
                }
            }
            $src.Dispose()
            $text = ""
            foreach ($sc in 2, 3, 1, 4) {
                # збільшуємо і кладемо на широкі білі поля: короткі числа без полів OCR часто не бачить
                $w = $bw.Width * $sc; $h = $bw.Height * $sc
                $pad = New-Object System.Drawing.Bitmap ($w + 120), ($h + 80)
                $gr = [System.Drawing.Graphics]::FromImage($pad)
                $gr.Clear([System.Drawing.Color]::White)
                $gr.DrawImage($bw, 60, 40, $w, $h)
                $gr.Dispose()
                $text = Recognize $pad $tmp $lines $sc
                $pad.Dispose()
                if ($text -match '\d') { break }
            }
            $bw.Dispose()
        } else {
            # дрібний текст гри розпізнається краще, якщо збільшити картинку
            $big = New-Object System.Drawing.Bitmap $src, ($src.Width * $scale), ($src.Height * $scale)
            try {
                $text = Recognize $big $tmp $lines $scale
                if ($script:SubAttempt -gt 0 -and $script:anchors.Count) {
                    try {
                        if (Test-ChannelIcons $src $script:anchors) { $text = "BELL_MENU`n$text" }
                    } catch { } # Keep OCR when an icon is clipped or unavailable.
                }
            } finally { $src.Dispose(); $big.Dispose() }
        }
        Remove-Item $tmp -ErrorAction SilentlyContinue
    } catch {
        $text = "ERROR " + $_.Exception.Message
    }
    if ($script:SubAttempt -gt 0) {
        $text = "LANG`t$script:subTag`n$text"
        $script:subTag = ''
    }
    if ($script:ChannelWindow) {
        $names = @(ChannelButtons $script:ChannelWindow)
        if ($names.Count) { $text = ($names -join "`n") + "`n" + $text }
    }
    # пишемо через тимчасовий файл і перейменування, щоб бот не прочитав напівзаписаний результат
    [IO.File]::WriteAllText("$out.tmp", $text, (New-Object Text.UTF8Encoding($false)))
    Move-Item "$out.tmp" $out -Force
}

if (-not $Serve) {
    $script:useUser = $UserLang.IsPresent
    OcrFile $Img $Out $White.IsPresent $Scale $Lines.IsPresent $Thresh
    exit
}

# ---- режим сервера ----
$lastParentCheck = [DateTime]::Now
while ($true) {
    if ($Parent -and ([DateTime]::Now - $lastParentCheck).TotalSeconds -ge 2) {
        $lastParentCheck = [DateTime]::Now
        try { $null = [System.Diagnostics.Process]::GetProcessById($Parent) } catch { break }
    }
    $reqs = @()
    try { $reqs = [IO.Directory]::GetFiles($Serve, "*.req") | Sort-Object } catch { }
    foreach ($req in $reqs) {
        try {
            $a = [IO.File]::ReadAllLines($req)
            Remove-Item $req -Force -ErrorAction SilentlyContinue
        } catch { continue }
        if ($a.Count -lt 2) { continue }
        # ключі - як у командному рядку: -White, -Lines, -Scale N, -Thresh N
        $opt = if ($a.Count -gt 2) { $a[2] -split '\s+' } else { @() }
        $script:SubAttempt = 0
        $script:ChannelWindow = 0
        $white = $opt -contains '-White'; $lines = $opt -contains '-Lines'; $scale = 3; $thresh = 215
        $script:useUser = $opt -contains '-UserLang'
        for ($i = 0; $i -lt $opt.Count - 1; $i++) {
            if ($opt[$i] -eq '-SubAttempt') { $script:SubAttempt = [int]$opt[$i + 1] }
            if ($opt[$i] -eq '-ChannelWindow') { $script:ChannelWindow = [long]$opt[$i + 1] }
            if ($opt[$i] -eq '-Scale') { $scale = [int]$opt[$i + 1] }
            if ($opt[$i] -eq '-Thresh') { $thresh = [int]$opt[$i + 1] }
        }
        OcrFile $a[0] $a[1] $white $scale $lines $thresh
    }
    Start-Sleep -Milliseconds 30
}
