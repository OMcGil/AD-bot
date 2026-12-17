<div align="center">

# AD/BOT

**Farming bot for Anime Dimensions Simulator (Roblox) that keeps going when Roblox itself fails.**

![version](https://img.shields.io/badge/version-0.4.6h-b0449a?style=for-the-badge)
![windows](https://img.shields.io/badge/Windows-10%20%2F%2011-1f1f2e?style=for-the-badge&logo=windows)
![autohotkey](https://img.shields.io/badge/AutoHotkey-v2-1f1f2e?style=for-the-badge&logo=autohotkey)
![screen](https://img.shields.io/badge/screen-1920x1080-1f1f2e?style=for-the-badge)

<a href="https://github.com/Samogub/AD-bot/archive/refs/tags/v0.4.6h.zip"><img src="https://img.shields.io/badge/%E2%AC%87%EF%B8%8F%20DOWNLOAD-AD%20Bot%200.4.6h-2ea043?style=for-the-badge" height="44" alt="Download AD Bot 0.4.6h"></a>

<sub>Use this button, not the green <b>Code → Download ZIP</b>: here the folder is named after the version (<code>AD-bot-0.4.6h</code>), so you always know which build you have.</sub>

<img src="docs/hero.gif" width="640" alt="AD Bot 0.4.0, HUD 2.0">

</div>

> [!WARNING]
> **The browser or Windows Defender may block the download and call it a virus. It is a false alarm.**
> What triggers it is the **Discord webhook** (`webhook.ahk`): the bot can send its reports to your Discord channel, and antivirus programs do not like scripts that send data to the internet. It only sends when you put your own webhook link in **Discord**, and only to that link. Every file is a plain-text `.ahk` script, so you can open it and read what it does.
> To download anyway: in Chrome open **Downloads** and press **Keep**; in Windows Defender open **Protection history** and press **Allow**.

> Roblox disconnects, freezes on a teleport, loops a retry screen or just closes? AD/BOT was made for players for whom this happens **all the time**. It notices the problem, restarts the game, joins again and carries on, so your night run does not end at the first crash.

> [!IMPORTANT]
> **Game update 08.12 changed dashes** (faster, the same distance for every character). Dimension runs recorded before 08.12 can walk off course. Record the run again, or fix only the bad part with **Fix a spot** in the Recorder. Raids, Infinity and rewards are not affected.

## 🆕 New in 0.4.6

- **Frozen window fixed** - on some starts the window took no clicks, could not be moved and the video failed ("Invalid window handle"). It works on every start now.
- **Less CPU** - in a fight the bot no longer looks for the lobby again and again (laptops ran hot, mostly in Dimension).
- **Help page** - write what happened and press **Send a report**: your words, the log and the problem pictures go straight to the AD Help forum on Discord. If it cannot be sent, the bot says why (zip too big, 3 per hour, offline).
- **Solo raid** - Solo and the party wait are greyed out with Group Finder: they only work with Create room.
- Farmed a long time? Look at the sidebar.

## 🔒 New in 0.4.5b (security)

**If you ever posted a report zip (Send_Report) in a public channel, your Discord webhook link was inside it.** Delete that webhook (Discord → channel settings → Integrations → Webhooks → Delete), make a new one and paste it into the bot. Since 0.4.5b the report contains no links at all, and the bot hides the webhook link.

## 🆕 New in 0.4.5a

| | |
|---|---|
| ❄️ **Christmas raid rewards** | Raid Tokens and **Snowflakes** are counted: Stats page, session summary and the webhook card. |
| 🔔 **Raid webhook** | The RAID WON card comes again after the Christmas raids. |
| ✅ **Subscribe check** | Works in more browsers (Yandex and others). Already subscribed? Still press **Open the channel**. |
| 🛠️ **Fixes** | Group Finder no longer stays "queued" after the raids close; the "global variable g" error on closing is gone. |

## 🆕 New in 0.4.5

| | |
|---|---|
| 🎄 **Christmas raids** | **Xmas 26** (Christmas 2026 Raid, two bosses) and **Xmas 21** (Christmas 2021 Raid) are in the raid list, through **Create** or **Group Finder**. The bot presses Auto, then **E R X Z**. They unlock with a 3-part code hidden in the [Christmas Update video](https://youtu.be/9or72ilPE4U). |
| 🎵 **Music button** | Music on / off right in the sidebar, next to Sound - also while the Subscribe card is open. |
| 🪟 **Not always on top** | The bot window goes behind other windows like any app. When it opens a YouTube page, it steps behind the browser. |
| ✅ **Subscribe check** | The Subscribe card opens the channel and sees the Subscribe button change by itself (in your Windows language). Stuck? Ask on Discord for a code. |

## 🆕 New in 0.4.4

- **A simple Recorder** - the Recorder opens in a simple view: checks (Roblox open, sensitivity set), 4 steps, one big button. After a recording: **Test it** (waits for ENEMIES LEFT, like the bot), **Fix a spot** (press F10 where the run goes wrong - the run plays up to there, then you record only the rest) and **Undo** (brings back the previous run). A small strip at the top shows the timer while it records. The old tools are under **Advanced editing**. Old runs play exactly as before.

## 🆕 New in 0.4.3

| | |
|---|---|
| 👹 **Boss Rush** | New mode on its own **Modes > Boss Rush** tab. The bot picks BOSS RUSH, presses Start, walks to the first boss and fights all 3: **1 2 3** while a boss is up, **5 4 X Z E R** in turn when off cooldown, with a pause after each. **Replay** on = RETRY after every run, off = one run, then LEAVE. Own loadout (1 / 2 / 3). Priority: after Raid and Speed Raid, before Infinity / Dimension / Extreme. Characters without dash skills work best. |

## 🆕 New in 0.4.2

| | |
|---|---|
| 🗿 **Combat Giant Raid** | The new limited raid: pick **Combat** in the raid list. |
| 🧹 **Old raids removed** | Infinity Shiro, Saiya Ultra Instinct and Cursed Sage left the game. If you had one picked, the bot switches to Divine. |
| 🔮 **Esper Raid** | The new limited raid: pick **Esper** in the raid list. |
| 🧭 **Dimension through Group Finder** | Dimension page, **Entry: Group Finder** - pick the map, the difficulty (Easy / Hard / Nightmare) and **HC** (Hardcore); the bot joins a group and waits on the queue banner. Halloween is always Nightmare without Hardcore. |
| ⚡ **Stronger raid start with Auto** | Raid and Speed Raid: 2 s after Auto turns on, the bot presses **5** (if your character has it), then **E R X Z** - once per run, nothing else. |
| 📰 **What's new card** | After an update the bot shows what was added, changed, removed or fixed. Close it with the X. |

## 🆕 New in 0.4.1

| | |
|---|---|
| ⬆️ **UPDATE button** | The bot checks GitHub by itself. When a new version is out, a green **UPDATE** button shows up: one click downloads it, keeps your settings and recorded runs, and restarts the bot. (Download 0.4.1 by hand once - from then on the button does it.) |
| ⚡ **Faster Auto** | Auto is pressed about 1 s after a Raid, Speed Raid or Infinity run starts (was up to 15-50 s). The bot also knows the AUTO button by its colours, so a game update cannot hide it again. |
| 🛡️ **Never closes a running raid** | While the AUTO button is on screen the bot does no lobby or menu actions, no Safe mode restart, no Esc - a false "lobby" can no longer close your raid. |
| 🚪 **Speed Raid LEAVE** | After a Speed Raid the bot presses LEAVE right after the rewards are read, instead of waiting ~15 s for the teleport. |
| ⏱️ **Wait after REPLAY** | Dimension page: set how many seconds Halloween, Death and other recorded Dimensions wait after REPLAY (was a fixed 15 s). |
| 🎛️ **Recorder 2.0 fixed** | No lost or stuck keys, camera turns recorded over RDP, no camera drift up on clicks, exact 1 ms timing, middle and side mouse buttons, your Windows mouse settings used for the replay. Record your runs again for the best result. |
| 🔑 **Roblox Sign In page** | If the Roblox app logs itself out, the bot starts the game through your browser instead of waiting on the Sign In page. |
| 📊 **Bot counter + stats** | While the bot farms, it sends its random id once an hour, and on Stop its farm counters (runs, raids, gems, tokens...) to the author's private stats page. No name, no account; no IP is stored. |

## ✨ New in 0.4.0

| | |
|---|---|
| 🎨 **HUD 2.0** | A new full window: Home, Modes, Connect, Stats, Settings and Setup pages, a plan of what the bot does next, animations, click sounds and 9 themes. The compact window is still there. |
| 🛡️ **Safe mode** | When the same mode keeps failing, the bot restarts the game, and after the 3rd problem in 2 hours it pauses that mode for a while and farms something else. |
| 🔁 **Auto rejoin** | A frozen game (Not Responding, or the same picture for 3 minutes) is restarted, and a watchdog starts the bot again if it hangs. Your private server link is used after every restart. |
| 🎛️ **Recorder 2.0** | A new, simpler recorder that records every move and plays it back. |
| 📦 **Share runs** | Export your run to one `.adrun` file and Import a friend's run in the Recorder. |
| 🔥 **Extreme knows today's map** | The bot knows which Extreme map is open today and plays your own run for that map. |
| 💬 **Discord reports** | Put your webhook link in **Discord**: the bot posts what it did (raids, gems, problems), so you can watch it from your phone. |
| ⚔️ **Create room is back** | Raids can use your own room again, besides Group Finder. |
| ⏱️ **Raid start minute** | Your time zone is not a full hour away? Set the minute the raid opens (Modes > Raid, xx:00 by default). |

<div align="center">
<img src="docs/home.png" width="430" alt="HUD 2.0 Home page, dark">
<img src="docs/home_light.png" width="430" alt="HUD 2.0 Home page, light">
<br><sub>HUD 2.0: the Home page in the dark and the light theme</sub>
</div>

<details>
<summary><b>New in 0.3.5</b></summary>

| | |
|---|---|
| 🔥 **Extreme Dimension** | Enters from the lobby, picks Easy / Normal / Nightmare / Extreme, presses Start, waits **Wait after Start** (15 s, also after Replay) and plays your recording from `dimension\extreme`. **It ships empty: record your own run.** While it is on, the normal Dimension is off. Uses loadout 2. |
| 🎃 **Halloween and Death Dimension** | New choices next to Giant. **No runs are included** - record your own with the Recorder. |
| 🗿 **Giant Dimension slots** | All 5 slots are yours (`dimension\giant`, `giant2`-`giant5`). An empty slot plays the built-in run; UPDATE never writes into a slot. |
| ⚔️ **Raid picker and Group Finder** | Pick the raid from a list. The bot joins it through Group Finder and waits in the queue. |
| ⏱️ **LEAVE AT** | In System: the minute and second of the hour when the bot leaves for the raid. |
| 🩺 **Better Setup check** | Checks that Roblox runs first, then really looks for the PLAY button, reads the scale of the monitor the game is on, warns about a self-hiding taskbar. After **Stop**, a yellow plate tells what went wrong and how to fix it. |
| 🌗 **Light theme** | Sun / moon switch at the top of the compact window. |

</details>

> **Loadouts:** keep the original names in the Bag - **Loadout 1** (raid), **Loadout 2** (Infinity, Dimension, Extreme), **Loadout 3** (Speed Raid). Do not rename them: the bot finds them by name.

<details>
<summary><b>New in 0.3.1</b></summary>

| | |
|---|---|
| 🪟 **New compact interface** | A small window with all settings in fold-out groups. Opens by default after the first Setup check. |
| 🖥️ **Classic interface, improved** | Still here: **FULL UI** in the System group or **CHARACTER & STATS**. |
| 🗿 **Giant Dimension** | Plays a recorded run instead of Infinity. Each slot plays your own recording; an empty slot plays the built-in run. |
| 🎛️ **Recorder** | `Edit the run`: Wait +/-100 ms, add key press / key down / key up, edit or delete rows. |
| 🎵 **Music** | Plays in the compact window. Turn it off in System > MUSIC, or add your own `.m4a` to `music`. |
| 🧭 **Smarter lobby check** | Lobby is also found by the **BAG** text when PLAY cannot be read (e.g. under the "Activate Windows" watermark). |
| 🔗 **Private server links** | Old `privateServerLinkCode` links open straight in Roblox; a failed link falls back to the plain game start. |

</details>

## 🩹 Recent fixes

- **0.4.6h (17.12)** - minor interface fixes.
- **0.4.6g (17.12)** - Recorder > Import run now opens Arifureta macros too (.arifmacro or its log.txt) and converts them by itself - the keys carry over, the mouse / camera are left out. Was: "this is not a run file".
- **0.4.6f (17.12)** - Speed Raid: one "no free characters" read put the next Speed Raid off until the weekly reset (96+ h) although free characters were left; the first miss now tries again in 3 h. Help > Send a report now always adds the newest picture of every kind of problem of the last 7 days (shots/last_of_each), so one report is enough.
- **0.4.6e (16.12)** - Giant Dimension: the recorded run did not start after Start when the giants stood in the shade (2560x1440 screens and others) - the bot waited for the giants' colours and fought without the recording. It now starts the run by ENEMIES LEFT, the giants' colours are only the backup.
- **0.4.6d (15.12)** - the bot crashed with "Parameter #1 of DateDiff is invalid" on PCs whose Windows calendar is not Gregorian (for example Hijri); dates now always use the Gregorian day.
- **0.4.6c (14.12)** - System 0//Terminal update.
- **0.4.6a (14.12)** - "Screen not recognized" in the lobby and the raid world when Windows is not activated: the "Activate Windows" text lies over PLAY and the bot did not see the button; it now also matches the top half of the letters.
- **0.4.6 fix (14.12)** - Help > Send a report always sends the log and screenshots (no checkbox) and asks for your Discord name, so the author can answer you.
- **0.4.6 fix (13.12, evening)** - the hidden terminal keeps your key for the next program even if you skip COPY, and says where it is asked for.
- **0.4.6 fix (13.12)** - Roblox opened after pressing Check: the Setup check runs again by itself and sets the game window (it kept "Roblox is not running" and the window stayed half screen).
- **0.4.6 (13.12)** - the window no longer freezes on some starts (no clicks / drag, video "Invalid window handle"); much less CPU in fights (the lobby check ran on every step); new Help page sends reports straight to AD Help and says why when one was not sent; Solo / party wait greyed out with Group Finder.
- **0.4.5e (12.12)** - Subscribe card: "subscribed but not seen" in Chrome - the bold "Subscribed" button was not read; the page is now read at double size.
- **0.4.5d (12.12)** - Dimension: when the game opens the Create window of another Dimension (e.g. Christmas), the bot presses Back and picks the chosen one. Subscribe card: "subscribed but not seen" in Opera GX and similar browsers - the bot read its own card ("subscribe to Samogub") over the channel page.
- **0.4.5c (12.12)** - the Subscribe card checks the channel page from the start (also when the channel is opened in your own browser); Send_Report always includes the Subscribe / Setup check pictures; after PLAY the bot opens the DIMENSION card again instead of hanging at "looking for Infinite Mode in the list" (the 11.12 build took the modes menu for the Create tab).
- **0.4.5b fix (11.12)** - Infinity and raids no longer stop at "screen not recognised" on the Join / Create window (on some PCs the Create tab was missed by a few pixels).
- **0.4.5b fix (08.12)** - Dimension RETRY is found again when Roblox is not full screen (the bot restarted Roblox after every win); Christmas raid snowflakes are counted (the SNOW tile stayed 0); the bot no longer gets stuck on the Infinite Mode window (it took it for a fight).
- **0.4.5b (08.12)** - security: the report zip no longer contains the webhook link (or any link); the webhook window hides the link and stays out of the Test screenshot.
- **0.4.5a (08.12)** - Christmas raid rewards (Raid Tokens + Snowflakes) in Stats, summary and webhook; snowflake count fixed; the raid webhook card is back; subscribe check in more browsers; Group Finder stale-queue fix; closing error fixed.
- **0.4.5 (08.12)** - Christmas raids Xmas 26 / Xmas 21 (unlock with the code from the Christmas Update video), Music button in the sidebar, the window is no longer always on top, the Subscribe card checks the channel page by itself, the Home video plays the update video.
- **0.4.4a (06.12)** - community stats: the author's private stats page counts the runs, raids and gems all bots farm together. Your bot adds its run and loot counts when you press Stop (nothing personal).
- **0.4.4 (06.12)** - after a game restart through the browser, the browser is minimised so the bot reaches the game (it stayed behind it); "Restart if no RETRY" counts from the end of the recorded run, so long Dimension runs are not cut; the Dimension card shows the cooldown of the old run.
- **Never stuck (06.12)** - one safeguard for any stuck case: 25 min without a fight (ENEMIES LEFT) or a finished run, while the bot is not waiting on purpose for the hourly raid, means stuck - a picture and a Roblox restart.
- **Lobby wait after a raid (06.12, player)** - the pink raid-world floor read as the AUTO button colours, so the bot waited 2 min in the lobby before going on. With PLAY on screen the AUTO colours alone are trusted only 15 s now.
- **Boss Rush restart, Speed Raid lobby (06.12, player)** - the loading screen after a Boss Rush RETRY looked like the modes menu; three of them made Safe mode restart Roblox in the middle of Boss Rush. Now a Boss Rush fight in the last 30 s means "the next run is loading". After Speed Raid / raid results the AUTO look-alike in the lobby is trusted only 15 s (the bot sat there ~75 s).
- **Stuck after a raid (05.12, player)** - after a raid the game showed the Reconnect window (or a blurred screen) with the AUTO button still visible, and the bot waited for hours on "death: waiting for respawn". Now the Reconnect window is checked every 30 s in every state (the bot's own window is hidden for that read), a "death" over 3 min restarts Roblox, PLAY together with AUTO for 2 min counts as the lobby, and the freeze watch ignores the bot's own window.
- **Boss Rush left the fight (04.12, player)** - a white flash of the boss attack looked like PLAY and the modes menu, so the bot "left" the fight, paused Boss Rush for 10 min and pressed LEAVE instead of RETRY. Now the boss HP bar on screen means a fight; the results are not read while the fight HUD is up, and a skill that does not fire is skipped after 1.2 s (was 2.5 s).
- **Setup check, taskbar (04.12)** - one rule now: the Windows 11 taskbar over the empty bottom edge (up to 10 px) and auto-hide are both fine. The check screenshot no longer shows the bot's own windows.
- **Send Report (04.12)** - up to 30 problem screenshots and 5 old daily logs; a zip over 19 MB drops the oldest pictures.
- **Red floors, Curse / Death Dimension (03.12, players)** - the colour check of ENEMIES LEFT also counted the red floor around the sign, so on Curse and Death the bot often did not see the enemies and the recorded run never started. It now looks only inside the dark diamond.
- **Recorder (03.12)** - after the game update the Recorder did not start by ENEMIES LEFT; it now uses the same colour check as the bot.
- **Send Report (03.12)** - raid win / Discord card pictures no longer push the problem screenshots out of the report.
- **Enemies not seen (03.12, players)** - after a game update on 03.12 the bot no longer recognised the ENEMIES LEFT sign, so Curse Dimension, Infinity and other modes stood still. It now also finds the sign by its colours (red letters on the dark diamond).
- **Raid list (02.12)** - Shinobi Beast Raid added. Halloween Raid, Tengu Raid and Halloween Dimension are hidden (they left the game); if one was picked, the bot uses Divine / Giant.
- **Running from inside the ZIP (28.11, players)** - started straight from the archive, the bot ran a temporary copy, so settings, logs and updates got lost. Now the Setup check shows a red line and Start is blocked until the archive is extracted.
- **Recording step count (26.11, players)** - the Dimension page said 125 steps while the Recorder listed 79 for the same run. It now counts the steps the same way as the Recorder.
- **Dimension Nightmare on Sword, Fate and other maps (25.11, players)** - on maps with only Easy and Nightmare the bot clicked the empty 3rd row of the difficulty list, so Nightmare was never set and the run did not start. It now tries row 3, 2 and 1 and checks that Nightmare is picked.
- **Quest rewards no longer stuck (24.11, players)** - the last Complete button was cut off by the bottom of the quest list and the click missed it; the bot now scrolls it up first.
- **No more "raid" in the lobby (24.11)** - a bright skin standing over the AUTO button spot was taken for a running raid and the bot waited for ever. The AUTO colours now count only during a real fight.
- **Giant detection switch removed (24.11)** - Giant starts like the other maps: ENEMIES LEFT, then **Start after ENEMIES LEFT**.
- **Giant starts like Extreme (22.11)** - with Giant detection off the bot no longer waits a fixed time after REPLAY: it waits for ENEMIES LEFT, then **Start after ENEMIES LEFT** seconds (Dimension page, default 3 s). "Wait after REPLAY" is gone.
- **Extreme Dimension card found on more screens (22.11, players)** - on some PCs the game text EXTREME was read as "EXTQEME", so the bot never opened the card and restarted Roblox again and again. Small misreads like that are accepted now.
- **Restart if no RETRY setting (22.11, players)** - long Dimension runs (Death) were cut by a Roblox restart 2 min after the start. Dimension page: set how many minutes the bot waits for the results before it restarts Roblox (default 2, 0 = off).
- **Shift Lock in the Recorder (22.11)** - tick **Shift Lock** in the Recorder to record every mouse move and the Shift key. Start the replay with Shift Lock in the same state as when you recorded.
- **Start delay removed (22.11)** - it did the same as the wait settings below it on the Dimension page.
- **Session card in the webhook, accessories counted (21.11)** - on Stop the webhook post now has a picture of the Session card next to the run summary. Dimension accessories (Giant, ...) are counted when ACCESSORY PITY drops back to 0, shown in the Session card, the run summary and the stats.
- **Extreme Dimension card read again (21.11, players)** - with a new event card on top of the modes menu the bot sometimes did not read the EXTREME DIMENSION card and stood in the menu; it now looks 3 times and logs what it saw.

- **Recording speed is saved (19.11, players)** - set **Speed %** in the Recorder (e.g. 92) and press Save: the speed is kept in the run file and the bot plays the run at that speed too.
- **Dimension card click higher (19.11, players)** - the bot clicks near the top of the DIMENSION card, so an open chat no longer covers it.
- **Fewer restarts, no missed raids (18.11)** - Giant no longer restarts Roblox every few runs ("RETRY / LEAVE does not work"); a stuck Extreme run restarts 3 min after the recording, not 10; no skills on the Extreme results; the raid is no longer missed when the Dimension window was open at raid time; no new Infinity in the last 3 min before the raid; anti-AFK with the game's Auto (Error 278) and a faster disconnect check; safer Auto presses by colour; the HUD and webhook wait while a recording plays; correct Dimension run counts; the webhook logs failed posts; the auto-start no longer stops with an error window.

- **No skills at the start of an Extreme run (17.11, players)** - started (F1) inside a run, the bot first looks at the AUTO button: with it, it is a raid; without it, a Dimension - the recorded run plays from its start, also at raid time (then LEAVE on the results and the raid). In Extreme, skills come only after the recorded run, never before it.
- **Extreme and Dimension runs start reliably (17.11, players)** - Extreme and the simple Dimensions (Halloween, Death, ...) now start the recorded run when **ENEMIES LEFT** shows (+2 s, set on the Extreme / Dimension page), not after a fixed timer. Press F1 right after REPLAY and the run plays from the beginning - no more random skills. The Recorder starts by itself at ENEMIES LEFT, skips Shift (Shift Lock) and records mouse moves only with the right button held. Tip: record with the keyboard only for a stable run.
- **Extreme stats and crystals (17.11)** - Extreme is counted on its own (Home, Stats, session summary) and its red crystals are read from the results; with **Raid wins** on, the webhook posts an **EXTREME WON** card. Optional: **Use Loadout 3** for Extreme while Speed Raid is off.
- **Quest rewards (17.11)** - turn on **Quest rewards** (Modes > General): in the lobby the bot takes finished Daily / Weekly quests (red ! on QUEST). Off by default.
- **Smaller fixes (17.11)** - held skills in a recorded run are pressed until they fire; the DIMENSION card is clicked higher (chat no longer covers it); restart messages name the right mode; a switch that turns another mode off now shows a "!" on that tab.
- **Raid win card in Discord (16.11, players)** - turn on **Raid wins** on the Connect page: after every raid win the webhook posts a card with gems, tokens, fight time, session totals and the rewards screenshot. Off by default; with it on, **Send test** shows a sample card.
- **New Helper tab: Skill buffer (15.11)** - for playing by hand: turn on **Skill buffer** on the new **Helper** page, stop the bot (F2) and hold skill keys in Roblox. Each held skill is pressed again and again until you let go, so it fires the moment its cooldown ends. Several keys at once work; click a key on the page to leave it out.
- **Giant Dimension slot 1 has a run again (15.11)** - a new download comes with the author's Giant run in slot 1 (`dimension\giant\log.txt`, keyboard only). UPDATE puts it only into an empty slot 1 and never over your own recording.
- **Raid started by hand now gets Auto (15.11, players)** - a raid started by hand from the lobby right after a Dimension was taken for the Dimension: skills were pressed and Auto never. The bot now treats a fight after the lobby as the current goal.
- **New raid: Tengu Raid (14.11, players)** - pick **Tengu** in the raid list; the bot finds it by name in Create and in Group Finder.
- **Extreme Dimension no longer cancelled (14.11, players)** - a PLAY-like picture seen right after Start cancelled the run, so only the skills were pressed. Extreme now always waits and plays the run.
- **Infinity: Reset to Assist 1 (14.11, players)** - new optional switch on the Infinity page: once at the start of each run the bot presses Esc-R-Enter, so Assist 1 comes out (one character can be both main and assist). Off by default.
- **Giant detection switch (14.11, players)** - Dimension page: **Giant detection** on = Giant waits for the giants on screen after RETRY (as before); off = the run starts **Wait after REPLAY** seconds after RETRY, with no extra waits. The wait row is greyed out while detection is on.
- **Raid: failed teleport (14.11, players)** - when the game answers "Failed to teleport. Exit the teleporter and try again" the modes window stayed open and the bot took the PLAY button behind it for the lobby. Now it closes the window after 6 s and tries again.
- **Auto in a raid starts faster (14.11, players)** - a quick watcher presses AUTO about half a second after the button shows, instead of waiting for the next bot step (1-2 s).
- **LEAVE not pressed (14.11)** - after Speed Raid (and sometimes Infinity) the LEAVE picture did not match, so the bot waited ~15 s for the teleport. A new LEAVE picture made from two real results screens fixes it.
- **Wait after REPLAY (14.11, players)** - new setting on the Dimension page (1-60 s, was a fixed 15 s): how long Halloween, Death and other recorded Dimensions wait after REPLAY before the run starts. Extreme keeps its own **Wait after Start**.
- **Update loading screen (14.11, players)** - UPDATE now shows an animated loading screen (Download, Unpack, Install, Restart) and the bot is locked until it is done: no clicks, no F1-F3, no closing. Updates are also much faster (a few seconds) and never stop on a song that is playing. It shows from the next update on.
- **UPDATE in the bar over the game (14.11, players)** - while the bot farms, the small bar over the game shows a green **UPDATE ready · F2** when a new version is out: stop with F2 and press **UPDATE** in the window.
- **New sounds, full window first (14.11, players)** - calmer, quieter button sounds; a new download opens the full window after Setup instead of the compact one.
- **Version in the folder name (14.11, players)** - the Download link at the top gives a folder named `AD-bot-0.4.1`.
- **No author runs in the download (14.11)** - the bot no longer ships the author's Giant Dimension runs (Slot 1 and Slot 3), so UPDATE can never put them into your empty slots. Your own recordings are never touched. Giant without a recording uses the built-in route.
- **Bot counter (14.11)** - the bot sends a random id once an hour while it farms, so the author can see how many bots run. Since 0.4.4a it also sends its farm counters (numbers only) for the author's private stats page.
- **Raid closed by the bot (14.11)** - after a game update the AUTO button pictures stopped matching, a false lobby sent the bot to the Bag and Safe mode closed the game in the middle of the raid. New pictures, a colour check of the AUTO button and guards on every lobby / menu / restart action fix it.
- **Auto pressed late** - the raid start countdown was taken for a death screen, and the colour check waited 8 s. Auto is now pressed about 1 s into the run.

- **Recorder 2.0 rebuilt for exact replays** - no more stuck keys or missing presses (quick taps, keys from macro software), camera turns recorded over RDP / virtual machines / Parsec / tablets, the camera no longer drifts up on clicks with shift-lock, the replay uses the recording PC's Windows mouse settings (put back after), 1 ms timing, clicks no longer 0.1 s late, middle and side mouse buttons recorded, sensitivity field works like in Roblox (3 = 3.00). Record your runs again for the best result.
- **Restart stuck on the Roblox Sign In page** - the Roblox app keeps logging itself out, so after a restart the game stayed on Sign In. The bot now sees that page and starts the game through your browser instead. Stay signed in at roblox.com in your default browser and tick "Always allow" on the "Open Roblox?" prompt once.
- **Recorder 2.0 lost actions** - keys stopped being recorded after about 30 s, clicks with Shift/Ctrl/Alt were missed and keys could stay held. All fixed; the camera no longer jumps when a mouse button is released during replay.
- **Loadout not changed ("Loudoutl")** - the text recognition sometimes glued the 1 to the word, so the bot did not see Loadout 1 and never switched. It now reads that as 1 too.
- **Raid cut by a restart** - if the game was restarted in the middle of a raid, the bot thought the raid was done for that hour. Now it joins the raid again.
- **Raid seen as the lobby** - in the middle of a raid the bot sometimes saw PLAY or the mode cards, left for Dimension and the game was closed. The AUTO button now tells it that it is still in a run.
- **Raids not counted** - raids joined through Group Finder never showed up in "raids" (stats, session summary). Now every raid is counted once at the end of the fight, and the raid rewards are read from the REWARDS cards first.
- **Dimension not found in the list** - on a slow PC the list did not scroll in time and the bot gave up after one look. Now it reads the list a few more times before deciding the name is not there.
- **AUTO in raids** - AUTO is found by its colours when the pictures do not match, and the click is taken by the game again.
- **Run after RETRY** - after RETRY the bot waits until the character can walk before playing the recorded run.
- **Loadout switch** - waits longer and tries again if the Bag did not open.
- **Reports** - Setup check saves a screenshot, and Send report adds the screenshots of a failed loadout or a missing AUTO button.
- **Stuck after RETRY** - sometimes after RETRY the game froze on the results with only LEAVE and the bot just waited. Now after 20 s of an unknown screen the bot looks at the results again, presses LEAVE, and restarts the game if that does not help.
- **Stuck in the PLAY menu** - if the bot did not recognise the Dimension card in the PLAY menu, it waited there for minutes. Now after 30 s it closes the menu and looks again.
- **Stuck on Dimension results** - sometimes the game shows the results with only LEAVE and "Teleporting in 0", and never teleports. The bot waited there up to 10 min. Now it presses LEAVE by itself, and if the screen is still there 25 s later, it restarts the game.
- **Dimension gems** - the Dimension results screen changed and gems always showed 0. The bot now finds the gem card again and counts the gems.
- **No recorded run** - Halloween, Death and Extreme Dimension ship without a run. The bot no longer enters them (it used to get stuck inside): it tells you, skips the Dimension and goes on with the other modes. Record your run in the Recorder first.
- **Restart, PLAY not found** - if the PLAY button looks different (another font or style) and the screen is not recognised after a game restart, the bot presses PLAY at its usual place by itself. Setup check shows a yellow note when PLAY looks different.
- **Smaller report** - Send report now makes a 1-2 MB zip (it was 20+ MB and did not fit into Discord): screenshots are small JPEGs, only 10 are included, and your private server link is left out. The bot also saves screenshots only when something goes wrong.
- **Dimension start** - the bot now waits 2 s after it sees the first enemies, before it plays the run. Fixes the character that used skills but did not walk right after joining. Change it in `raid.ini` > `[raid]` > `dimWait=` (ms, 0 = start at once).
- **Recorder, + Wait row** - the Wait window opened behind the Recorder (it stays on top), so the button seemed to do nothing. It now opens on top; with no row selected the wait goes to the end.
- **OCR help** - when text recognition fails, Setup check now also shows the Windows command that installs the English OCR (the Language & region page often does not offer it).
- **Leaving Infinity** - the bot now looks for the results screen every 0.8 s instead of 2.5 s (also after a death), so it presses LEAVE before the game's own AUTO RETRY does.
- **Setup check needs Roblox open** - Continue stays locked until Roblox is running, so the full check (window size, keyboard layout) really runs.
- **Setup check** - now shows a yellow warning when the screen is not 1920x1080 or the Windows scale is not 100% (the bot is tuned for those; other values may work but are not tested).
- **Stuck in the lobby ("loadout first ... closing the menu")** - on a bright lobby or map the bot could mistake the screen for the open modes menu, close it again and again, and never open the Bag. The looser button match from the last update is removed (it caused this), and the loadout is now set right after the menu is closed. If the buttons are not found on your PC, set the Windows scale to 100%.
- **Loadout never changes (button reads "Loudout")** - in the game's Bag the loadout button is spelled "Loudout 3" (a typo in the game). The bot looked for "Loadout", never recognised the button, tried three times and stayed on loadout 1 for every mode. It now reads both spellings.
- **Setup check, hidden taskbar** - a taskbar that hides itself is now a yellow warning on its own row (before it was green, and the text sat under the display scale). The scale row only talks about the scale.
- **Gems not counted** - after a game update the gem and token card pictures no longer matched, so Dimension and Speed Raid gems stayed at 0. New pictures and a looser match.
- **Restart through the browser** - after closing Roblox the bot now presses the big blue **Play** button on the game page first (the Roblox app stayed signed out when started without the browser and showed its sign-in page forever). **Join** on the Servers tab and `roblox://` are the backups.
- **Loadout switch** - the modes menu could stay open after leaving a Dimension and cover the BAG button, so the loadout was never changed. The bot now closes the menu before retrying.
- **Dimension, Method 2** - your own recording now saves to its own folder `dimension\giant2`, so it no longer replaces the Method 1 run.
- **Start-up error** - fixed "uiLog has not been assigned" when the bot logs or closes during start-up.

## 🛠️ When Roblox breaks

- **Disconnected / Error 279** - closes Roblox and joins again.
- **Roblox crashed or closed** - starts the game again.
- **Stuck on "Teleporting"** - presses LEAVE, restarts the game if that does not help.
- **Infinity Auto Retry loop** - presses LEAVE on the results screen.
- **Unknown screen or stuck menu** - Esc, then closing windows, then a game restart.
- **Wrong window size, fullscreen or keyboard layout** - fixed before the start.
- **Every restart** saves a screenshot and a log line with the reason.

## ⚔️ What it farms

- **Raid** - every hour, with the game's **Auto** button; gems and tokens are read from the results. Christmas raids **Xmas 26** / **Xmas 21** too (unlock with the code from the Christmas Update video).
- **Speed Raid** - every 30 minutes with the next unused character.
- **Boss Rush** - 3 bosses per run, with RETRY or one run (switch on its tab).
- **Infinity**, **Dimension** (Giant has a run built in; record your own for the other maps) or **Extreme Dimension** - between raids.
- A short summary (raids, gems, tokens, runs, restarts) is written to the log when you stop the bot.

## 📋 What you need

- Windows 10 / 11 and [AutoHotkey v2](https://www.autohotkey.com/)
- Screen **1920x1080**, Windows scale **100%**, taskbar at the bottom
- Roblox desktop app in a normal window (not F11). The bot sets the window size itself.
- Roblox language **English**, English OCR language pack in Windows
- Screen lock and screensaver off
- Optional: lowest graphics; loadout 1 = raid, 2 = Infinity / Dimension, 3 = Speed Raid (keep the original loadout names)

**Smaller monitor (1366x768, 1600x900, 1280x720...)? You can still run at 1920x1080:**
- **NVIDIA:** NVIDIA Control Panel → *Manage 3D settings* → *DSR - Factors* → tick 1.78x (or 2.25x), then set Windows resolution to 1920x1080.
- **AMD:** AMD Software → *Settings* → *Display* → *Virtual Super Resolution* → On, then pick 1920x1080 in Windows.
- **Intel / no such option:** use RDP (the RDP Wrapper pack from our Discord) - the RDP session can be 1920x1080 on any monitor, and the bot farms there in the background.

## 🚀 How to start

1. **[Download AD Bot 0.4.6h](https://github.com/Samogub/AD-bot/archive/refs/tags/v0.4.6h.zip)** and unpack it (folder `AD-bot-0.4.6h`). Later versions come with the **UPDATE** button.
2. Open Roblox, join the game and wait in the lobby.
3. Run `RaidBot.ahk`. Press **Check now**, fix what it shows, then **Continue** - the main window opens (the small compact window is in **Settings**).
4. Pick the raid and modes.
5. **F1** start · **F2** stop · **F3** reload.

<details>
<summary><b>Private server</b></summary>

After a restart the bot starts the game on a public server. To come back to your private server: bot → **Connect** → **Private server** → **Edit**, paste your link.
</details>

## ⚠️ Good to know

- Tested on one setup (1920x1080, one account). Other settings can break image matching.
- The bot uses your mouse and keyboard, so you cannot use the PC while it runs.
- A disconnect is noticed after about 1.5 minutes.
- While it farms, the bot sends a random id (`botId` in raid.ini) once an hour to count running bots, and its farm counters from raid.ini [stats] (runs, raids, gems, tokens...) on Stop and with that ping, for the author's private stats page. No name, no account; no IP is stored.
- Automating Roblox games may break the rules of Roblox or the game. **Use at your own risk.**

Found a problem? Update first (UPDATE button), then open the **Help** page in the bot, write a few words and press **Send a report** - your message, the log and the problem screenshots go straight to the **ad-help** forum on Discord. (`Make_Report_Zip.bat` only makes the zip, it sends nothing.) Only reports from **0.4.5b or newer** (older ones had your webhook link inside). Never post `raid.ini` or a screenshot of the webhook window.

> 🖥️ **Want to keep using your PC while the bot farms?** Run it in its own Windows session with **RDPWrapper-Samogub** - the link is in our Discord.

<div align="center"><sub>made by Samogub</sub></div>
