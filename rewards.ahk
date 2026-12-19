; rewards.ahk - REWARDS panel (Speed Raid, Dimension, new Raid screen): the gem card and the raid-token card are found by
; their icons (img\card_gem.png / card_gem_2.png / card_token.png, the icon above the number), the white number at the
; card's bottom-left is read by OCR. Own OCR files (OCR3_*), so nothing clashes with the counter OCR or ReadLootNumber.

OCR3_IN  := A_Temp "\adbot031_ocr3.png"
OCR3_OUT := A_Temp "\adbot031_ocr3.txt"
CARD_BOX := [700, 330, 1700, 560]                ; where the cards can be (they move with the card order, up to 5 cards)
tokFromScreen := false                            ; raid tokens of this run were read from the results: the in-fight counter must not be added
dimHandled := false                              ; Dimension results screen already handled (cleared when the route starts)
rwPendingAt := 0                                 ; Dimension: background OCR of the gem number started at this tick
rwXdim := false, rwShot := "", rwCrys := 0, rwGemsX := 0, crPendingAt := 0   ; crPendingAt: Extreme crystal number OCR started (background)
OCR6_IN  := A_Temp "\adbot031_ocr6.png"            ; Extreme crystal number: own files, async
OCR6_OUT := A_Temp "\adbot031_ocr6.txt"                     ; 17.11: the results being read are Extreme (own stats + webhook card with this screenshot)
OCR5_IN  := A_Temp "\adbot031_ocr5.png"            ; results line (Time / Wave / PITY): own files, async, never shared with OCR3
OCR5_OUT := A_Temp "\adbot031_ocr5.txt"
RESULT_BOX := [840, 530, 540, 170]
rlPendingAt := 0                                 ; results line OCR started at this tick (0 = none pending)
rlKind := ""                                     ; "infinity" / "dimension"

; *60: the card background shows through the icon a little (7.11: the old *40 never matched the gem card, gems stayed 0 all day)
CardFind(name, &x, &y) => FindImg(name, &x, &y, CARD_BOX[1], CARD_BOX[2], CARD_BOX[3], CARD_BOX[4], "*60 *TransFF00FF")

; number area: 64x34 at the card's bottom-left, from the icon template position
CardRegion(x, y) => [x - 30, y + 56, 96, 34]       ; 08.12: 96 wide - Christmas raid numbers have 3 digits (133 tokens, 686 snowflakes)

CardParse(txt) {
    if RegExMatch(txt, "\d[\d,]*", &m) && (n := Integer(StrReplace(m[0], ","))) > 0 && n < 1000000
        return n
    return 0
}

CardNumber(x, y) {
    b := CardRegion(x, y)
    if SaveRegion(OCR3_IN, b[1], b[2], b[3], b[4]) != 0
        return 0
    for opts in ["-White", "-White -Thresh 175"] {
        OcrCall(OCR3_IN, OCR3_OUT, opts)
        txt := ""
        try txt := FileRead(OCR3_OUT, "UTF-8")
        try FileDelete OCR3_OUT
        if (n := CardParse(txt))
            return n
    }
    return 0
}

; kind: "raid" / "speed". true = the panel was there (read or not), false = no gem card on the screen
RewardCards(kind) {
    global runTokens, tokFromScreen, raidCountAt, runEndAt
    ; Group Finder raids start by themselves (no PARTY screen, no Start press), so the raid was never counted: count it here
    ; 08.12: the Christmas 2026 raid gives no gems: tokens + snowflakes (+ accessory / card) - any of these cards = the panel is up
    seen := CardFind(kind = "raid" ? "raid_gem_icon.png" : "card_gem.png", &cx, &cy)
        || kind = "raid" && (CardFind("raid_token_icon.png", &cx, &cy) || CardFind("raid_snow_icon.png", &cx, &cy))
    if kind = "raid" && seen && A_TickCount - raidCountAt > 20 * 60000
        Stat("raids")
    if kind = "raid" && seen
        raidCountAt := A_TickCount
    ; raid results (4.11): other icons than Speed - raid_*_icon.png match exactly, card_* do not; they sit 7,10 px left/up of card_*
    gemT := kind = "raid" ? "raid_gem_icon.png" : "card_gem.png", tokT := kind = "raid" ? "raid_token_icon.png" : "card_token.png"
    dx := kind = "raid" ? 7 : 0, dy := kind = "raid" ? 10 : 0
    if !seen
        return false
    SetStatus("results: reading rewards")
    runEndAt := A_TickCount                               ; 06.12: the run is over - the AUTO button in the lobby is trusted only 15 s
    ParkMouse()
    Sleep 1200                                           ; the cards are drawn one by one
    gems := 0, tokens := 0, snow := 0
    Loop 3 {
        if A_Index > 1
            Sleep 800
        if !gems && CardFind(gemT, &gx, &gy)
            gems := CardNumber(gx + dx, gy + dy)
        if !tokens && CardFind(tokT, &tx, &ty)
            tokens := CardNumber(tx + dx, ty + dy)
        if kind = "raid" && !snow && CardFind("raid_snow_icon.png", &sx, &sy)      ; template cut like raid_token_icon (same offsets)
            snow := CardNumber(sx + dx, sy + dy)
        ; 08.12: "no snow card" ended the loop before the snowflake card was drawn (cards come one by one) - SNOW stayed 0.
        ; A raid now waits for the snow number up to the last try
        if (gems || kind = "raid" && !CardFind(gemT, &gx, &gy)) && tokens && (snow || kind != "raid" || A_Index >= 3)
            break
    }
    title := kind = "speed" ? "Speed Raid" : RaidTitle()
    pre := kind = "speed" ? "speed" : "raid"
    if gems
        Stat(pre "Gems", gems)
    if tokens {
        Stat(pre "Tokens", tokens)
        if kind = "raid"
            runTokens := 0, tokFromScreen := true         ; counted from the screen, the in-fight counter is not added
    }
    if snow
        Stat("snow", snow)
    Log(title ": gems " (gems ? gems : "?") ", tokens " (tokens ? tokens : "?") (snow ? ", snowflakes " snow : "")
        . (gems && tokens ? "" : " (a card or number was not found - see the shot)"))
    if kind = "raid"

    return true
}

