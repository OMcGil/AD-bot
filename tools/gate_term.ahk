#Requires AutoHotkey v2.0
#SingleInstance Force
; 13.12 (user): the secret terminal. The AD Bot sidebar shows a hidden button after 50 h of farming (counted by the server);
; it opens this window: the player types the code from story video 3, the license Worker gives a 10-day Arifureta key and a
; 3-minute download link, the terminal downloads + installs Arifureta, shows the key to copy, then offers to start Arifureta
; (its intro) and closes the AD Bot.  Args: <bot pid> <botId>.
; The code is never in this file: the server checks it.
SetWorkingDir A_ScriptDir "\.."
GATE_URL := "https://arifureta-license.adbot-stats.workers.dev"   ; the license Worker
INI := A_WorkingDir "\raid.ini"
BOT_PID := A_Args.Length >= 1 ? Integer(A_Args[1]) : 0
BOT_ID := A_Args.Length >= 2 ? A_Args[2] : IniRead(INI, "ui", "botId", "")
MOCK := false                                        ; the TEST build's offline mock is not in the public bot
if GATE_URL = ""
    ExitApp
INSTALL := EnvGet("LOCALAPPDATA") "\Arifureta"
DL_PID := 0
; 13.12 QA: an error inside a queued step opened AHK's dialog BEHIND this always-on-top window and the terminal stood still
; ("CLOSING AD BOT ..."). Every error is now printed in the terminal instead, and the window stays usable.
OnError(TermError)
TermError(e, mode) {
    try FileAppend(FormatTime(, "dd.MM HH:mm:ss") "  gate terminal error: " e.Message " (line " e.Line ")`n", A_WorkingDir "\raid.log", "UTF-8")
    try ErrSend(e)                                       ; 14.12: the details go to the license server too
    try {
        global typing := false, queue := []
        Say("ERROR: " StrUpper(e.Message), ORG, 0)
        Say("CLOSE THE TERMINAL AND OPEN IT AGAIN. IF IT KEEPS HAPPENING: HELP > SEND A REPORT.", GREY, 0)
    }
    return true
}
OnExit((*) => (DL_PID && ProcessExist(DL_PID) && ProcessClose(DL_PID), 0))   ; closing the terminal stops a running download
BG := "060606", GREY := "96989E", ORG := "E2965C", DIM := "55585C"
for f in ["JetBrainsMono-Regular.ttf", "JetBrainsMono-Bold.ttf"]
    DllCall("gdi32\AddFontResourceEx", "str", A_WorkingDir "\fonts\" f, "uint", 0x10, "ptr", 0)

; ---- window: 20 text lines (each its own colour), an input line, a thin title bar to drag
N := 20, LH := 22, W := 860
g := Gui("-Caption +AlwaysOnTop +Border", "FACTORY 7 // TERMINAL 0")
g.BackColor := BG, g.MarginX := 0, g.MarginY := 0
y := 40 + N * LH + 12, GH := y + LH + 20
g.AddPicture("x0 y0 w" W " h" GH, A_WorkingDir "\img\gate_bg.png")   ; 13.12 user: the CRT look of the videos (scanlines, vignette, grain)
g.SetFont("s9 c" DIM, "JetBrains Mono")
bar := g.AddText("x0 y0 w" W - 68 " h26 +0x200 BackgroundTrans", "   FACTORY 7 // MAINTENANCE TERMINAL 0")
bar.OnEvent("Click", (*) => PostMessage(0xA1, 2, , , g))
mb := g.AddText("x" W - 68 " y0 w34 h26 +0x200 Center BackgroundTrans", "_")   ; 13.12 user: hide it, not only close
mb.OnEvent("Click", (*) => g.Minimize())
xb := g.AddText("x" W - 34 " y0 w34 h26 +0x200 Center BackgroundTrans", "X")
xb.OnEvent("Click", (*) => Leave())
g.SetFont("s11 c" GREY, "JetBrains Mono")
lines := [], txt := [], col := [], act := []
loop N {
    t := g.AddText("x26 y" 40 + (A_Index - 1) * LH " w" W - 52 " h" LH " +0x200 BackgroundTrans", "")
    t.OnEvent("Click", LineClick.Bind(A_Index))
    lines.Push(t), txt.Push(""), col.Push(GREY), act.Push(0)
}
g.AddText("x26 y" y " w20 h" LH " +0x200 BackgroundTrans c" ORG, ">")
inp := g.AddEdit("x46 y" y + 2 " w" W - 72 " h" LH " -E0x200 -VScroll Background070605 c" GREY)
g.AddButton("Default x-50 y-50 w1 h1", "go").OnEvent("Click", Submit)
g.OnEvent("Escape", (*) => Leave())
g.OnEvent("Close", (*) => Leave())                   ; 13.12 QA: Alt+F4 / taskbar close left the script running hidden
OnMessage(0x20, HandCursor)                          ; WM_SETCURSOR: a hand over _, X and clickable lines
g.Show("w" W " h" GH)
inp.Focus()
HandCursor(wParam, *) {
    wParam &= 0xFFFFFFFF                             ; 13.12: a window number above 2^31 arrives sign-extended
    for c in [mb, xb]
        if wParam = c.Hwnd
            return (DllCall("SetCursor", "ptr", DllCall("LoadCursor", "ptr", 0, "ptr", 32649, "ptr")), 1)
    loop N
        if wParam = lines[A_Index].Hwnd && act[A_Index]
            return (DllCall("SetCursor", "ptr", DllCall("LoadCursor", "ptr", 0, "ptr", 32649, "ptr")), 1)
}
Repaint(c) {                                          ; a transparent label keeps its old text until the picture under it is redrawn
    c.GetPos(&x, &y, &w, &h)
    rc := Buffer(16), NumPut("int", x, "int", y, "int", x + w, "int", y + h, rc)
    DllCall("RedrawWindow", "ptr", g.Hwnd, "ptr", rc, "ptr", 0, "uint", 0x0185)   ; INVALIDATE | ERASE | ALLCHILDREN | UPDATENOW
}

state := "none", typing := false, queue := [], badTries := 0, ans := Map()

; ---- the printer: lines come out one by one, typed; Do(fn) runs when the queue reaches it
Say(text, c := GREY, speed := 14, a := 0) => (queue.Push({t: text, c: c, s: speed, a: a}), Pump())
Do(fn) => (queue.Push({fn: fn}), Pump())
Wait(ms) => (queue.Push({wait: ms}), Pump())
TypingDone() {
    global typing := false
    Pump()
}
SetState(s) {
    global state := s
}
SetAns(a) {
    global ans := a
}
Pump() {
    global typing
    if typing || !queue.Length
        return
    it := queue.RemoveAt(1), typing := true
    if it.HasProp("fn") {
        typing := false, it.fn.Call(), Pump()
        return
    }
    if it.HasProp("wait") {
        SetTimer(TypingDone, -it.wait)
        return
    }
    NewLine(it.c, it.a)
    if it.s = 0 {
        SetLast(it.t), typing := false, Pump()
        return
    }
    i := 0
    step() {
        global typing
        i += 2
        SetLast(SubStr(it.t, 1, i))
        if i < StrLen(it.t)
            return
        SetTimer(step, 0), typing := false, Pump()
    }
    SetTimer(step, it.s)
}
NewLine(c, a) {
    loop N - 1
        txt[A_Index] := txt[A_Index + 1], col[A_Index] := col[A_Index + 1], act[A_Index] := act[A_Index + 1]
    txt[N] := "", col[N] := c, act[N] := a
    loop N
        lines[A_Index].SetFont("c" col[A_Index]), lines[A_Index].Value := txt[A_Index]
    rc := Buffer(16), NumPut("int", 0, "int", 40, "int", W, "int", 40 + N * LH, rc)
    DllCall("RedrawWindow", "ptr", g.Hwnd, "ptr", rc, "ptr", 0, "uint", 0x0185)
}
SetLast(s) => (txt[N] := s, lines[N].Value := s, Repaint(lines[N]))
LineClick(i, *) {
    if act[i]
        act[i].Call()
}

; ---- the story
Boot() {
    Say("FACTORY 7 // MAINTENANCE TERMINAL 0", ORG, 18)
    Say("BOOT ............................ OK")
    Say("LINK TO ARCHIVE ................. ", GREY, 14), Do(() => SetLast(txt[N] (Hours() >= 0 ? "OK" : "NO SIGNAL")))
    Do(() => Hours() >= 50 ? Ready() : Hours() < 0 ? Say("NO LINK TO THE ARCHIVE. CHECK THE INTERNET, THEN OPEN THE TERMINAL AGAIN.", ORG)
        : Say("OPERATOR HOURS: " Round(Hours()) " / 50. COME BACK LATER.", ORG))
}
Ready() {
    global state
    Say("OPERATOR HOURS .................. " (MOCK ? "50+ (TEST)" : Round(Hours(), 1)))
    Wait(400)
    Say("A SIGNAL WAS FOUND ON THIS MACHINE.", ORG, 30)
    Wait(500)
    Say("ENTER THE ACCESS CODE  (XXXX-XXXX-XXXX, DASHES OPTIONAL). TYPE  help  FOR COMMANDS.")
    Do(SetState.Bind("code"))
}
Submit(*) {
    global state
    v := Trim(inp.Value)
    if v = "" || typing                              ; still printing: keep what was typed
        return
    inp.Value := ""
    Say("> " v, DIM, 0)
    lv := StrLower(v)
    if lv ~= "^(exit|quit|leave)$"
        return Leave()
    if lv = "help"
        return Say(state = "code" ? "type the code, or  exit" : state = "copy" ? "copy  - copy your key" : state = "yn" ? "yes - start Arifureta,  exit - close" : "exit")
    if state = "code"
        TryCode(v)
    else if state = "copy" && lv = "copy"
        CopyKey()
    else if state = "yn" && lv ~= "^y"
        Yes()
    else
        Say("UNKNOWN COMMAND. TYPE  help.", DIM)
}
TryCode(v) {
    global state, badTries, ans
    code := RegExReplace(StrUpper(v), "[^A-Z0-9]")
    if StrLen(code) != 12
        return Say("FORMAT: XXXX-XXXX-XXXX OR XXXXXXXXXXXX  (12 LETTERS AND DIGITS)", ORG)
    state := "none"
    Say("CHECKING CODE ", GREY, 14), Dots(3)
    Do(() => (SetAns(Api("/api/gate/unlock", '{"bot":"' BOT_ID '","code":"' code '","totals":' Totals() '}')), Checked()))
}
Checked() {
    global state, badTries
    if ans["ok"] != "true" {
        badTries++
        Snd(A_WorkingDir "\sfx\gate_err.wav")
        if ans["code"] = "rate"
            return Say("TOO MANY TRIES. TERMINAL LOCKED FOR 60 MIN.", ORG)
        if ans["code"] = "offline"
            return (Say("NO LINK TO THE ARCHIVE. CHECK THE INTERNET AND TRY AGAIN.", ORG), Do(SetState.Bind("code")))
        if ans["code"] = "trial_used"
            return Say("THIS MACHINE ALREADY OPENED THE GATE ONCE. WATCH THE DISCORD.", ORG)
        if ans["code"] != "bad_code" && ans["code"] != "bad"   ; ip_limit, hours, ...: the server's own words
            return Say(StrUpper(ans.Get("msg", "REFUSED.")), ORG)
        Say("LOCK ERROR. CODE REJECTED.  (" badTries " / 5)", ORG)
        return Do(SetState.Bind("code"))
    }
    Snd(A_WorkingDir "\sfx\gate_on.wav")
    Say("CODE ACCEPTED.", ORG, 30)
    Say("GATE 0 // OPEN", ORG, 60)
    Wait(900)
    Say("PREPARING A DOWNLOAD LINK ", GREY, 14), Dots(4)
    Do(() => SetLast(txt[N] "  READY"))
    Say("SOURCE: FACTORY 7 ARCHIVE (SECURE SERVER). THE LINK WORKS 3 MIN.")
    Say("TARGET: " INSTALL)
    Say("")
    Do(Download)
}
Dots(count) {                                        ; not "n": AHK names ignore case, n would hide the global N
    loop count
        Wait(350), Do(() => SetLast(txt[N] "."))
}

; ---- download: curl in the background, the bar follows the file size; then SHA-256 and unzip
Download() {
    size := IsInteger(s := ans.Get("size", "")) && s > 0 ? Integer(s) : 1   ; the server sends null when R2 has no file
    global DL_PID
    zip := A_Temp "\arifureta_dl.zip", t0 := A_TickCount, pid := 0
    if !MOCK {
        ; 13.12 QA: room for the zip + the unpacked copy (~0.5 GB) on the disk of %TEMP% and of the install folder
        need := size * 2.2 / 1048576
        for d in [A_Temp, EnvGet("LOCALAPPDATA")]
            if DriveGetSpaceFree(SubStr(d, 1, 3)) < need
                return Say("NOT ENOUGH DISK SPACE ON " SubStr(d, 1, 2) " (" Round(need) " MB NEEDED). FREE SOME SPACE AND OPEN AGAIN.", ORG)
        try FileDelete(zip)
        if FileExist(A_WinDir "\System32\curl.exe")      ; Windows 10 1803+ / 11
            Run('"' A_WinDir '\System32\curl.exe" -L -s -f -o "' zip '" "' ans["url"] '"', , "Hide", &pid)
        else                                             ; older Windows: PowerShell does the download
            Run('powershell -NoProfile -Command "(New-Object Net.WebClient).DownloadFile(' PsQ(ans["url"]) ',' PsQ(zip) ')"', , "Hide", &pid)
        DL_PID := pid
    }
    tick() {
        el := (A_TickCount - t0) / 1000
        got := MOCK ? Min(size, size * el / 9) : (FileExist(zip) ? FileGetSize(zip) : 0)
        left := Max(0, 180 - Floor(el))                  ; the link lives 3 min; a download already running goes on
        p := got / size, nb := Round(p * 30)
        bar := "[" StrRepeat("#", nb) StrRepeat("-", 30 - nb) "] " Format("{:3}", Round(p * 100)) "%   "
            . Format("{:.1f} / {:.1f} MB", got / 1048576, size / 1048576) "   LINK " (left ? Format("{:02}:{:02}", left // 60, Mod(left, 60)) : "CLOSED")
        SetLast(bar)
        done := MOCK ? got >= size : !ProcessExist(pid)
        if !done
            return
        SetTimer(tick, 0)
        if !MOCK && (!FileExist(zip) || FileGetSize(zip) < size)
            return Say("DOWNLOAD FAILED. CLOSE THE TERMINAL AND OPEN IT AGAIN: A NEW LINK WILL BE MADE.", ORG)
        VerifyZip(zip)
    }
    SetTimer(tick, 200)
}
StrRepeat(s, n) => n > 0 ? StrReplace(Format("{:" n "}", ""), " ", s) : ""
VerifyZip(zip) {
    Say("VERIFYING SHA-256 ", GREY, 14), Dots(3)
    Do(() => SetLast(txt[N] (MOCK || Sha256(zip) = StrLower(ans.Get("sha256", "")) ? "  OK" : "  BAD")))
    Do(() => InStr(txt[N], "BAD") ? Say("THE FILE IS DAMAGED. OPEN THE TERMINAL AGAIN.", ORG) : Unpack(zip))
}
Unpack(zip) {
    global state
    ; 13.12 QA: an Arifureta already running from the install folder locks its exe - the unpack failed but said OK
    if !MOCK && ArifRunning() {
        Say("ARIFURETA IS RUNNING. CLOSE IT - THE INSTALL GOES ON BY ITSELF.", ORG)
        waitIt() {
            if ArifRunning()
                return
            SetTimer(waitIt, 0), Unpack(zip)
        }
        return SetTimer(waitIt, 1000)
    }
    Say("INSTALLING ", GREY, 14), Dots(3)
    Do(() => (MOCK || Unzip(zip) = 0 && FileExist(INSTALL "\Arifureta.exe")) ? SetLast(txt[N] "  OK")
        : (SetLast(txt[N] "  FAILED"), queue.Length := 0, Say("THE INSTALL FAILED (ANTIVIRUS OR A LOCKED FILE?). OPEN THE TERMINAL AGAIN.", ORG)))
    Do(() => (!MOCK && IniWrite(INSTALL "\Arifureta.exe", INI, "gate", "installed")))
    Do(() => (!MOCK && (FileExist(INSTALL "\adbot.txt") && FileDelete(INSTALL "\adbot.txt"), FileAppend(A_AhkPath "`n" A_WorkingDir "\RaidBot.ahk`n", INSTALL "\adbot.txt"))))   ; Arifureta's SWITCH TO AD BOT
    Do(SaveKey)                                      ; 13.12 (Maks: players lost the key when they skipped COPY): saved at install
    Say("")
    Say("TEMPORARY ACCESS GRANTED: 10 DAYS  (UNTIL " UntilDate() ").", ORG, 22)
    Say("YOUR KEY:   " ans["key"] "      [ COPY ]", ORG, 22, CopyKey)
    Say("AFTER THE INTRO ARIFURETA ASKS FOR THIS KEY. IT IS ALREADY FILLED IN THERE:")
    Say("TICK THE LICENSE BOX AND PRESS ACTIVATE.  CLICK THE KEY OR TYPE  copy  TO GO ON.")
    Do(SetState.Bind("copy"))
}
Unzip(zip) => RunWait("powershell -NoProfile -Command `"$ErrorActionPreference='Stop'; Expand-Archive -Force -LiteralPath " PsQ(zip) " -DestinationPath " PsQ(INSTALL) "`"", , "Hide")
UntilDate() {                                        ; the server's end of the 10 days (an old key keeps its first date), local time
    e := ans.Get("expires", "")
    return IsInteger(e) ? FormatTime(DateAdd(DateAdd("19700101000000", Integer(e), "Seconds"), Round(DateDiff(A_Now, A_NowUTC, "Minutes")), "Minutes"), "dd.MM.yyyy") : FormatTime(DateAdd(A_Now, 10, "Days"), "dd.MM.yyyy")
}
PsQ(s) =>"'" StrReplace(s, "'", "''") "'"            ; a PowerShell single-quoted string (a user name like O'Brien stays safe)
ArifRunning() {
    for p in ComObjGet("winmgmts:").ExecQuery("SELECT ExecutablePath FROM Win32_Process WHERE Name = 'Arifureta.exe'")
        if p.ExecutablePath && InStr(p.ExecutablePath, INSTALL "\")
            return true
    return false
}
; 13.12 (user: the clipboard held something else by then): the key waits in Arifureta's key box - the license is still ticked by hand
SaveKey() {
    lic := A_AppData "\Arifureta\license.json"
    if !MOCK && (!FileExist(lic) || !RegExMatch(FileRead(lic), '"Key"\s*:\s*"[^"]'))
        try DirCreate(A_AppData "\Arifureta"), FileOpen(lic, "w", "UTF-8-RAW").Write('{"Key":"' ans["key"] '","Eula":0,"LastOk":"0001-01-01T00:00:00"}')
}
CopyKey() {
    global state
    if state != "copy"
        return
    A_Clipboard := ans["key"], state := "none"
    SaveKey()
    Say("KEY COPIED.", DIM, 0)
    Wait(600)
    Say("")
    Say("ARIFURETA IS INSTALLED. A SHORTCUT IS ON YOUR DESKTOP.", ORG, 22)
    Do(() => (!MOCK && FileCreateShortcut(INSTALL "\Arifureta.exe", A_Desktop "\Arifureta.lnk", INSTALL)))
    Say("START ARIFURETA AND ITS INTRO NOW?  AD BOT WILL BE CLOSED.", GREY, 18)
    Say("        [ YES ]", ORG, 0, Yes)
    Do(SetState.Bind("yn"))
}
Yes() {
    global state
    if state != "yn"
        return
    state := "none"
    Say("CLOSING AD BOT ", GREY, 14), Dots(3)
    Do(CloseBot)
    ; 14.12 (user: a player saw the intro again on the first ARIFURETA button press): the bot's button adds --intro
    ; until [gate] introDone=1, and only the button wrote it - the intro played here already, so it is marked here too
    Do(() => (MOCK || IniWrite("1", INI, "gate", "introDone")))
    Do(() => Run('"' INSTALL '\Arifureta.exe" --intro', INSTALL))   ; --intro: the intro plays even where an older Arifureta already showed it
    Wait(1500), Do(() => ExitApp())
}
CloseBot() {                                         ; 13.12 (user: stuck at "CLOSING AD BOT"): the bot's main window is hidden -
    if !BOT_PID || !ProcessExist(BOT_PID)            ; without DetectHiddenWindows PostMessage threw "target window not found"
        return
    DetectHiddenWindows true
    try PostMessage(0x10, , , , "ahk_class AutoHotkey ahk_pid " BOT_PID)   ; WM_CLOSE: the bot's OnExit runs
    if ProcessWaitClose(BOT_PID, 4)                  ; still there after 4 s
        ProcessClose(BOT_PID)
}
Leave() {
    Snd(A_WorkingDir "\sfx\gate_off.wav", 1)
    ExitApp
}

; ---- server
Hours() {
    static h := ""
    if h != ""
        return h
    if MOCK
        return h := 50
    a := Api("/api/gate/hours", '{"bot":"' BOT_ID '","totals":' Totals() '}')
    return h := a["ok"] = "true" ? Float(a.Get("hours", "0")) : -1
}
Totals() {                                           ; 13.12: the all-time run counters (raid.ini [stats]): the server turns them into farmed hours
    s := ""
    for k in ["dimRuns", "xdimRuns", "raids", "speedRuns", "bossRuns", "infRuns"]
        s .= '"' k '":' (IsInteger(v := IniRead(INI, "stats", k "Total", "0")) ? v : 0) ","
    return "{" RTrim(s, ",") "}"
}
Api(path, body) {
    try {
        r := ComObject("WinHttp.WinHttpRequest.5.1")
        r.SetTimeouts(5000, 5000, 15000, 15000)
        r.Open("POST", GATE_URL path, false)
        r.SetRequestHeader("Content-Type", "application/json")
        r.Send(body)
        return JsonFlat(r.ResponseText)
    } catch
        return Map("ok", "false", "code", "offline")
}
JsonFlat(s) {                                        ; flat {"k": "v" | number | bool} -> Map of strings; enough for these answers
    m := Map("ok", "false", "code", "")
    pos := 1
    while pos := RegExMatch(s, '"(\w+)"\s*:\s*("((?:[^"\\]|\\.)*)"|[-\w.]+)', &mt, pos)
        m[mt[1]] := mt[3] != "" || SubStr(mt[2], 1, 1) = '"' ? mt[3] : mt[2], pos += mt.Len
    return m
}
Sha256(f) {
    out := A_Temp "\arif_sha.txt"
    RunWait(A_ComSpec ' /c certutil -hashfile "' f '" SHA256 > "' out '"', , "Hide")
    try for ln in StrSplit(FileRead(out), "`n", "`r")
        if RegExMatch(ln, "^[0-9a-fA-F ]{64,}$")
            return StrLower(StrReplace(ln, " "))
    return ""
}

Boot()

; 14.12 (a player: "ERROR: FAILED" right after CHECKING CODE - the server had accepted the code): SoundPlay throws
; "Failed" on a PC without a sound output device, and the error handler stopped the terminal. Sounds are optional.
Snd(f, wait := 0) {
    try SoundPlay(f, wait)
}

; 14.12 (user: "collect more data on errors so they can be fixed on the server"): every terminal error is also sent to
; the license server (/api/gate/err, table gate_errors, a notice in the author's Discord): versions, what the terminal was
; doing, the error with its call stack and the last terminal lines. No name; never the key or the download link.
; Asynchronous, at most 5 per terminal run, and a failed send is ignored.
ErrSend(e) {
    static sent := 0, reqs := []
    if ++sent > 5
        return
    ver := "", step := "", msg := "", detail := ""
    try ver := RegExReplace(FileRead(A_WorkingDir "\ui.ahk"), "s)^.*?APP_VERSION := `"([^`"]*)`".*$", "$1")
    if StrLen(ver) > 20
        ver := "?"
    try ver .= " build " Trim(FileRead(A_WorkingDir "\build.txt"), " `r`n")
    ver .= " ahk " A_AhkVersion (A_PtrSize = 8 ? " x64" : " x32") " win " A_OSVersion " lang " A_Language " " A_ScreenWidth "x" A_ScreenHeight " dpi " A_ScreenDPI
    try step := "state=" state " typing=" typing " queue=" queue.Length " badTries=" badTries
    try step .= " ans.ok=" ans.Get("ok", "") " ans.code=" ans.Get("code", "") " size=" ans.Get("size", "") (ans.Has("url") ? " url=yes" : "") (ans.Has("key") ? " key=yes" : "")
    try step .= " sfx=" (FileExist(A_WorkingDir "\sfx\gate_on.wav") ? "yes" : "no") " curl=" (FileExist(A_WinDir "\System32\curl.exe") ? "yes" : "no")
    try msg := e.Message " | what: " e.What " | extra: " e.Extra " | " RegExReplace(e.File, ".*\\") ":" e.Line
    try detail := e.Stack
    try {                                                ; the last terminal lines (a key line is masked)
        lines := ""
        loop Min(12, N)
            lines .= RegExReplace(txt[N - 12 + A_Index > 0 ? N - 12 + A_Index : 1], "[A-Z0-9]{4,5}-[A-Z0-9]{4}-[A-Z0-9]{4}-[A-Z0-9]{4}", "<KEY>") "`n"
        detail .= "`n--- screen ---`n" lines
    }
    try detail := StrReplace(detail, EnvGet("USERPROFILE"), "%USERPROFILE%")   ; no Windows user name
    if StrLen(A_UserName) >= 3                           ; a 1-2 letter name would mangle the text
        try detail := StrReplace(detail, A_UserName, "<user>")
    J(s) => '"' StrReplace(StrReplace(StrReplace(StrReplace(StrReplace(s, "\", "\\"), '"', '\"'), "`n", "\n"), "`r", ""), "`t", " ") '"'
    try {
        r := ComObject("WinHttp.WinHttpRequest.5.1")
        r.SetTimeouts(5000, 5000, 8000, 8000)
        r.Open("POST", GATE_URL "/api/gate/err", true)
        r.SetRequestHeader("Content-Type", "application/json")
        r.Send('{"bot":' J(BOT_ID) ',"ver":' J(ver) ',"step":' J(step) ',"msg":' J(msg) ',"detail":' J(detail) '}')
        reqs.Push(r)                                     ; kept alive until the terminal closes
    }
}
