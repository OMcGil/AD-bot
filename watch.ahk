; Freeze watch (10.11, player request: "a system that understands the bot / the game froze").
; 1. The game: Windows marks Roblox "Not Responding" for 60 s, or its picture does not change at all for 3 min
;    -> Tick restarts Roblox (GameFrozen). The bot's own top strip is not looked at (its clock moves by itself).
; 2. The bot inside: one step of Tick runs for over 20 min (a loop that never ends) -> the bot starts itself again with "start".
; 3. The bot process: dead or blocked (no heartbeat for 2 min) -> tools\watchdog.ahk (own process, started by Start) kills it
;    and starts it again with "start". At most 3 times an hour, then it gives up and writes why into raid.log.
; heartbeat.txt = "yyyyMMddHHmmss|running(1/0)|pid", written every 10 s.

HB_FILE := A_ScriptDir "\heartbeat.txt"
busySince := 0                                            ; when the running Tick step began (0 = Tick idle)

GameFrozen() {
    static sig := "", since := 0, hungSince := 0, at := 0
    if A_TickCount - at < 10000
        return ""
    at := A_TickCount
    hw := WinExist(GAME)
    if !hw {
        sig := "", since := 0, hungSince := 0
        return ""
    }
    if DllCall("IsHungAppWindow", "ptr", hw) {
        hungSince := hungSince || A_TickCount
        if A_TickCount - hungSince > 60000 {
            sig := "", since := 0, hungSince := 0
            return "Roblox is not responding for 60 s"
        }
    } else
        hungSince := 0
    WinGetClientPos &x, &y, &w, &h, GAME
    y += 60, h -= 60                                      ; below the bot's own strip at the top
    if w < 100 || h < 100
        return ""
    px := GrabPixels(x, y, w, h), s := "", own := OwnRects()
    Loop 12 {                                             ; 24 x 12 points, colour of each
        r := (h * (2 * A_Index - 1)) // 24
        Loop 24 {
            c := (w * (2 * A_Index - 1)) // 48
            ; 05.12 (player stuck 6 h under the Reconnect window): the bot's own window over the game (its log changes every
            ; second) made the picture "move" - points under the bot's windows are not looked at
            if InRects(own, x + c, y + r)
                continue
            s .= NumGet(px, (r * w + c) * 4, "uint") & 0xFFFFFF ","
        }
    }
    if !RegExMatch(s, "[1-9]") {                          ; all black = Windows gives no picture (RDP minimised), a restart does not help
        sig := "", since := 0
        return ""
    }
    if s != sig {
        sig := s, since := A_TickCount
        return ""
    }
    if A_TickCount - since > 180000 {
        sig := "", since := 0
        return "the game picture has not changed for 3 min"
    }
    return ""
}

; 06.12 (user: "too many stuck cases - add safeguards"): every stuck case so far (lobby with a false AUTO, Reconnect under the bot window,
; death screen for hours) had one thing in common - no fight (ENEMIES LEFT) and no finished run for a long time. 25 min of that while
; the bot is not waiting on purpose (all modes off / only the hourly raid and its time has not come) = stuck: picture + Roblox restart.
; Safe: a raid lasts ~8 min, a Dimension ~1 min, Infinity shows ENEMIES LEFT all the time, and a finished run (Stat) always counts -
; even when the game breaks the ENEMIES LEFT picture, working runs are never cut.
NoProgress() {                                            ; progressAt (RaidBot.ahk): last finished run (Stat), Start or restart
    global progressAt
    static at := 0
    if A_TickCount - at < 30000
        return ""
    at := A_TickCount
    g := runGoal
    if g = "none" || g = "raid" && RaidMin() >= RAID_WINDOW && SecOfHour() < StopSec() {
        progressAt := A_TickCount                         ; waiting on purpose
        return ""
    }
    last := Max(progressAt, realFightAt)
    if A_TickCount - last < 25 * 60000
        return ""
    progressAt := A_TickCount                             ; the next restart only after another 25 min
    Screenshot("no_progress")
    return "no fight and no finished run for 25 min (goal: " g ")"
}

; 05.12: the bot's own visible windows (main window, Session panel, HUD strip) as [l, t, r, b]
OwnRects() {
    out := []
    try for hw in WinGetList("ahk_pid " ProcessExist()) {
        if !DllCall("IsWindowVisible", "ptr", hw)
            continue
        rc := Buffer(16, 0)
        if DllCall("GetWindowRect", "ptr", hw, "ptr", rc)
            out.Push([NumGet(rc, 0, "int"), NumGet(rc, 4, "int"), NumGet(rc, 8, "int"), NumGet(rc, 12, "int")])
    }
    return out
}
InRects(rects, x, y) {
    for r in rects
        if x >= r[1] && x < r[3] && y >= r[2] && y < r[4]
            return true
    return false
}
; hides the bot's windows that lie over box [x, y, w, h] (an OCR of the game must not read the bot), returns them for OwnShow
OwnHideOver(b) {
    hid := []
    try for hw in WinGetList("ahk_pid " ProcessExist()) {
        if !DllCall("IsWindowVisible", "ptr", hw)
            continue
        rc := Buffer(16, 0)
        DllCall("GetWindowRect", "ptr", hw, "ptr", rc)
        l := NumGet(rc, 0, "int"), t := NumGet(rc, 4, "int"), r := NumGet(rc, 8, "int"), bt := NumGet(rc, 12, "int")
        if r > b[1] && l < b[1] + b[3] && bt > b[2] && t < b[2] + b[4]
            hid.Push(hw), DllCall("ShowWindow", "ptr", hw, "int", 0)
    }
    if hid.Length
        Sleep 120
    return hid
}
OwnShow(hid) {
    for hw in hid
        try DllCall("ShowWindow", "ptr", hw, "int", 8)    ; SW_SHOWNA: back without the focus
}

Heartbeat() {
    try {
        f := FileOpen(HB_FILE, "w", "UTF-8-RAW")
        f.Write(A_Now "|" (running ? 1 : 0) "|" DllCall("GetCurrentProcessId", "uint"))
        f.Close()
    }
    if running && busySince && A_TickCount - busySince > 1200000 {   ; one Tick step for 20 min: stuck inside the bot
        Log("ERROR: the bot hung inside one step for 20 min (status: " lastStatus ") - starting the bot again")

        try Run('"' A_AhkPath '" "' A_ScriptFullPath '" start')   ; #SingleInstance: the new copy replaces this one
    }
}
SetTimer(Heartbeat, 10000)

; Start: the watchdog process (one copy; it ends by itself when the bot is stopped)
WatchdogStart() {
    Heartbeat()
    try Run('"' A_AhkPath '" "' A_ScriptDir '\tools\watchdog.ahk" "' A_ScriptFullPath '"')
}