; Dimension results: the number area is saved first, the OCR runs in the background (RETRY must not wait for it)
DimCardsStart() {
    global rwPendingAt, rwXdim, rwShot, rwCrys, rwGemsX, crPendingAt
    rwXdim := DimKind() = "xdim", rwShot := "", rwCrys := 0, rwGemsX := 0

    ; 17.11 (shot 10:54): Extreme gives red crystals (card with the number at its bottom-left), not gems. The number area is saved
    ; now, the OCR runs in the background like the Dimension gems (the old read here waited for the OCR and held RETRY up)
    if rwXdim {
        crPendingAt := 0
        Loop 5 {                                         ; the card may still be drawn: up to 0.4 s
            if CardFind("card_xdim.png", &cx, &cy) {
                try FileDelete OCR6_OUT
                if SaveRegion(OCR6_IN, cx - 37, cy + 62, 64, 34) = 0
                    OcrCall(OCR6_IN, OCR6_OUT, "-White", false), crPendingAt := A_TickCount
                break
            }
            if A_Index < 5
                Sleep 100
        }
        if !crPendingAt {
            Log("  Extreme: crystal card not found on the results")
            WebhookXdimWin(rwShot)
        }
    }
    found := false
    Loop rwXdim ? 1 : 10 {                               ; the cards may still be drawn: up to 1 s (Extreme: one look - gems are rare there)
        ; 9.11: since 6.11 the gem icon on the Dimension results looks different (the old card_gem.png never matched there): own template first
        if found := CardFind("card_gem_dim.png", &gx, &gy) || CardFind("card_gem.png", &gx, &gy)
            break
        Sleep 100
    }
    if !found {
        if rwXdim {                                      ; Extreme: no gem card is normal (crystals only)
            ResultLineStart("dimension")
            return
        }
        Log("  Dimension: gem card not found on the results")
        static shots := 0
        if ++shots <= 2                                  ; 9.11: gems stayed 0 for days - the shot shows what the results look like now
            Screenshot("dim_cards")
        ResultLineStart("dimension")                     ; time and pity are still worth reading
        return
    }
    b := CardRegion(gx, gy)
    try FileDelete OCR3_OUT
    if SaveRegion(OCR3_IN, b[1], b[2], b[3], b[4]) = 0 {
        OcrCall(OCR3_IN, OCR3_OUT, "-White", false)
        rwPendingAt := A_TickCount
    } else
        Log("  Dimension: could not save the gem number area")
    ResultLineStart("dimension")                         ; queued after the gem number (the OCR server takes requests one at a time, in order)
}

; Results line (Time / Wave / PITY): the area is saved now, OCR runs in the background (OCR server queue, own files OCR5_*),
; ResultLinePoll() picks the answer on later ticks. Nothing here waits.
ResultLineStart(kind) {
    global rlPendingAt, rlKind
    if rlPendingAt && A_TickCount - rlPendingAt < 20000
        return                                           ; the previous read is still on its way
    try FileDelete OCR5_OUT
    if SaveRegion(OCR5_IN, RESULT_BOX[1], RESULT_BOX[2], RESULT_BOX[3], RESULT_BOX[4]) = 0 {
        OcrCall(OCR5_IN, OCR5_OUT, "-Scale 2", false)
        rlPendingAt := A_TickCount, rlKind := kind
    } else
        Log("  result line (" kind "): could not save the area")
}

