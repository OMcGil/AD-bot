@echo off
rem Packs the log, settings, the newest screenshots and a short PC description into AD-Bot-report-<version>.zip next to the bot.
rem It only MAKES the file. 12.12 (was Send_Report.bat - players thought opening it sent the report): the bot's Help page
rem sends it to the AD Help channel; "auto" = called by the bot (no pause, zip under 8.5 MB = the Discord upload limit).
cd /d "%~dp0"
set LIM=19MB
if /i "%~1"=="auto" set LIM=8MB
set VER=unknown
for /f tokens^=2^ delims^=^" %%v in ('findstr /b "APP_VERSION" ui.ahk') do set VER=%%v
set ZIP=AD-Bot-report-v%VER%.zip
if exist "%ZIP%" del "%ZIP%"
if exist _report rmdir /s /q _report
mkdir _report
if exist raid.log copy /y raid.log _report >nul
rem raid.ini WITHOUT secrets (the zip goes into a public channel). 09.12 security: the Discord webhook link was left in and leaked;
rem now every line with a link or an id is dropped: serverLink, webhook, botId and any line holding webhooks/ or http
if exist raid.ini powershell -NoProfile -Command "Get-Content 'raid.ini' | Where-Object { $_ -notmatch '^\s*(serverLink|webhook|botId)\s*=' -and $_ -notmatch 'webhooks/|https?://' } | Set-Content '_report\raid.ini'"
rem 04.12 (user: Discord takes 20 MB now, more data from players): 30 newest problem pictures (was 10), 5 old daily logs (was 2);
rem a zip over 19 MB drops the oldest pictures 5 at a time and is packed again
rem 03.12: win / Discord card / reward pictures are not problems - skipped (a player's report had only 10 raid_win shots)
rem only the 10 newest screenshots (the ones of a problem are the newest), the bot's own JPEGs (~100-300 KB, full size, so a button picture can be cut from them) as they are; old PNGs (2-3 MB each, the zip did not fit into Discord) shrunk to a 1280 px JPEG, and the 2 newest old logs
if exist shots powershell -NoProfile -Command "Add-Type -AssemblyName System.Drawing; New-Item -ItemType Directory -Force '_report\shots' | Out-Null; $enc = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'; $p = New-Object Drawing.Imaging.EncoderParameters 1; $p.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), ([long]65); Get-ChildItem 'shots\*.png','shots\*.jpg' | Where-Object { $_.BaseName -notmatch '_(raid_win|xdim_win|discord|dim_cards)$' } | Sort-Object LastWriteTime -Descending | Select-Object -First 30 | ForEach-Object { if ($_.Extension -eq '.jpg') { Copy-Item $_.FullName '_report\shots\'; return }; $i = [Drawing.Image]::FromFile($_.FullName); $w = 1280; $h = [int]($i.Height * $w / $i.Width); $b = New-Object Drawing.Bitmap $w, $h; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($i, 0, 0, $w, $h); $b.Save('_report\shots\' + $_.BaseName + '.jpg', $enc, $p); $g.Dispose(); $b.Dispose(); $i.Dispose() }"
rem 17.12 (R-A45F: the speed_chars picture of the problem was taken, but 20 newer pictures pushed it out of the 30 newest and
rem the 8 MB trim): the newest picture of EVERY kind of the last 7 days, 1280 px JPEG, in shots\last_of_each - never trimmed
if exist shots powershell -NoProfile -Command "Add-Type -AssemblyName System.Drawing; New-Item -ItemType Directory -Force '_report\shots\last_of_each' | Out-Null; $enc = [Drawing.Imaging.ImageCodecInfo]::GetImageEncoders() | Where-Object MimeType -eq 'image/jpeg'; $p = New-Object Drawing.Imaging.EncoderParameters 1; $p.Param[0] = New-Object Drawing.Imaging.EncoderParameter ([Drawing.Imaging.Encoder]::Quality), ([long]60); Get-ChildItem 'shots\2*.jpg','shots\2*.png' | Where-Object { $_.LastWriteTime -gt (Get-Date).AddDays(-7) -and $_.BaseName -notmatch '_(raid_win|xdim_win|discord|dim_cards)$' } | Group-Object { $_.BaseName -replace '^\d{8}_\d{6}_','' } | ForEach-Object { $f = $_.Group | Sort-Object LastWriteTime -Descending | Select-Object -First 1; $i = [Drawing.Image]::FromFile($f.FullName); $w = [Math]::Min(1280, $i.Width); $h = [int]($i.Height * $w / $i.Width); $b = New-Object Drawing.Bitmap $w, $h; $g = [Drawing.Graphics]::FromImage($b); $g.InterpolationMode = 'HighQualityBicubic'; $g.DrawImage($i, 0, 0, $w, $h); $b.Save('_report\shots\last_of_each\' + $f.BaseName + '.jpg', $enc, $p); $g.Dispose(); $b.Dispose(); $i.Dispose() }"
rem the screen at the time of the last Setup check (fixed name, written by the check) - always in the report
if exist shots\setup_check.jpg ( mkdir _report\shots 2>nul & copy /y shots\setup_check.jpg _report\shots\ >nul )
rem 12.12 (player: subscribed, the Subscribe card did not see it): the newest picture of the subscribe check - always in the report
if exist shots\sub_check.png ( mkdir _report\shots 2>nul & copy /y shots\sub_check.png _report\shots\ >nul )
rem 05.12: + the 2 newest Discord status pictures (the game as it was - a stuck player's report had no picture of the screen) and auto_play_stuck
rem the newest pictures of a failed loadout switch (Bag open) and of a missing AUTO button: always in the report, even when 10 newer pictures exist
if exist shots powershell -NoProfile -Command "New-Item -ItemType Directory -Force '_report\shots' | Out-Null; foreach ($t in 'loadout_bag','loadout_list','auto_missing','auto_fail','auto_play_stuck','death_stuck','no_progress') { Get-ChildItem ('shots\*_' + $t + '.jpg') | Sort-Object LastWriteTime -Descending | Select-Object -First 2 | Copy-Item -Destination '_report\shots' -Force }"
if exist logs powershell -NoProfile -Command "New-Item -ItemType Directory -Force '_report\logs' | Out-Null; Get-ChildItem 'logs\*.log' | Sort-Object LastWriteTime -Descending | Select-Object -First 5 | Copy-Item -Destination '_report\logs'"
if exist dimension\giant\log.txt copy /y dimension\giant\log.txt _report\dimension_log.txt >nul
echo version %VER%> _report\version.txt
rem what this PC looks like (Windows, screen, scale, language): the usual reasons for "the bot does not find the buttons"
powershell -NoProfile -Command "$o = Get-CimInstance Win32_OperatingSystem; Add-Type -AssemblyName System.Windows.Forms; $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds; $lp = (Get-ItemProperty 'HKCU:\Control Panel\Desktop' -ErrorAction SilentlyContinue).LogPixels; $ap = (Get-ItemProperty 'HKCU:\Control Panel\Desktop\WindowMetrics' -ErrorAction SilentlyContinue).AppliedDPI; $('Windows: ' + $o.Caption + ' ' + $o.Version; 'Screen (as Windows reports it): ' + $b.Width + 'x' + $b.Height; 'Scale (LogPixels / AppliedDPI, 96 = 100 percent): ' + $lp + ' / ' + $ap; 'Culture: ' + (Get-Culture).Name; 'Windows Update service: ' + (Get-Service wuauserv -ErrorAction SilentlyContinue).Status) | Out-File '_report\diag.txt' -Encoding utf8"
powershell -NoProfile -Command "Compress-Archive -Path '_report\*' -DestinationPath '%ZIP%'; while ((Get-Item '%ZIP%').Length -gt %LIM% -and @(Get-ChildItem '_report\shots\*.jpg' -ErrorAction SilentlyContinue).Count -gt 5) { Get-ChildItem '_report\shots\*.jpg' | Sort-Object LastWriteTime | Select-Object -First 5 | Remove-Item; Remove-Item '%ZIP%'; Compress-Archive -Path '_report\*' -DestinationPath '%ZIP%' }"
rmdir /s /q _report
if /i "%~1"=="auto" exit /b 0
echo.
powershell -NoProfile -Command "$m = [math]::Round((Get-Item '%ZIP%').Length / 1MB, 1); 'Size: ' + $m + ' MB' + $(if ($m -gt 19.5) { ' - too big for Discord (limit 20 MB): send raid.log from the bot folder and the 3 newest pictures from the shots folder instead' } else { ' - fits into Discord' })"
echo Done: %ZIP% - this file was NOT sent. Easiest: open the bot, Help page, Send a report. Or drop this file into #ad-help on Discord.
pause
