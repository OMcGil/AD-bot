#Requires AutoHotkey v2.0
#SingleInstance Force
#MaxThreadsPerHotkey 2                                    ; F8 while its own replay runs must get a 2nd thread to stop it
; Recorder v2 - records, edits and replays a run (keyboard, mouse movement, mouse buttons, wheel), and shares it as one file.
;   F7 start / stop recording    F8 replay (from the selected row)    F9 stop    F10 while replaying: stop and select the row that was playing
; Roblox sensitivity (top, same number as in the Roblox settings and in the bot, raid.ini camSens): saved in the run. A run recorded
; with another sensitivity is scaled when it is played, so the camera turns by the same angle. Old files without it play as they are.
; Export = the run as one file runs\<name>.adrun (send it to a friend), Import = open such a file here (Save to keep it).
; A run is a folder with log.txt (the bot plays it). Folder given as the first argument = opened from the bot (F7 records into it).
; log.txt line: seconds since start, kind, a, b, (colour, kept empty), screenshot number
;   kinds: mm (mouse moved by a, b), ld lu (left button down/up), rd ru (right), md mu (middle), x1d x1u x2d x2u (side buttons),
;   up dn (wheel) - a, b = x, y;
;   kd ku (key down/up) - a = key code vkXXscYYY (layout independent), b = key name; kp (key press) - same, 5th column = hold ms.
; The list is filled by a timer, never inside the key / mouse handlers: a slow handler makes Windows drop the hook (the old recorder
; stopped recording at ~130-370 rows because of that).
CoordMode "Mouse", "Screen"
CoordMode "Pixel", "Screen"
SetDefaultMouseSpeed 0