ResultLinePoll() {
    global rlPendingAt, rlKind
    if !rlPendingAt
        return
    if FileExist(OCR5_OUT) {
        txt := ""
        try txt := FileRead(OCR5_OUT, "UTF-8")
        try FileDelete OCR5_OUT
        kind := rlKind, rlPendingAt := 0
        tm := RegExMatch(txt, "i)Ti\s*me:?\s*(\d+)[:.](\d\d)", &mt) ? Format("{:02}:{}", mt[1], mt[2]) : ""
        if kind = "infinity" {
            if RegExMatch(txt, "i)Wave:?\s*(\d+)", &mw)
                Log("Infinity results: time " (tm != "" ? tm : "?") ", wave " mw[1])
        } else {
            pity := RegExMatch(txt, "i)PITY\s*(\d+)\s*/\s*(\d+)", &mp) ? mp[1] "/" mp[2] : ""
            if tm = "" && pity = ""
                Log("  result line (Dimension): no time or pity read")
            else {
                Log("Dimension run: time " (tm != "" ? tm : "?") (pity != "" ? ", pity " pity : ""))
                if pity != "" && Integer(mp[1]) >= 48
                    Log("  accessory pity near: " pity)
                ; 20.11 (user): an accessory drop resets ACCESSORY PITY - a lower number than the last run = one accessory
                ; (the card itself looks like the character cards, only the background differs)
                if pity != "" && (dk := DimKind()) != "xdim" {
                    last := IniRead(INI, "state", "pity_" dk, "")
                    if IsInteger(last) && Integer(mp[1]) < Integer(last) && Integer(mp[1]) <= 2 {   ; <= 2: an OCR slip (17 read as 7) is no drop
                        Stat("dimAcc")
                        Log("Dimension: accessory dropped (pity " last " -> " mp[1] ")")
                    }
                    IniWrite mp[1], INI, "state", "pity_" dk
                }
            }
        }
    } else if A_TickCount - rlPendingAt > 20000 {
        Log("  result line OCR: no answer")
        rlPendingAt := 0
    }
}

; Extreme crystal number from the background OCR (a 2nd try with a softer threshold if the first read nothing); then the webhook card
CrystalPoll() {
    global crPendingAt, rwCrys
    static soft := false
    if !crPendingAt
        return
    if FileExist(OCR6_OUT) {
        txt := ""
        try txt := FileRead(OCR6_OUT, "UTF-8")
        try FileDelete OCR6_OUT
        if !(rwCrys := CardParse(txt)) && !soft {
            soft := true
            OcrCall(OCR6_IN, OCR6_OUT, "-White -Thresh 175", false), crPendingAt := A_TickCount
            return
        }
        soft := false, crPendingAt := 0
        if rwCrys {
            Stat("xdimCrys", rwCrys)
            Log("Extreme: crystals " rwCrys)
        } else
            Log("  Extreme: crystal number not read")

    } else if A_TickCount - crPendingAt > 20000 {
        soft := false, crPendingAt := 0
        Log("  Extreme: crystal number OCR gave no answer in 20 s")

    }
}

RewardsPoll() {
    global rwPendingAt, rwGemsX
    ResultLinePoll()                                     ; Time / Wave / PITY line, also in the background
    CrystalPoll()
    if !rwPendingAt
        return
    if FileExist(OCR3_OUT) {
        txt := ""
        try txt := FileRead(OCR3_OUT, "UTF-8")
        try FileDelete OCR3_OUT
        rwPendingAt := 0
        if (n := CardParse(txt)) {
            Stat(rwXdim ? "xdimGems" : "dimGems", n)
            Log((rwXdim ? "Extreme" : "Dimension") ": gems " n)
            if rwXdim
                rwGemsX := n                             ; shown on the Extreme card (posted by CrystalPoll)
        } else
            Log("  Dimension: gems could not be read")
    } else if A_TickCount - rwPendingAt > 20000 {
        Log("  Dimension: gem number OCR gave no answer in 20 s")
        rwPendingAt := 0
    }
}

; 08.12 (user: no webhook shot after the Christmas 2026 raid, tokens not counted): that raid has no RAID RESULTS screen the bot knows.
; When a raid ends and no results were read, the end screen is saved 4 times (1.5 s apart, shots\raid_end_*.jpg - to learn the
; new screen) and the 2nd one goes to the webhook as the raid card (gems / tokens "?").
raidEndShots := 0
RaidEndArm() {
    global raidEndShots
    if lastEntered != "raid"
        return
    raidEndShots := 0
    SetTimer(RaidEndTick, 1500)
}
RaidEndTick() {
    global raidEndShots, raidShotDone
    raidEndShots++
    if infLootDone || lastEntered != "raid" || raidEndShots > 4 {
        SetTimer(RaidEndTick, 0)
        return
    }
    ; 08.12 05:06 (user: "the bot saw a win during the fight"): the Auto button was missed for 3 s at a death - still in the run.
    ; The AUTO button or a real fight (ENEMIES LEFT) in the last 3 s = not the end: stop, and let a later real end arm it again
    if RunButtonSeen() || A_TickCount - realFightAt < 3000 {
        SetTimer(RaidEndTick, 0)
        raidShotDone := false
        static falseLogAt := 0
        if A_TickCount - falseLogAt > 60000
            falseLogAt := A_TickCount, Log("raid: false end (still in the run) - no end screen sent")
        return
    }
    if raidEndShots = 2 {
        Log("raid: no RAID RESULTS screen matched - the end screen goes to the webhook")
        WebhookRaidWin(RaidTitle(), 0, 0)
    } else
        Screenshot("raid_end")
}