ROOT := A_ScriptDir "\rec\"
RUNS := A_ScriptDir "\..\runs\"
INI := A_ScriptDir "\..\raid.ini"
GAME := "ahk_exe RobloxPlayerBeta.exe"
OPS := " kd ku kp mm up dn ld lu rd ru md mu x1d x1u x2d x2u wait "
BUTTONS := Map("l", "Left", "r", "Right", "m", "Middle", "x1", "X1", "x2", "X2")
rec := false, playing := false, dir := "", held := Map(), recStart := 0, shotAt := 0, shots := 0
steps := [], shown := 0, recMs := 0, curRow := 0, markRow := 0, mdx := 0, mdy := 0, absX := "", absY := ""
recSens := "", carryX := 0, carryY := 0                   ; recSens: sensitivity the run was recorded with ("" = this PC now, "0" = an old file without it)
recHud := false, armed := false                           ; 17.11: recHud = the run starts at ENEMIES LEFT ("; start hud"); armed = F7 pressed, waiting for it
shiftSaid := false
HUD_BOX := [1828, 807, 1906, 857]                         ; ENEMIES LEFT on the right (the bot's ENEMIES_HOME), 1920x1080
recPtr := ""                                              ; Windows pointer settings of the recording PC ("t1 t2 accel speed"), "" = unknown (old file)
mskip := Map(), absSeen := false, ptrWas := "", playDown := Map()             ; ptrWas: the settings to put back after a replay (also on exit)
mySens := ReadSens()                                      ; Roblox sensitivity x100 (0.36 = 36)

; ---- window ----
; 06.12 (user: "the Recorder is too technical, many players complain"): a simple view first (checks, 4 steps, one big button,
; the run of this slot with Test / Fix a spot / Undo), the old tools moved to "Advanced editing". While it records, waits or
; plays, the window hides and a small strip at the top shows the state (the window covered the game; a tall one could cover
; ENEMIES LEFT, which starts the recording). The log.txt format is not changed: every old run plays as before.
CW := 520                                                 ; inner width
gw := Gui("+AlwaysOnTop", "Recorder v2")                  ; the bot finds the Recorder by this title (skill buffer off while recording)
gw.BackColor := "12101C"
gw.MarginX := 16, gw.MarginY := 12
gw.SetFont("s9 cDDDDDD", "Segoe UI")
; common top: title, slot, sensitivity, Shift Lock, info line
gw.SetFont("s14 cFFFFFF", "Segoe UI Semibold")
gw.AddText("x16 y10 w130 h28", "Recorder")
gw.SetFont("s9 c9A93B8", "Segoe UI")
slotTx := gw.AddText("x146 y17 w380 h20", "")
gw.SetFont("s9 cDDDDDD", "Segoe UI")
gw.AddText("x16 y46 w112 h20", "Roblox sensitivity")
sensEd := gw.AddEdit("x128 y43 w54 Background0A0613 cDDDDDD", FmtSens(mySens))
sensEd.OnEvent("LoseFocus", (*) => CommitSens())
; 21.11 (user): Shift Lock players - every mouse move and Shift are recorded (off = only moves with the right button, no Shift)
slOn := IniRead(INI, "ui", "recShiftLock", "0") = "1"
slCb := gw.AddCheckbox("x200 y46 -Theme Background12101C cDDDDDD" (slOn ? " Checked" : ""), "I play with Shift Lock")
slCb.OnEvent("Click", SetShiftLock)
SetShiftLock(c, *) {
    global slOn := c.Value = 1
    IniWrite(slOn ? "1" : "0", INI, "ui", "recShiftLock")
}
info := gw.AddText("x16 y70 w" CW " h18 c8F88AA", "")
Y0 := 96                                                  ; the views start here

; -- simple view --
vS := []
vS.Push(chkGame := gw.AddText("x16 y" Y0 " w" CW " h18", ""))
vS.Push(chkSens := gw.AddText("x16 y" Y0 + 20 " w" CW " h18", ""))
vS.Push(gw.AddText("x16 y" Y0 + 40 " w" CW " h18 cF2C46B", "!  Use the keyboard only - mouse turns replay differently every time"))
vS.Push(gw.AddText("x16 y" Y0 + 66 " w" CW " h1 0x10"))   ; line
stepTx := ["Stand at the spawn of the dimension",
    "Press F7. Recording starts by itself when ENEMIES LEFT shows",
    "Play the run to the end",
    "Press F7 again. It is saved by itself"]
for i, t in stepTx {
    vS.Push(gw.AddText("x16 y" Y0 + 54 + i * 24 " w22 h20 Center 0x200 Background3B2F6E cCFC6FF", i))
    vS.Push(gw.AddText("x46 y" Y0 + 56 + i * 24 " w" CW - 30 " h20", t))
}
gw.SetFont("s12 cFFFFFF", "Segoe UI Semibold")
vS.Push(bigBtn := gw.AddText("x16 y" Y0 + 184 " w" CW " h44 Center 0x200 Background7B5CF0", "Start recording  ·  F7"))
bigBtn.OnEvent("Click", (*) => ToggleRec(true))
gw.SetFont("s10 cDDDDDD", "Segoe UI Semibold")
vS.Push(runHead := gw.AddText("x16 y" Y0 + 242 " w" CW " h20", ""))
gw.SetFont("s9 c9A93B8", "Segoe UI")
vS.Push(runSub := gw.AddText("x16 y" Y0 + 263 " w" CW " h34", ""))
gw.SetFont("s9 cDDDDDD", "Segoe UI")
vS.Push(btnTest := Btn("x16 y" Y0 + 300 " w166", "Test it in the game  ·  F8", (*) => TestRun()))
vS.Push(btnFix := Btn("x+11 yp w166", "Fix a spot", (*) => ShowView("fix")))
vS.Push(btnUndo := Btn("x+11 yp w166", "Undo (previous run)", (*) => UndoRun()))
gw.SetFont("s9 cF2C46B", "Segoe UI")
vS.Push(warnTx := gw.AddText("x16 y" Y0 + 332 " w" CW " h48",
    "Worked once? Let the bot play it for 10+ minutes and watch. Lag, FPS, the map and Roblox itself "
    "change how a run plays. It is 100% possible (the built-in Giant run works) - it can take a few tries."))
gw.SetFont("s9 cDDDDDD", "Segoe UI")
vS.Push(gw.AddText("x16 y" Y0 + 388 " w40 h20", "Note"))
vS.Push(noteEd := gw.AddEdit("x56 y" Y0 + 385 " w" CW - 40 " Background0A0613 cDDDDDD", ""))
noteEd.OnEvent("LoseFocus", (*) => SaveNote())
vS.Push(Btn("x16 y" Y0 + 416 " w120", "Import file", (*) => ImportRun()))
vS.Push(Btn("x+8 yp w120", "Export file", (*) => ExportRun()))
vS.Push(Btn("x+8 yp w120", "Folder", (*) => OpenDir()))
vS.Push(Btn("x+8 yp w136", "Advanced editing", (*) => ShowView("adv")))

; -- fix a spot view --
vF := []
fixSteps := ["Test it (F8) and press F10 right where it goes wrong - or click that step in the list",
    "The selected step and everything after it is recorded again",
    "Press Re-record from here at the spawn: when ENEMIES LEFT shows, the run plays up to that step, beeps, then you play (F7 = stop)"]
for i, t in fixSteps {
    vF.Push(gw.AddText("x16 y" Y0 + (i - 1) * 34 " w22 h20 Center 0x200 Background3B2F6E cCFC6FF", i))
    vF.Push(gw.AddText("x46 y" Y0 + 2 + (i - 1) * 34 " w" CW - 30 " h32", t))
}
vF.Push(Btn("x16 y" Y0 + 386 " w200", "Re-record from here", (*) => FixFrom()))
vF.Push(Btn("x+8 yp w160", "Test it  ·  F8", (*) => TestRun()))
vF.Push(Btn("x+8 yp w144", "Back", (*) => ShowView("simple")))

; -- advanced view (the old Recorder) --
vA := []
vA.Push(Btn("x16 y" Y0 " w84", "Rec  F7", (*) => ToggleRec(true)))
vA.Push(Btn("x+4 yp w84", "Play  F8", (*) => TogglePlay()))
vA.Push(Btn("x+4 yp w84", "Stop  F9", (*) => StopPlay()))
vA.Push(Btn("x+4 yp w84", "Here  F10", (*) => MarkHere()))
vA.Push(Btn("x+4 yp w84", "Selected", (*) => PlaySelected()))
vA.Push(gw.AddText("x16 y" Y0 + 32 " w60 h20", "Speed %"))
vA.Push(spd := gw.AddEdit("x76 y" Y0 + 29 " w44 Number Background0A0613 cDDDDDD", "100"))
vA.Push(gw.AddText("x134 y" Y0 + 32 " w" CW - 230 " h20 cE0B04A", "For a stable run record with the keyboard only."))   ; 17.11: mouse turns replay differently every time
lv := gw.AddListView("x16 y" Y0 + 56 " w" CW " h320 Background12101C cDDDDDD", ["#", "Time s", "Wait ms", "Action", "Key", "Hold ms"])
lv.ModifyCol(1, 40), lv.ModifyCol(2, "70 Right"), lv.ModifyCol(3, "70 Right"), lv.ModifyCol(4, 120), lv.ModifyCol(5, 110), lv.ModifyCol(6, "70 Right")
lv.OnEvent("DoubleClick", (ctl, row) => row && view = "adv" && EditRow(row))
lv.OnEvent("Click", LvClick)                              ; own double-click check: NM_DBLCLK did not always reach us
vA.Push(Btn("x16 y" Y0 + 384 " w78", "Wait -100", (*) => AddSleep(-100)))
vA.Push(Btn("x+4 yp w78", "Wait +100", (*) => AddSleep(100)))
vA.Push(Btn("x+4 yp w70", "+ Wait", (*) => InsertPause()))
vA.Push(Btn("x+4 yp w70", "+ Key", (*) => InsertKey()))
vA.Push(Btn("x+4 yp w60", "Edit", (*) => (r := lv.GetNext()) ? EditRow(r) : Say("select a row first")))
vA.Push(Btn("x+4 yp w60", "Delete", (*) => DeleteRows()))
vA.Push(Btn("x16 y" Y0 + 414 " w84", "Save", (*) => Save()))
vA.Push(Btn("x+4 yp w84", "Export", (*) => ExportRun()))
vA.Push(Btn("x+4 yp w84", "Import", (*) => ImportRun()))
vA.Push(Btn("x+4 yp w84", "Folder", (*) => OpenDir()))
vA.Push(Btn("x+4 yp w96", "Run = my sens", (*) => TagRun()))
vA.Push(shotsCb := gw.AddCheckbox("x" CW - 70 " y" Y0 + 32 " -Theme Background12101C cDDDDDD", "Screenshots"))
vA.Push(Btn("x16 y" Y0 + 444 " w" CW, "Back to the simple view", (*) => ShowView("simple")))

; -- common bottom --
status := gw.AddText("x16 y" Y0 + 450 " w" CW " h18 c9A93B8", "")
keysTx := gw.AddText("x16 y" Y0 + 470 " w" CW " h18 Center c6F6890", "F7 record   ·   F8 test   ·   F9 stop   ·   F10 mark a spot")
gw.OnEvent("Close", (*) => ExitApp())
OnExit(AfterPlay)                                         ; closed (or restarted by the bot) in the middle of a replay

; the small strip at the top while recording / waiting / playing (the window itself hides then)
pg := Gui("+AlwaysOnTop -Caption +ToolWindow +E0x80020", "Recorder strip")   ; layered + transparent: clicks go through it to the game
DllCall("SetLayeredWindowAttributes", "ptr", pg.Hwnd, "uint", 0, "uchar", 235, "uint", 2)
pg.BackColor := "1B1530"
pg.SetFont("s11 cFFFFFF", "Segoe UI Semibold")
pgTx := pg.AddText("x14 y8 w452 h22 Center", "")
stripOn := false
view := "simple", justSaved := false, mouseCnt := 0, playArmed := false, fixRow := 0

argDir := A_Args.Length && DirExist(A_Args[1]) ? RTrim(A_Args[1], "\") "\" : ""
if argDir != "" {                                         ; opened from the bot: its Dimension run
    if !Load(argDir)
        dir := argDir                                     ; no log.txt yet: F7 / Save still go into this folder
} else
    OpenLast()
UpdateInfo()
ShowView(IniRead(INI, "ui", "recView", "simple") = "adv" ? "adv" : "simple", true)
SetTimer(Refresh, 250)

; one view visible; the list is shared by Fix a spot (small) and Advanced (with its tools)
ShowView(v, first := false) {
    global view := v
    for c in vS
        c.Visible := v = "simple"
    for c in vF
        c.Visible := v = "fix"
    for c in vA
        c.Visible := v = "adv"
    lv.Visible := v != "simple"
    if v = "fix" {
        lv.Move(16, Y0 + 104, CW, 274)
        if !lv.GetNext() && steps.Length
            lv.Modify(Max(1, steps.Length // 2), "Select Vis Focus")
    } else if v = "adv"
        lv.Move(16, Y0 + 56, CW, 320)
    bottom := v = "simple" ? Y0 + 446 : v = "fix" ? Y0 + 418 : Y0 + 476
    status.Move(, bottom), keysTx.Move(, bottom + 20)
    try IniWrite(v = "adv" ? "adv" : "simple", INI, "ui", "recView")
    Refresh()
    if first
        gw.Show("x" (A_ScreenWidth - CW - 50) " y40 AutoSize")
    else if WinExist("ahk_id " gw.Hwnd) && DllCall("IsWindowVisible", "ptr", gw.Hwnd)
        gw.Show("AutoSize NA")
}

; slot name, checks, the run card, the big button and the strip - every 250 ms
Refresh() {
    global stripOn
    busy := rec || armed || playing || playArmed
    if busy {
        tx := armed || playArmed ? "Waiting for ENEMIES LEFT...   F7 / F9 = cancel"
            : rec ? "●  REC  " Format("{:.1f}", (NowMs() - recStart) / 1000) " s   ·   F7 = stop and save"
            : "▶  Playing " curRow " / " steps.Length "   ·   F9 = stop   ·   F10 = mark this spot"
        if pgTx.Value != tx
            pgTx.Value := tx
        if !stripOn {
            stripOn := true
            gw.Hide()
            pg.Show("x" (A_ScreenWidth - 480) // 2 " y6 w480 h38 NA")
        }
        return
    }
    if stripOn {
        stripOn := false
        pg.Hide()
        gw.Show("AutoSize NA")                                ; the view may have changed while hidden (F10 -> Fix a spot)
    }
    sn := dir = "" ? "no run open" : SlotName(dir)
    if slotTx.Value != sn
        slotTx.Value := sn
    if view != "simple"
        return
    g := WinExist(GAME)
    SetChk(chkGame, g, "Roblox window found", "Roblox is not open - start the game first")
    SetChk(chkSens, mySens, "Sensitivity set (the same number as in Roblox)", "Type your Roblox sensitivity at the top (Settings > Camera)")
    if steps.Length {
        len := RunMs() / 1000
        runHead.Opt(justSaved ? "c7FD8A6" : "cDDDDDD")
        runHead.Value := justSaved ? "✓  Saved to this slot" : "This slot has a run"
        runSub.Value := Format("{:.1f}", len) " s · " steps.Length " steps" (NoteText() != "" ? " · " NoteText() : "")
            . (justSaved && mouseCnt ? "`nMouse used " mouseCnt " times - this part may play differently" : "`nRecording again replaces it - the old one is kept for Undo")
        bigBtn.Value := "Record again  ·  F7"
    } else {
        runHead.Opt("cDDDDDD")
        runHead.Value := "No run in this slot yet"
        runSub.Value := "Record one, or Import file a run from a friend"
        bigBtn.Value := "Start recording  ·  F7"
    }
    for c in [btnTest, btnFix, warnTx]
        c.Visible := steps.Length > 0
    btnUndo.Visible := Backups().Length > 0
}
SetChk(ctl, ok, yes, no) {
    t := (ok ? "✓  " yes : "✗  " no)
    if ctl.Value != t
        ctl.Value := t, ctl.Opt(ok ? "c7FD8A6" : "cFF7B7B"), ctl.Redraw()
}
; dimension\giant3 -> "Giant · slot 3", extreme_curse -> "Extreme · Curse"
SlotName(d) {
    n := RegExReplace(RTrim(d, "\"), ".*\\")
    if RegExMatch(n, "i)^extreme_(\w+)$", &m)
        return "Extreme · " StrTitle(m[1])
    if InStr(d, "\dimension\") && RegExMatch(n, "i)^([a-z]+?)(\d*)$", &m)
        return StrTitle(m[1]) " · slot " (m[2] != "" ? m[2] : 1)
    return "own run"
}
; length of the run, ms (a key press row adds its hold)
RunMs() {
    t := 0
    for st in steps
        t += st.w + (st.k = "kp" ? st.h : 0)
    return t
}
OpenDir() => Run('explorer.exe "' (dir != "" ? RTrim(dir, "\") : ROOT) '"')

; ---- input capture ----
gu := Gui()
rid := Buffer(16, 0)
NumPut("ushort", 1, "ushort", 2, "uint", 0x100, "ptr", gu.Hwnd, rid)     ; generic desktop / mouse, RIDEV_INPUTSINK
DllCall("RegisterRawInputDevices", "ptr", rid, "uint", 1, "uint", 16)
OnMessage(0x00FF, RawIn)
SetTimer(FlushMove, 8)                                    ; 13.11: small steps (was 25 ms -> 31 ms chunks; Windows runs this one every ~16 ms)
SetTimer(CheckHeld, 250)
SetTimer(Drain, 250)

; 13.11 (players: "actions get lost, worse than TinyTask"): InputHook("V") kept the typed text with the default limit of 1023 characters
; and then ended - after ~30 s of held W/A/S/D (auto-repeat counts too) no key was recorded any more. L0 = no text, no limit;
; OnEnd starts it again if anything still ends it.
ih := InputHook("V L0")
ih.KeyOpt("{All}", "N")                                   ; notify on every key, without blocking it
ih.OnKeyDown := KeyDown
ih.OnKeyUp := KeyUp
ih.OnEnd := (h) => SetTimer(() => h.Start(), -10)
ih.Start()

F7:: ToggleRec()
F8:: view = "adv" ? TogglePlay() : (playing || playArmed ? StopPlay() : TestRun())   ; 06.12: simple view - F8 = Test it (waits for ENEMIES LEFT)
F9:: StopPlay()
F10:: MarkHere()

; * = also with Shift / Ctrl / Alt held (13.11: without it a click or wheel with a held modifier was not recorded)
~*LButton:: Mouse("ld")
~*LButton up:: Mouse("lu")
~*RButton:: Mouse("rd")
~*RButton up:: Mouse("ru")
~*MButton:: Mouse("md")
~*MButton up:: Mouse("mu")
~*XButton1:: Mouse("x1d")
~*XButton1 up:: Mouse("x1u")
~*XButton2:: Mouse("x2d")
~*XButton2 up:: Mouse("x2u")
~*WheelUp:: Mouse("up")
~*WheelDown:: Mouse("dn")

#HotIf WinActive("ahk_id " gw.Hwnd) && lv.Focused
Enter:: (r := lv.GetNext()) && EditRow(r)
#HotIf

Say(s) => status.Value := s

; flat dark button (a Text control: real buttons cannot be coloured)
Btn(opt, label, fn) {
    b := gw.AddText(opt " h24 0x200 Center Background2A2540 cDDDDDD", label)
    b.OnEvent("Click", fn)
    return b
}

; ---- Roblox sensitivity ----
ReadSens() {
    v := Trim(IniRead(INI, "raid", "camSens", ""))            ; no default: 36 is the author's sensitivity, not yours (0 = not set yet)
    return IsInteger(v) && v >= 1 && v <= 1000 ? Integer(v) : 0
}
FmtSens(n) => n ? Format("{:.2f}", n / 100) : ""

; the field -> mySens and raid.ini camSens (the bot uses the same number x100)
; 13.11: the number is read as in Roblox (0.36, 3, 3.5 = 0.36, 3.00, 3.50; was: 3 -> 0.03, 2.5 rejected); above 10 = the old x100 form (36 = 0.36)
CommitSens() {
    global mySens
    v := Trim(StrReplace(sensEd.Value, ",", "."))
    if IsNumber(v) {
        n := Number(v) <= 10 ? Round(Number(v) * 100) : Round(Number(v))
        if n >= 1 && n <= 1000 && n != mySens {
            mySens := n
            try IniWrite(n, INI, "raid", "camSens")
        }
    }
    sensEd.Value := FmtSens(mySens)
    UpdateInfo()
}

; how much a recorded mouse move is multiplied here (1 = recorded with this sensitivity, or an old file without it)
MoveFactor() => recSens = "" || recSens = "0" || !mySens ? 1 : Integer(recSens) / mySens

MoveBy(dx, dy) {
    global carryX, carryY
    f := MoveFactor()
    if Abs(f - 1) > 0.005 {
        fx := dx * f + carryX, fy := dy * f + carryY
        dx := Round(fx), dy := Round(fy)
        carryX := fx - dx, carryY := fy - dy                  ; the rounding left over goes into the next move: the total turn stays right
    }
    DllCall("mouse_event", "uint", 1, "int", dx, "int", dy, "uint", 0, "ptr", 0)
}

; Windows pointer settings "t1 t2 accel speed" (Enhance pointer precision = accel 1). Recorded counts are raw (before Windows scales
; them), a replayed move goes through that scaling: the replay runs with the recording PC's settings, so a turn is the same.
PtrNow() {
    m := Buffer(12, 0), s := 10
    DllCall("SystemParametersInfo", "uint", 0x03, "uint", 0, "ptr", m, "uint", 0)         ; SPI_GETMOUSE
    DllCall("SystemParametersInfo", "uint", 0x70, "uint", 0, "int*", &s, "uint", 0)       ; SPI_GETMOUSESPEED
    return NumGet(m, 0, "int") " " NumGet(m, 4, "int") " " NumGet(m, 8, "int") " " s
}
; for this session only (fWinIni 0: not written to the profile - a crash leaves it until the next sign-in at most)
SetPtr(v) {
    p := StrSplit(v, " ")
    if p.Length != 4
        return
    m := Buffer(12, 0)
    NumPut("int", Integer(p[1]), "int", Integer(p[2]), "int", Integer(p[3]), m)
    DllCall("SystemParametersInfo", "uint", 0x04, "uint", 0, "ptr", m, "uint", 0)         ; SPI_SETMOUSE
    DllCall("SystemParametersInfo", "uint", 0x71, "uint", 0, "ptr", Integer(p[4]), "uint", 0)   ; SPI_SETMOUSESPEED
}

; ms with sub-ms precision (A_TickCount moves in 15.6 ms steps)
NowMs() {
    static f := 0
    if !f
        DllCall("QueryPerformanceFrequency", "int64*", &f)
    DllCall("QueryPerformanceCounter", "int64*", &c := 0)
    return c * 1000 / f
}

; Roblox holds the cursor in the middle of the game while the camera is locked (shift-lock / right button): the cursor is there NOW
; and the press was recorded there too (a menu button in the middle with a free cursor: the cursor is elsewhere, so it is moved)
NearCenter(x, y) {
    try {
        WinGetClientPos &cx, &cy, &cw, &ch, GAME
        MouseGetPos &mx, &my
        mx0 := cx + cw // 2, my0 := cy + ch // 2
        return Abs(mx - mx0) <= 40 && Abs(my - my0) <= 40 && Abs(x - mx0) <= 40 && Abs(y - my0) <= 40
    }
    return false
}

; the pointer settings and mouse buttons after a replay (also when the Recorder is closed in the middle of one)
AfterPlay(*) {
    global ptrWas
    if playing {
        for k in playDown
            Send "{" k " up}"
        for b in ["LButton", "RButton", "MButton", "XButton1", "XButton2"]
            if GetKeyState(b)
                Send "{" b " up}"
    }
    if ptrWas != "" && PtrNow() != ptrWas
        SetPtr(ptrWas)
    ptrWas := ""
}

; a button press at x, y. Roblox needs a mouse move just before it. 13.11 ("the mouse flies up"): with the cursor locked in the
; middle every jump to the recorded x, y (a few px off the centre) turned the camera - there a move of 2 px and back (net 0) instead.
PressAt(x, y) {
    if NearCenter(x, y) {
        DllCall("mouse_event", "uint", 1, "int", 2, "int", 0, "uint", 0, "ptr", 0)
        Sleep 8
        DllCall("mouse_event", "uint", 1, "int", -2, "int", 0, "uint", 0, "ptr", 0)
    } else {
        MouseMove x + 6, y + 6, 0
        Sleep 8
        MouseMove x, y, 0
    }
    Sleep 16                                                  ; one game frame (was 100 ms: every click came late)
}

UpdateInfo() {
    if !mySens
        info.Value := "Type your Roblox sensitivity (Roblox Settings > Camera) in the field above before recording."
    else if recSens = ""
        info.Value := "A new recording is saved with sensitivity " FmtSens(mySens) "."
    else if recSens = "0"
        info.Value := "Sensitivity of this run is unknown (old file): it is played as it is."
    else if Abs(MoveFactor() - 1) > 0.005
        info.Value := "Recorded at " FmtSens(Integer(recSens)) ", yours is " FmtSens(mySens) ": mouse moves are scaled x" Round(MoveFactor(), 2) "."
    else
        info.Value := "Recorded at " FmtSens(Integer(recSens)) " - the same as yours."
    if SubStr(k := KindOfDir(dir), 1, 5) = "xdim_"            ; Extreme: which map this run is for
        info.Value := "Extreme map: " StrUpper(SubStr(k, 6)) ". " info.Value
}

; ---- recording ----
RawIn(wParam, lParam, msg, hwnd) {
    global mdx, mdy, absX, absY, absSeen
    static hdr := A_PtrSize * 2 + 8, buf := Buffer(128, 0)     ; one buffer for all messages: a 1000 Hz mouse sends 1000 of them a second
    Critical
    if !rec
        return
    size := buf.Size
    if DllCall("GetRawInputData", "ptr", lParam, "uint", 0x10000003, "ptr", buf, "uint*", &size, "uint", hdr) = -1
        return
    if NumGet(buf, 0, "uint") != 0                            ; not a mouse
        return
    fl := NumGet(buf, hdr, "ushort"), x := NumGet(buf, hdr + 12, "int"), y := NumGet(buf, hdr + 16, "int")
    ; 17.11: the camera turns only with the right button held (Shift Lock off) - other moves were thousands of tiny steps that
    ; turned the replayed camera 180-360 degrees with Shift Lock on and did nothing without it
    cam := slOn || GetKeyState("RButton", "P")               ; 21.11: Shift Lock box on = every move turns the camera
    if fl & 1 {
        ; 13.11: MOUSE_MOVE_ABSOLUTE (RDP, virtual machines, Parsec, tablets) was dropped - no camera turn was recorded there.
        ; 0..65535 over the screen (over all screens with flag 2): the change since the last one, in px
        w := fl & 2 ? SysGet(78) : A_ScreenWidth, h := fl & 2 ? SysGet(79) : A_ScreenHeight
        px := x * w / 65535, py := y * h / 65535
        if absX != "" && cam
            mdx += px - absX, mdy += py - absY
        absX := px, absY := py, absSeen := true
    } else if cam
        mdx += x, mdy += y
}

; collected movement -> one step (every 8 ms while the mouse moves); a part of a px (absolute input) waits for the next one
FlushMove() {
    global mdx, mdy
    Critical                                                  ; a handler must not run Push in the middle of this one (the same move twice)
    if !rec {
        mdx := 0, mdy := 0
        return
    }
    dx := Round(mdx), dy := Round(mdy)
    if dx || dy
        Push("mm", dx, dy)
    mdx -= dx, mdy -= dy
}

; a key held for over 0.5 s that is up now but has no "key up" row (the up was missed): add it now, else every later press of it
; is skipped. 13.11: this ran inside KeyDown too and wrote "key up" before "key down" for quick taps and for keys sent by programs
; (their physical state is always up) - now only old keys, and the logical state counts as well.
CheckHeld() {
    Critical
    if !rec
        return
    for code, at in held.Clone()
        if NowMs() - at > 500 && !GetKeyState(SubStr(code, 1, 4)) && !GetKeyState(SubStr(code, 1, 4), "P")
            held.Delete(code), Add("ku", code, GetKeyName(code))
}

ToggleRec(fromBtn := false) {
    global rec, dir, shots, held, recStart, steps, recMs, recSens, shown, recPtr, absX, absY, mdx, mdy, mskip, absSeen
    global armed
    if playArmed {                                            ; F7 while a test / fix waits for ENEMIES LEFT: cancel it
        StopPlay()
        return
    }
    if playing
        return
    if fromBtn && !rec && WinExist(GAME)                      ; 06.12: the big button took the focus - keys must go to the game
        WinActivate GAME
    if armed {                                                ; F7 again while waiting: cancel
        armed := false
        SetTimer(ArmTick, 0)
        Say("REC cancelled")
        return
    }
    CommitSens()
    if !rec && !mySens {                                      ; a run recorded without the real sensitivity turns the camera wrong for everybody
        Say("Set your Roblox sensitivity first, then press F7")
        MsgBox("Type your Roblox sensitivity (Roblox Settings > Camera > Camera Sensitivity) in the field at the top, then press F7.`n`nThe run is saved with it, so it plays right on other PCs.", "Recorder", "Icon! 4096")
        return
    }
    if !rec && !HudSeen() {                                   ; 17.11: start at ENEMIES LEFT, like the bot (the map loads in a different time every run)
        armed := true
        Refresh()
        SetTimer(ArmTick, 50)
        Say("Waiting for ENEMIES LEFT - the recording starts by itself (F7 = cancel)")
        return
    }
    StartStop(false)
}

ArmTick() {
    global armed
    if !armed || playing || !HudSeen()                    ; critic 18.11: F8 Play while armed - the HUD must not start a recording over the replay
        return
    armed := false
    SetTimer(ArmTick, 0)
    SoundBeep 1200, 80
    StartStop(true)
}

HudSeen() {
    for f in ["enemies_left.png", "enemies_left_2.png"]
        if FileExist(A_ScriptDir "\..\img\" f)
            try if ImageSearch(&x, &y, HUD_BOX[1], HUD_BOX[2], HUD_BOX[3], HUD_BOX[4], "*80 *TransFF00FF " A_ScriptDir "\..\img\" f)
                return true
    return HudByColour()                                  ; 03.12: the game update broke the pictures - same colour check as the bot
}

; 03.12 (user: the recorder did not see ENEMIES LEFT in Curse): red text + dark diamond, only pixels inside the diamond
; (centre 1866,855) - the red Curse floor around it must not count. User's frame: red 397, dark 1914.
HudByColour() {
    w := 62, h := 60, sdc := DllCall("GetDC", "ptr", 0, "ptr")
    mdc := DllCall("CreateCompatibleDC", "ptr", sdc, "ptr")
    hbm := DllCall("CreateCompatibleBitmap", "ptr", sdc, "int", w, "int", h, "ptr")
    old := DllCall("SelectObject", "ptr", mdc, "ptr", hbm, "ptr")
    DllCall("BitBlt", "ptr", mdc, "int", 0, "int", 0, "int", w, "int", h, "ptr", sdc, "int", 1836, "int", 805, "uint", 0x00CC0020)
    DllCall("SelectObject", "ptr", mdc, "ptr", old)
    bi := Buffer(40, 0)
    NumPut("uint", 40, "int", w, "int", -h, "ushort", 1, "ushort", 32, bi)
    px := Buffer(w * h * 4)
    DllCall("GetDIBits", "ptr", mdc, "ptr", hbm, "uint", 0, "uint", h, "ptr", px, "ptr", bi, "uint", 0)
    DllCall("DeleteObject", "ptr", hbm)
    DllCall("DeleteDC", "ptr", mdc)
    DllCall("ReleaseDC", "ptr", 0, "ptr", sdc)
    red := 0, dk := 0
    Loop w * h {
        if Abs(Mod(A_Index - 1, w) - 30) + Abs((A_Index - 1) // w - 50) > 47
            continue
        c := NumGet(px, (A_Index - 1) * 4, "uint")
        r := c >> 16 & 0xFF, g := c >> 8 & 0xFF, b := c & 0xFF
        if r > 170 && g < 120 && b < 120
            red++
        else if r < 70 && g < 70 && b < 70
            dk++
    }
    return red >= 300 && red <= 800 && dk >= 1200
}

; hud: started by ENEMIES LEFT (the run is marked "; start hud", the bot starts it at the same moment)
StartStop(hud) {
    global rec, dir, shots, held, recStart, steps, recMs, recSens, shown, recPtr, absX, absY, mdx, mdy, mskip, absSeen, recHud
    rec := !rec
    if rec {
        recHud := hud
        recSens := String(mySens)                             ; a new recording is made with this sensitivity (the field may change while recording)
        recPtr := PtrNow()
        DllCall("winmm\timeBeginPeriod", "uint", 1)           ; the 8 ms move timer really runs every 8 ms
        dir := argDir != "" ? argDir : ROOT FormatTime(, "yyyyMMdd_HHmmss") "\"   ; from the bot: the new run replaces its log.txt
        DirCreate dir
        if FileExist(dir "log.txt")                           ; the run that is there stays (an accidental F7 F7 must not wipe it)
            FileCopy dir "log.txt", dir "log.before_rec_" FormatTime(, "yyyyMMdd_HHmmss") ".txt", 1
        shots := 0, recStart := NowMs(), held := Map(), steps := [], recMs := 0, shown := 0, absX := "", absY := "", mdx := 0, mdy := 0, mskip := Map(), absSeen := false
        lv.Delete()
        UpdateInfo()
        if !hud
            SoundBeep 1200, 80                                ; 06.12: start / stop are heard (the player looks at the game)
        Say("REC" (hud ? " from ENEMIES LEFT" : "") "...  (F7 = stop)")
    } else {
        DllCall("winmm\timeEndPeriod", "uint", 1)
        if absSeen                                            ; absolute input (RDP...): the moves are screen px already - played 1:1
            recPtr := "0 0 0 10"
        Fill()
        Save()
        global justSaved := true, mouseCnt := MouseUses()
        SoundBeep 900, 70
        SoundBeep 700, 90
        Say("REC stopped: " steps.Length " steps -> " dir)
        Refresh()
    }
}

Mouse(kind) {
    Critical
    if !rec
        return
    MouseGetPos &x, &y, &win
    own := false
    try own := WinGetPID("ahk_id " win) = ProcessExist()      ; clicks on our own window (Rec F7 to stop) are not part of the run
    btn := SubStr(kind, 1, -1), last := SubStr(kind, -1)      ; ld -> l, d; x1u -> x1, u; wheel: up / dn
    if last = "u" {
        ; 13.11: a release over this window was dropped and the button stayed held in the replay - a release goes in when its press did
        if mskip.Has(btn)                                     ; mskip: buttons pressed on our own window (cleared at F7)
            return mskip.Delete(btn)
    } else if own {
        if last = "d"
            mskip[btn] := true
        return
    }
    Add(kind, x, y, last = "d")
}

KeyDown(ih, vk, sc) {
    Critical
    name := GetKeyName(Format("vk{:x}sc{:x}", vk, sc)), code := Format("vk{:02X}sc{:03X}", vk, sc)
    if !rec || name ~= "^F(7|8|9|10)$" || held.Has(code)         ; held: ignore auto-repeat (a key held since before F7 goes in at its 1st repeat)
        return
    if name ~= "^[LR]Shift$" && !slOn {                       ; 17.11: Shift switches Shift Lock - a toggle, so the replay turned it off as often as on
        global shiftSaid
        if !shiftSaid
            shiftSaid := true, Say("Shift is not recorded: tick Shift Lock in the Recorder, or turn the camera with the right mouse button")
        return
    }
    held[code] := NowMs()
    Add("kd", code, name, true)
}

KeyUp(ih, vk, sc) {
    Critical
    name := GetKeyName(Format("vk{:x}sc{:x}", vk, sc)), code := Format("vk{:02X}sc{:03X}", vk, sc)
    if !rec || name ~= "^F(7|8|9|10)$" || !held.Has(code)
        return
    held.Delete(code)
    Add("ku", code, name)
}

Add(kind, a, b := "", shot := false) {
    global shots, shotAt
    FlushMove()                                               ; keep the order: movement before this event
    num := ""
    if shot && shotsCb.Value && (kind != "kd" || A_TickCount - shotAt > 1500) {    ; mouse downs always, key downs throttled
        shotAt := A_TickCount
        shots += 1
        num := Format("{:03}", shots)
    }
    Push(kind, a, b, num)
    if num != ""
        QueueShot(dir num ".png")
}

; a screenshot (~0.3 s to save a PNG) in another process. 13.11: here it held up the recording - keys and moves of those 0.3 s
; got squeezed together in time.
QueueShot(file) {
    try Run('"' A_AhkPath '" "' A_ScriptDir '\RecShot.ahk" "' file '"')
}

Push(kind, a, b := "", num := "") {
    global recMs
    ms := Round(NowMs() - recStart)                           ; 13.11: exact ms (A_TickCount gave 15.6 ms steps); w adds up to ms exactly
    st := {w: Max(0, ms - recMs), k: kind, a: a, b: b, c: "", s: num, h: 0, t: 0}
    recMs += st.w
    st.t := recMs
    steps.Push(st)
    static partAt := 0
    if A_TickCount - partAt > 3000                            ; a long recording is kept on disk as it goes (log.partial.txt), every 3 s
        partAt := A_TickCount, SetTimer(SavePartial, -50)
}

; new steps -> the list, in one go every 250 ms (not inside the handlers)
Drain() {
    global shown
    Critical                                                  ; F7-stop (Fill) must not run in the middle of it
    if !rec || shown >= steps.Length
        return
    lv.Opt("-Redraw")
    while shown < steps.Length {
        shown += 1
        lv.Add(, shown, Row(steps[shown], steps[shown].t)*)
    }
    lv.Opt("+Redraw")
    lv.Modify(shown, "Vis")
}

SavePartial() {
    if !rec || dir = ""
        return
    try FileDelete dir "log.partial.txt"
    try FileAppend LogText(), dir "log.partial.txt"
}

; ---- list ----
; key text of a key step: Latin letter / digit from the vk code whatever the layout, else the recorded name
KeyLabel(st) {
    if RegExMatch(st.a, "i)^vk([0-9A-F]{2})", &m) && ((v := Integer("0x" m[1])) >= 0x30 && v <= 0x39 || v >= 0x41 && v <= 0x5A)
        return Chr(v)
    return st.b
}

; list columns of a step (after "#"): time s, wait ms, action, key, hold ms; at = ms from the start
Row(st, at) {
    names := Map("mm", "mouse move", "ld", "left down", "lu", "left up", "rd", "right down", "ru", "right up",
        "md", "middle down", "mu", "middle up", "x1d", "side 1 down", "x1u", "side 1 up", "x2d", "side 2 down", "x2u", "side 2 up",
        "up", "wheel up", "dn", "wheel down", "kd", "hold down", "ku", "release", "kp", "press", "wait", "WAIT")
    if st.k = "kd" || st.k = "ku" || st.k = "kp"
        label := KeyLabel(st)
    else if st.k = "wait"
        label := ""
    else
        label := st.a "," st.b                                ; mm: dx,dy; clicks and wheel: x,y
    return [Format("{:.1f}", at / 1000), st.w, names.Has(st.k) ? names[st.k] : st.k, label, st.k = "kp" ? st.h : ""]
}

Fill() {
    lv.Opt("-Redraw")
    lv.Delete()
    at := 0
    for i, st in steps {
        at += st.w
        lv.Add(, i, Row(st, at)*)
        if st.k = "kp"
            at += st.h                                        ; the next row's time includes the hold
    }
    lv.Opt("+Redraw")
}

Selected() {
    r := 0, list := []
    while r := lv.GetNext(r)
        list.Push(r)
    return list
}

; two clicks on the same row within the system double-click time = edit it
LvClick(ctl, row) {
    static lastT := 0, lastR := 0
    if view = "adv" && row && row = lastR && A_TickCount - lastT <= DllCall("GetDoubleClickTime") {   ; Fix a spot: a click only picks the step
        lastT := 0
        EditRow(row)
        return
    }
    lastT := A_TickCount, lastR := row
}

; ---- replay ----
StopPlay() {
    global playing, playArmed, armed, fixRow
    playing := false
    if playArmed || armed {                                   ; 06.12: F9 also cancels a wait for ENEMIES LEFT
        playArmed := false, armed := false, fixRow := 0
        SetTimer(PlayArmTick, 0), SetTimer(ArmTick, 0)
        Say("cancelled")
    }
}

TogglePlay() {
    if playing {
        StopPlay()
        return
    }
    from := lv.GetNext()
    Play(from ? from : 1, steps.Length)
}

PlaySelected() {
    list := Selected()
    if list.Length
        Play(list[1], list[list.Length])
}

MarkHere() {
    global markRow
    if !playing
        return
    markRow := curRow
    StopPlay()
}

Play(from, to) {
    global playing, curRow, markRow, carryX, carryY, ptrWas, playDown
    if rec || playing || !steps.Length
        return
    CommitSens()
    playing := true
    global armed
    if armed                                                  ; critic 18.11: Play cancels the armed F7 recording
        armed := false, SetTimer(ArmTick, 0), Say("REC cancelled (Play)")
    curRow := from                                            ; F10 in the first moments marks this row, not an old one
    carryX := 0, carryY := 0
    if WinExist(GAME)
        WinActivate GAME                                      ; keys go to the game, not to this window
    ptrWas := PtrNow()
    if recPtr != "" && recPtr != ptrWas
        SetPtr(recPtr)                                        ; back below, after the replay
    Sleep 300
    down := playDown := Map()                                 ; global: AfterPlay releases it when the Recorder is closed mid-replay
    i := from
    ; times are kept against the replay start, not added up from Sleep (Sleep 20 really sleeps ~31 ms): with a 1 ms timer
    ; each step is within a few ms of the recording
    DllCall("winmm\timeBeginPeriod", "uint", 1)
    t0 := NowMs(), due := 0                                   ; 13.11: QPC ms (A_TickCount moves in 15.6 ms steps even with a 1 ms timer)
    while playing && i <= to && i <= steps.Length {
        st := steps[i], curRow := i                           ; read now: rows edited during the replay count
        sp := Max(10, Integer("0" spd.Value))
        due += st.w * 100 / sp
        while playing && NowMs() - t0 < due                   ; short sleeps, so a stop is noticed at once
            Sleep Min(10, Max(1, Floor(due - (NowMs() - t0)) - 1))
        lv.Modify(0, "-Select")
        lv.Modify(i, "Select Vis")
        Say("playing " i " / " to)
        if !playing
            break
        if st.k = "kp" {                                      ; key press: down, hold on the same clock, up
            Send "{" st.a " down}"
            down[st.a] := true
            due += st.h * 100 / sp
            while playing && NowMs() - t0 < due
                Sleep Min(10, Max(1, Floor(due - (NowMs() - t0)) - 1))
            Send "{" st.a " up}"
            if down.Has(st.a)
                down.Delete(st.a)
        } else
            Do(st, down)
        i++
    }
    for k in down                                             ; stopped in the middle: release everything still held
        Send "{" k " up}"
    AfterPlay()
    DllCall("winmm\timeEndPeriod", "uint", 1)
    playing := false
    if markRow {                                              ; F10: show the row, ready for Wait +100
        if view = "simple"                                    ; 06.12: simple view - straight to Fix a spot with that step picked
            ShowView("fix")
        lv.Modify(0, "-Select")
        lv.Modify(markRow, "Select Vis Focus")
        lv.Focus()
        Say(view = "fix" ? "Marked step " markRow " - press Re-record from here (or pick a step a bit earlier)"
            : "F10 at row " markRow " - press Wait +100 (or select a row a bit higher), then Save")
        markRow := 0
    } else
        Say(i > to ? "replay finished" : "replay stopped at row " i)
    return i > to                                             ; 06.12: true = played to the end (Fix a spot goes on with the recording)
}

Do(st, down) {
    switch st.k {
        case "kd":
            Send "{" st.a " down}"
            down[st.a] := true
        case "ku":
            Send "{" st.a " up}"
            if down.Has(st.a)
                down.Delete(st.a)
        case "wait", "kp":                                    ; wait: only time; kp is played in Play (needs its clock)
        case "mm":
            MoveBy(Integer(st.a), Integer(st.b))
        default:
            if st.k = "up" || st.k = "dn" {                   ; wheel: a tiny move there and back (net 0). An absolute MouseMove to the recorded x, y turned the camera
                DllCall("mouse_event", "uint", 1, "int", 3, "int", 0, "uint", 0, "ptr", 0)
                Sleep 8
                DllCall("mouse_event", "uint", 1, "int", -3, "int", 0, "uint", 0, "ptr", 0)
                Sleep 16
                Send st.k = "up" ? "{WheelUp}" : "{WheelDown}"
                return
            }
            b := SubStr(st.k, 1, -1), d := SubStr(st.k, -1) = "d"
            if !BUTTONS.Has(b)
                return
            if d && IsInteger(st.a) && IsInteger(st.b)        ; only before a press: a jump while a button holds the camera turned it
                PressAt(Integer(st.a), Integer(st.b))
            Click BUTTONS[b] (d ? " Down" : " Up")
    }
}

; ---- editing ----
; a wait row before the selected row: everything after it comes that much later
InsertPause() {
    if playing
        return
    r := lv.GetNext() || steps.Length + 1                     ; nothing selected: at the end
    dlg := Gui("+Owner" gw.Hwnd " +AlwaysOnTop", "Add wait")  ; own dialog owned by the window: an InputBox opened behind the always-on-top Recorder
    dlg.SetFont("s9", "Segoe UI")
    dlg.AddText(, (r > steps.Length ? "Wait at the end" : "Wait before row " r) ", ms (1000 = 1 s):")
    fw := dlg.AddEdit("w120 Number", "1000")
    dlg.AddButton("xm w90 Default", "OK").OnEvent("Click", Ok)
    dlg.AddButton("x+4 w90", "Cancel").OnEvent("Click", (*) => dlg.Destroy())
    dlg.OnEvent("Escape", (*) => dlg.Destroy())
    dlg.Show()

    Ok(*) {
        ms := Integer("0" fw.Value)
        dlg.Destroy()
        if playing || !ms || r > steps.Length + 1
            return
        steps.InsertAt(r, {w: ms, k: "wait", a: "", b: "", c: "", s: "", h: 0, t: 0})
        Fill()
        lv.Modify(0, "-Select")
        lv.Modify(r, "Select Vis")
        Say("wait " ms " ms added as row " r " (Save to keep it)")
    }
}

; longer / shorter wait before the selected rows: everything after them moves too
AddSleep(ms) {
    list := Selected()
    if !list.Length {
        Say("select a row first")
        return
    }
    for r in list
        steps[r].w := Max(0, steps[r].w + ms)
    Fill()
    for r in list
        lv.Modify(r, "Select")
    lv.Modify(list[1], "Vis")
    Say("wait " (ms > 0 ? "+" : "") ms " ms on " list.Length " row(s) (Save to keep it)")
}

; one key step (press = down, hold, up; or down only / up only) before the selected row
InsertKey() {
    r := lv.GetNext()
    if !r || playing {
        Say("select a row first")
        return
    }
    dlg := Gui("+Owner" gw.Hwnd " +AlwaysOnTop", "Add key")
    dlg.SetFont("s9", "Segoe UI")
    dlg.AddText("Section", "Type")
    ft := dlg.AddDropDownList("x+4 w150 Choose1", ["Press (down + up)", "Key down only", "Key up only"])
    dlg.AddText("xs", "Key")
    fk := dlg.AddEdit("x+4 w70", "q")
    ht := dlg.AddText("x+14", "Hold ms")
    fh := dlg.AddEdit("x+4 w120 Number", "100")
    ft.OnEvent("Change", (*) => (ht.Enabled := fh.Enabled := ft.Value = 1))   ; hold only for a press; down / up rows let one key stay held across others
    dlg.AddButton("xs w90 Default", "OK").OnEvent("Click", Ok)
    dlg.AddButton("x+4 w90", "Cancel").OnEvent("Click", (*) => dlg.Destroy())
    dlg.OnEvent("Escape", (*) => dlg.Destroy())
    dlg.Show()

    Ok(*) {
        name := Trim(fk.Value)
        if !name || !GetKeyVK(name) {
            MsgBox "Unknown key: " name, "Recorder", 0x30
            return
        }
        if playing || r > steps.Length
            return
        code := Format("vk{:02X}sc{:03X}", GetKeyVK(name), GetKeySC(name)), nm := GetKeyName(name)
        kind := ["kp", "kd", "ku"][ft.Value]
        steps.InsertAt(r, {w: 0, k: kind, a: code, b: nm, c: "", s: "", h: kind = "kp" ? Integer("0" fh.Value) : 0, t: 0})
        dlg.Destroy()
        Fill()
        lv.Modify(r, "Select Vis")
        Say("key row added before row " r + 1 " (Save to keep it)")
    }
}

EditRow(r) {
    static lastAt := 0
    if A_TickCount - lastAt < 600 || WinExist("Row ahk_class AutoHotkeyGUI ahk_pid " ProcessExist())   ; one dialog: Click and DoubleClick may both fire
        return
    lastAt := A_TickCount
    if r < 1 || r > steps.Length
        return
    st := steps[r], key := st.k = "kd" || st.k = "ku" || st.k = "kp"
    ed := Gui("+Owner" gw.Hwnd " +AlwaysOnTop", "Row " r)
    ed.SetFont("s9", "Segoe UI")
    ed.AddText("w90", "Wait ms")
    fw := ed.AddEdit("x+4 w90 Number", st.w)
    orig := key ? KeyLabel(st) : ""                           ; latin letter from the vk code (st.b may be mangled)
    wt := st.k = "wait"                                       ; a wait row has only its Wait ms
    fa := "", fb := "", fh := ""
    if !wt {
        ed.AddText("xm w90", key ? "Key (e.g. w, Space)" : st.k = "mm" ? "dx" : "X")
        fa := ed.AddEdit("x+4 w90", key ? orig : st.a)
    }
    if !key && !wt {
        ed.AddText("xm w90", st.k = "mm" ? "dy" : "Y")
        fb := ed.AddEdit("x+4 w90", st.b)
    }
    if st.k = "kp" {
        ed.AddText("xm w90", "Hold ms")
        fh := ed.AddEdit("x+4 w90 Number", st.h)
    }
    ed.AddButton("xm w90 Default", "OK").OnEvent("Click", Ok)
    ed.AddButton("x+4 w90", "Cancel").OnEvent("Click", (*) => ed.Destroy())
    ed.Show()

    Ok(*) {
        try {
            st.w := Integer("0" fw.Value)
            if key {
                name := Trim(fa.Value)
                if name != orig {                             ; rebuild the code only when the key text was changed
                    if !GetKeyVK(name)
                        throw Error("unknown key: " name)
                    st.a := Format("vk{:02X}sc{:03X}", GetKeyVK(name), GetKeySC(name)), st.b := GetKeyName(name)
                }
                if st.k = "kp"
                    st.h := Integer("0" fh.Value)
            } else if !wt
                st.a := Integer(fa.Value), st.b := Integer(fb.Value)
        } catch as e {
            MsgBox e.Message, "Recorder", 0x30
            return
        }
        Fill()
        lv.Modify(r, "Select Vis")
        ed.Destroy()
        Say("row " r " changed (Save to keep it)")
    }
}

DeleteRows() {
    list := Selected()
    if !list.Length || playing
        return
    Loop list.Length
        steps.RemoveAt(list[list.Length - A_Index + 1])
    Fill()
    if steps.Length                                           ; stay at the place of the deleted row (the next one, or the last)
        lv.Modify(Min(list[1], steps.Length), "Select Vis Focus")
    Say(list.Length " rows deleted (Save to keep it)")
}

; ---- files ----
Save() {
    global dir, recSens
    if !steps.Length
        return
    CommitSens()
    if dir = "" {                                             ; nothing opened yet: a new folder instead of a silent no-op
        dir := ROOT FormatTime(, "yyyyMMdd_HHmmss") "\"
        DirCreate dir
    }
    if recSens = ""
        recSens := String(mySens)                             ; recorded here: from now on the file says with which sensitivity
    try FileDelete dir "log.txt"
    FileAppend LogText(), dir "log.txt"
    try FileDelete dir "log.partial.txt"
    Backups(true)                                             ; 06.12: the 10 newest backups stay, older ones go to the Recycle Bin
    UpdateInfo()
    lv.Modify(0, "-Select")
    lv.Modify(1, "Select Vis Focus")
    Say("saved: " dir "log.txt")
}

; forgot to set the sensitivity before recording: mark the opened run as recorded at the one in the field (no new recording needed)
TagRun() {
    global recSens, recPtr
    CommitSens()
    if !steps.Length || playing || rec
        return
    if !mySens {
        Say("Type your Roblox sensitivity in the field first")
        return
    }
    if MsgBox("Mark this run as recorded at sensitivity " FmtSens(mySens) "?`n`nUse it only when it was recorded at exactly this sensitivity.", "Recorder", "YesNo Icon? 4096") != "Yes"
        return
    recSens := String(mySens)
    if recPtr != "0 0 0 10"                                  ; recorded over RDP (1:1) stays 1:1
        recPtr := PtrNow()
    Save()
}

; the whole list as log.txt text
LogText() {
    t := 0, out := "; recording " A_ScreenWidth "x" A_ScreenHeight "`n"
    s := recSens = "" ? mySens : recSens                      ; opened from a file: its own sensitivity stays (an edit does not change who recorded it)
    if s != "0"
        out .= "; sens " s "`n"
    if recPtr != ""
        out .= "; ptr " recPtr "`n"
    if recHud
        out .= "; start hud`n"
    if (sp := Integer("0" spd.Value)) && sp != 100          ; 19.11 player: the bot plays the run at this speed too (Save keeps it)
        out .= "; speed " Max(10, sp) "`n"
    for st in steps {
        t += st.w                                             ; t = the moment of the step (for kp: the press)
        out .= Format("{:.3f}", t / 1000) "," st.k "," st.a "," StrReplace(st.b, ",", "Comma") "," (st.k = "kp" ? st.h : st.c) "," st.s "`n"   ; key name "," would split the line
        if st.k = "kp"
            t += st.h                                         ; the next row's time already includes the hold
    }
    return out
}

; log text -> {steps, sens}; sens "0" = the file has no "; sens" line
; 17.12: an Arifureta macro (log.txt: "t<TAB>key<TAB>W down|up") -> this Recorder's rows "t,kd|ku,vkXXscYYY,name,,".
; Keys only: its mouse / camera lines are left out (counted in skipped). Both start at ENEMIES LEFT ("; start hud").
ArifToRun(txt, &skipped) {
    out := "; recording 1920x1080`n; start hud`n", cnt := Map()
    for line in StrSplit(txt, "`n", "`r") {
        p := StrSplit(line, "`t")
        if p.Length < 3 || !IsNumber(p[1])
            continue
        if p[2] != "key" {
            if p[2] ~= "^(look|drag|wheel|attack|move)$"
                cnt[p[2]] := (cnt.Has(p[2]) ? cnt[p[2]] : 0) + 1
            continue
        }
        k := StrSplit(p[3], " "), name := k[1], act := k.Length > 1 ? k[2] : ""
        if name ~= "^(Left|Right|Up|Down|F10)$"
            continue
        vk := StrLen(name) = 1 ? Ord(StrUpper(name)) : name = "Space" ? 0x20 : name = "Shift" ? 0xA0 : name = "Ctrl" ? 0xA2
            : name = "Tab" ? 0x09 : name = "Esc" ? 0x1B : name = "PageUp" ? 0x21 : name = "PageDown" ? 0x22
            : RegExMatch(name, "^F(\d+)$", &fm) ? 0x6F + fm[1] : RegExMatch(name, "^vk([0-9A-Fa-f]{2})$", &vm) ? Integer("0x" vm[1]) : 0
        if !vk
            continue
        code := Format("vk{:02X}sc{:03X}", vk, GetKeySC(Format("vk{:02X}", vk)))
        an := StrLen(name) = 1 ? StrLower(name) : name = "Shift" ? "LShift" : name = "Ctrl" ? "LControl" : name = "Esc" ? "Escape" : name = "PageUp" ? "PgUp" : name = "PageDown" ? "PgDn" : name   ; not GetKeyName: a Cyrillic layout gave "ц"
        out .= Format("{:.3f}", Number(p[1])) "," (act = "down" ? "kd" : "ku") "," code "," an ",,`n"
    }
    skipped := ""
    for k, v in cnt
        skipped .= (skipped = "" ? "" : ", ") k " " v
    return out
}

ParseLog(txt) {
    list := [], prev := 0
    for line in StrSplit(txt, "`n", "`r") {
        p := StrSplit(line, ",")
        if p.Length < 3 || SubStr(line, 1, 1) = ";" || !InStr(OPS, " " p[2] " ") || !IsNumber(Trim(p[1]))
            continue
        t := Number(Trim(p[1])) * 1000
        h := 0, col5 := p.Length > 4 ? p[5] : ""
        if p[2] = "kp"
            h := IsInteger(col5) ? Integer(col5) : 100, col5 := ""
        list.Push({w: Round(Max(0, t - prev)), k: p[2], a: p[3], b: p.Length > 3 ? p[4] : "", c: col5, s: p.Length > 5 ? p[6] : "", h: h, t: 0})
        prev := t + h
    }
    ; merge simple pairs: key down X, then at once key up X (no screenshot on the up) -> one kp row, same timing
    merged := [], i := 1
    while i <= list.Length {
        st := list[i]
        if st.k = "kd" && i < list.Length && list[i + 1].k = "ku" && list[i + 1].a = st.a && list[i + 1].s = "" {
            merged.Push({w: st.w, k: "kp", a: st.a, b: st.b, c: "", s: st.s, h: list[i + 1].w, t: 0})
            i += 2
        } else
            merged.Push(st), i += 1
    }
    return {steps: merged, sens: RegExMatch(txt, "m)^; sens (\d+)", &m) ? m[1] : "0",
        ptr: RegExMatch(txt, "m)^; ptr (-?\d+ -?\d+ -?\d+ \d+)", &pm) ? pm[1] : "", hud: !!RegExMatch(txt, "m)^; start hud"),
        speed: RegExMatch(txt, "m)^; speed (\d+)", &spm) ? spm[1] : "100"}
}

Load(folder) {
    global dir, steps, recSens, recPtr, recHud
    if !FileExist(folder "\log.txt")
        return false
    dir := RTrim(folder, "\") "\"
    r := ParseLog(FileRead(dir "log.txt"))
    steps := r.steps, recSens := r.sens, recPtr := r.ptr, recHud := r.hud, spd.Value := r.speed
    Fill()
    global justSaved := false
    noteEd.Value := ReadNote()
    Say("opened: " (InStr(dir, "\dimension\") ? SlotName(dir) : dir) " (" steps.Length " steps)")
    return true
}

OpenLast() {
    last := ""
    Loop Files ROOT "*", "D"
        last := A_LoopFilePath
    if last != ""
        Load(last)
}

; the kind of run a folder belongs to (dimension\giant3 -> giant, ...\extreme -> xdim), "" for a folder of the Recorder itself
KindOfDir(d) {
    if RegExMatch(RTrim(d, "\"), "i)\\extreme_([a-z0-9]+)$", &m)   ; Extreme: one run per map (extreme_curse -> xdim_curse)
        return "xdim_" StrLower(m[1])
    if RegExMatch(RTrim(d, "\"), "i)\\(giant|halloween|death|extreme)\d*$", &m)
        return m[1] = "extreme" ? "xdim" : StrLower(m[1])
    return ""
}

; ---- export / import: one shareable file ----
ExportRun() {
    gw.Opt("+OwnDialogs")
    if !steps.Length || rec || playing {
        Say("nothing to export")
        return
    }
    CommitSens()
    k := KindOfDir(dir)
    DirCreate RUNS
    f := FileSelect("S16", RUNS (k != "" ? k : "run") "_" FormatTime(, "yyyyMMdd") ".adrun", "Export run", "Run (*.adrun)")
    if f = ""
        return
    if !(f ~= "i)\.adrun$")
        f .= ".adrun"
    try FileDelete f
    FileAppend "; adrun 1`n" (k != "" ? "; kind " k "`n" : "") (NoteText() != "" ? "; note " NoteText() "`n" : "") LogText(), f, "UTF-8"
    Say("exported: " f)
    try Run('explorer.exe /select,"' f '"')
}

ImportRun() {
    global steps, recSens, recPtr, recHud
    if rec || playing
        return
    gw.Opt("+OwnDialogs")
    f := FileSelect(1, RUNS, "Import run", "Run (*.adrun; *.txt; *.arifmacro)")
    if f = ""
        return
    ; 17.12 (Maks: "this is not a run file" for an Arifureta macro): an .arifmacro (zip) gives its log.txt
    if f ~= "i)\.arifmacro$" {
        tmp := A_Temp "\adbot_arif_log.txt"
        try FileDelete tmp
        RunWait('powershell -NoProfile -Command "Add-Type -AssemblyName System.IO.Compression.FileSystem; $z = [IO.Compression.ZipFile]::OpenRead(\"' f '\"); $e = $z.GetEntry(\"log.txt\"); if ($e) { [IO.Compression.ZipFileExtensions]::ExtractToFile($e, \"' tmp '\", $true) }; $z.Dispose()"', , "Hide")
        if !FileExist(tmp) {
            Say("this Arifureta file has no recording in it")
            return
        }
        f := tmp
    }
    try txt := FileRead(f)
    catch {
        Say("cannot read the file")
        return
    }
    if InStr(txt, "`tkey`t") {                                ; an Arifureta recording (tab lines): its keys become this Recorder's rows
        txt := ArifToRun(txt, &skipped)
        if skipped != ""
            Say("Arifureta recording: keys only (left out: " skipped ")")
    }
    r := ParseLog(txt)
    if r.steps.Length < 3 {
        Say("this is not a run file")
        return
    }
    k := KindOfDir(dir), warn := ""
    if k != "" && RegExMatch(txt, "m)^; kind (\w+)", &m) && m[1] != k && !(m[1] = "xdim" && SubStr(k, 1, 5) = "xdim_")   ; an old Extreme export: map unknown
        warn .= "This run is for '" m[1] "', the open folder is '" k "'.`n"
    if RegExMatch(txt, "m)^; recording (\d+)x(\d+)", &sz) && (sz[1] != A_ScreenWidth || sz[2] != A_ScreenHeight)
        warn .= "It was recorded on a " sz[1] "x" sz[2] " screen, yours is " A_ScreenWidth "x" A_ScreenHeight ": clicks may land in the wrong place.`n"
    ; 06.12: always say what is in the file before it replaces this slot's run
    t := 0
    for st in r.steps
        t += st.w + (st.k = "kp" ? st.h : 0)
    about := "Run: " Format("{:.1f}", t / 1000) " s, " r.steps.Length " steps"
        . (RegExMatch(txt, "m)^; kind (\w+)", &km) ? ", for " km[1] : "")
        . (r.sens != "0" ? ", sensitivity " FmtSens(Integer(r.sens)) : "")
        . (RegExMatch(txt, "m)^; note (.+)$", &nm) ? "`nNote: " Trim(nm[1]) : "") "`n`n"
    if MsgBox(about warn (warn != "" ? "`n" : "") "Put it into this slot? The run that is here now is kept for Undo.", "Import run", "YesNo Icon? 262144") != "Yes"
        return
    if dir != "" && FileExist(dir "log.txt")
        FileCopy dir "log.txt", dir "log.before_import_" FormatTime(, "yyyyMMdd_HHmmss") ".txt", 1   ; the run that was here before stays
    steps := r.steps, recSens := r.sens, recPtr := r.ptr, recHud := r.hud, spd.Value := r.speed
    Fill()
    UpdateInfo()
    Save()                                                    ; 06.12: saved at once (the simple view has no Save button; the old run is a backup)
    if RegExMatch(txt, "m)^; note (.+)$", &nm2)
        noteEd.Value := Trim(nm2[1]), SaveNote()
    global justSaved := true, mouseCnt := MouseUses()
    Say("imported " steps.Length " steps and saved (the old run: Undo)")
}

; ---- simple view: test, fix a spot, undo, note (06.12) ----
; Test it: like the bot - a run that starts at ENEMIES LEFT waits for it (at the spawn), then plays from the start
TestRun() {
    global playArmed
    if rec || playing || armed || !steps.Length
        return
    CommitSens()
    if !GameFront()
        return
    if recHud && !HudSeen() {
        playArmed := true
        SetTimer(PlayArmTick, 50)
        Say("Test: waiting for ENEMIES LEFT - the run plays from the start then (F9 = cancel)")
        Refresh()
        return
    }
    Play(1, steps.Length)
}

PlayArmTick() {
    global playArmed
    if !playArmed || rec || playing || !HudSeen()
        return
    playArmed := false
    SetTimer(PlayArmTick, 0)
    if !GameFront() {                                         ; keys only into the game (it may have been closed while waiting)
        global fixRow := 0
        return
    }
    SoundBeep 1200, 80
    if fixRow
        FixGo()
    else
        Play(1, steps.Length)
}

; Fix a spot: the run plays up to the picked step, then the recording goes on from there (the steps before it stay as they are)
FixFrom() {
    global fixRow, playArmed
    if rec || playing || armed || playArmed
        return
    r := lv.GetNext()
    if r < 2 || r > steps.Length {
        Say("Pick the step where it goes wrong in the list (not the first one)")
        return
    }
    CommitSens()
    if Integer("0" spd.Value) != 100 {
        MsgBox("Set Speed % back to 100 (Advanced editing) before fixing a spot - the new part is recorded at normal speed.", "Recorder", "Icon! 4096")
        return
    }
    if recSens != "" && recSens != "0" && Abs(MoveFactor() - 1) > 0.005 {   ; the old part and the new part must turn the camera alike
        MsgBox("This run was recorded at sensitivity " FmtSens(Integer(recSens)) ", yours is " FmtSens(mySens) ".`n`nSet the same sensitivity in Roblox and here, then fix the spot - else the old part and the new part turn the camera differently.", "Recorder", "Icon! 4096")
        return
    }
    if MsgBox("Step " r " and everything after it will be recorded again.`n`n"
        . (recHud ? "Stand at the spawn. When ENEMIES LEFT shows, the run plays up to step " r ", beeps - then it is your turn. F7 = stop and save."
            : "The run starts playing now, up to step " r ", then it beeps - your turn. F7 = stop and save.")
        . "`n`nThe run as it is now is kept for Undo.", "Fix a spot", "OKCancel Icon? 4096") != "OK"
        return
    if !GameFront()
        return
    fixRow := r
    if recHud && !HudSeen() {
        playArmed := true
        SetTimer(PlayArmTick, 50)
        Say("Fix a spot: waiting for ENEMIES LEFT (F9 = cancel)")
        Refresh()
        return
    }
    FixGo()
}

FixGo() {
    global fixRow
    r := fixRow
    if !r
        return
    if !Play(1, r - 1) {                                      ; stopped (F9 / F10): nothing changes
        fixRow := 0
        Say("Fix a spot cancelled - the run is as it was")
        return
    }
    fixRow := 0
    SpliceStart(r)
}

; the recording goes on after step r - 1: the same clock, so the new steps follow the old ones without a gap or a jump
SpliceStart(r) {
    global rec, shots, held, recStart, steps, recMs, shown, absX, absY, mdx, mdy, mskip, absSeen
    if dir != "" && FileExist(dir "log.txt")
        FileCopy dir "log.txt", dir "log.before_fix_" FormatTime(, "yyyyMMdd_HHmmss") ".txt", 1
    keep := []
    Loop r - 1
        keep.Push(steps[A_Index])
    ; the replay let go of every key / button still held at step r - 1 (the player then had them up): the run says so too,
    ; else the bot would hold such a key for the whole rest of the run
    keys := Map(), btns := Map()
    for st in keep {
        if st.k = "kd"
            keys[st.a] := st.b
        else if st.k = "ku" && keys.Has(st.a)
            keys.Delete(st.a)
        else if st.k ~= "^(l|r|m|x1|x2)d$"
            btns[SubStr(st.k, 1, -1)] := [st.a, st.b]
        else if st.k ~= "^(l|r|m|x1|x2)u$" && btns.Has(SubStr(st.k, 1, -1))
            btns.Delete(SubStr(st.k, 1, -1))
    }
    for code, nm in keys
        keep.Push({w: 0, k: "ku", a: code, b: nm, c: "", s: "", h: 0, t: 0})
    for b, xy in btns
        keep.Push({w: 0, k: b "u", a: xy[1], b: xy[2], c: "", s: "", h: 0, t: 0})
    steps := keep
    t := RunMs()
    Fill()
    DllCall("winmm\timeBeginPeriod", "uint", 1)
    shots := 0, held := Map(), recMs := t, shown := steps.Length, absX := "", absY := "", mdx := 0, mdy := 0, mskip := Map(), absSeen := false
    recStart := NowMs() - t
    rec := true
    SoundBeep 1500, 150
    Say("Your turn - play from here. F7 = stop and save")
    Refresh()
}

; Undo: the newest backup becomes the run; the current run becomes a backup (Undo again = back)
UndoRun() {
    if rec || playing || armed || playArmed || dir = ""
        return
    list := Backups()
    if !list.Length {
        Say("no older run to bring back")
        return
    }
    b := list[1]
    RegExMatch(b, "(\d{4})(\d\d)(\d\d)_(\d\d)(\d\d)", &m)
    when := m ? m[3] "." m[2] " " m[4] ":" m[5] : "?"
    gw.Opt("+OwnDialogs")
    if MsgBox("Bring back the run saved before " when "?`n`nThe run that is here now is kept - Undo again brings it back.", "Undo", "OKCancel Icon? 4096") != "OK"
        return
    ts := FormatTime(, "yyyyMMdd_HHmmss")
    if FileExist(dir "log.txt")
        FileMove dir "log.txt", dir "log.before_undo_" ts ".txt", 1
    FileMove b, dir "log.txt", 1
    try FileSetTime(A_Now, dir "log.txt")                     ; a running bot reads the run again when its time changes
    Load(dir)
    UpdateInfo()
    Say("previous run is back (" steps.Length " steps)")
}

; backups of this slot (log.before_rec_ / _import_ / _fix_ / _undo_), newest first; prune: only the 10 newest stay
Backups(prune := false) {
    list := []
    if dir = "" || !DirExist(dir)
        return list
    Loop Files dir "log.before_*.txt"
        if RegExMatch(A_LoopFileName, "(\d{8}_\d{6})", &m)
            list.Push(m[1] "|" A_LoopFilePath)
    s := ""
    for x in list
        s .= x "`n"
    s := Sort(RTrim(s, "`n"), "R")
    list := []
    for x in StrSplit(s, "`n")
        if x != ""
            list.Push(SubStr(x, InStr(x, "|") + 1))
    if prune
        while list.Length > 10
            try FileRecycle(list.Pop())
            catch
                break
    return list
}

; a short note for this slot (note.txt next to log.txt - the bot never reads it)
SaveNote() {
    if dir = ""
        return
    t := Trim(StrReplace(StrReplace(noteEd.Value, "`n", " "), "`r"))
    try FileDelete dir "note.txt"
    if t != ""
        try FileAppend t, dir "note.txt", "UTF-8"
}
ReadNote() {
    try return dir != "" && FileExist(dir "note.txt") ? Trim(FileRead(dir "note.txt", "UTF-8")) : ""
    return ""
}
NoteText() => Trim(noteEd.Value)

; input safety: keys only go into a live Roblox window in front
GameFront() {
    if !WinExist(GAME) {
        Say("Open Roblox first - nothing is played without the game")
        return false
    }
    WinActivate GAME
    if !WinWaitActive(GAME, , 1) {
        Say("Roblox did not come to the front - click the game once and try again")
        return false
    }
    return true
}

; how often the mouse was used in the run (clicks, wheel, camera turns) - each may play differently
MouseUses() {
    n := 0, prevMm := false
    for st in steps {
        if st.k = "mm" {
            if !prevMm
                n++
            prevMm := true
            continue
        }
        prevMm := false
        if st.k ~= "^(ld|rd|md|x1d|x2d|up|dn)$"
            n++
    }
    return n
}
