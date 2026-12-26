# Changelog

All notable changes are documented here. The format follows [Keep a Changelog](https://keepachangelog.com/) and the project uses [Semantic Versioning](https://semver.org/).

## [Unreleased]

## [0.8.9] - 2026-12-26

### Changed

- On a slow link an answer starts a little later instead of stopping between its first pieces: the first piece waits for the second, four seconds at most.

## [0.8.8] - 2026-12-26

### Fixed

- Computer's answer is heard again when the phone stops bringing binary answers to the watch: a piece of the answer that does not arrive is asked for once more as JSON (`docs/api.md`, needs a server that knows `as=json`), and the form that works is remembered for the next call. A piece that arrives in neither form is given up, and an answer without any sound ends with the *answer* buzz too.
- The answer's words show as soon as they are known. The screen stayed empty under *Speaking* until the first sound, and between two pieces.
- `gap_max_ms` in the log no longer counts the time between two answers.

## [0.8.7] - 2026-12-23

### Changed

- Computer stays idle once its answer has played: *Ready*, microphone off, and the whole answer on screen until the next turn begins; Start begins that turn, as it ends one and cuts an answer. A long answer is paged, Down and Up turn the pages (the volume otherwise). The first turn of a call still starts by itself; a session's call in its recording phase does too.
- The end of an answer has a buzz of its own, three very short ones; the single short *speak* buzz means only that the microphone is live. A session's call that has finished speaking uses it too.
- While Computer thinks or speaks, the whole question or sentence shows, in the largest type that holds it (its end when even the smallest does not). Messages such as a volume change and the link note show under the text instead of over it; the link note says *link trouble*.
- A long answer is paged at the ends of sentences, the heading counts the pages (*Ready 2/4*, *end* on the last), the hint says *Down: more*, and the dots are larger.
- A detach the server does not take within ten seconds no longer hangs: the watch leaves with the error buzz and the menu says *Not confirmed*; a taken detach says *Goes on in app* for a moment.
- Holding Up on the Computer screen detaches: the turn being spoken is sent, the server takes the call over (`{"action": "detach"}`, `docs/api.md`, Detach) and finishes it, and the watch returns to the menu without hanging up, with a long and a short buzz. The menu with *New call* is gone: leave with Back and open Computer again.

## [0.8.6] - 2026-12-18

### Added

- The self-report screen has a Private toggle above Skip (Up from Skip reaches it, Start switches it; Down is the faces as before). A report sent with it on carries `private=1` on every part (`docs/api.md`, Self-report), and the recording screen says *Private, encrypted*: a server whose account has an encryption key seals a private report on arrival, so its text is not readable to agents.

## [0.8.5] - 2026-11-28

### Changed

- A turn spoken to Computer is kept on the watch until the server has taken it (`docs/api.md`, Kept turns; needs a server that stores turns by id). Its audio goes out in numbered parts that stay in memory, and in the watch's storage once the server is behind, until each is confirmed. A failing link, a server that is being replaced, a call the server forgot or ended, no phone: none of them stops the microphone or deletes the turn; a new call continues it where the server's copy ends, and the last line of the screen says how much the watch is keeping.
- The two short buzzes for a send come when the server has the turn, not when the microphone stops. A press nothing answers gets one long buzz and an orange *Kept* instead, and the turn goes by itself once the link is back.
- A turn a call left on the watch (a press that never got through, or ten seconds or more of speech when the call or the app ended) is offered when Computer opens next, with when it was said and for how long: Start sends it, Back drops it. The menu says *1 kept turn* meanwhile. A turn that reaches the server more than two minutes after its press asks the same question before anything runs.
- Computer's one sentence about what it did stays under *Speak* until the next press.
- The rule that ended a turn after about 18 seconds without a link (*Link too slow*) is gone, as are the stops *Phone link lost* and *Cannot connect* while a turn is open.

## [0.8.4] - 2026-11-26

### Changed

- A self-report has no length limit of its own: it goes to the server in 16 KiB parts while it is spoken (`docs/api.md`, Self-report; needs a server that takes parts) and ends by itself only shortly before the server's cap of 8 MiB, about 40 minutes. Without the phone the parts wait in the watch's storage until it is full, with room kept for the rest of the app; the recording then stops with *Storage full* on screen, and what was kept goes once the phone is back, also after a restart. Recordings kept by the earlier version go as parts.
- After a notification or a short hide during a self-report the microphone starts again, in the same recording.
- Back during a self-report recording sends what was recorded instead of dropping it: it ends the recording as Start does and waits for its last audio; a second Back leaves at once. The menu entry shows how many recordings wait on the watch, and a recording without the phone says its parts stay on the watch. A recording the server refused (`422`, the only answer that drops one) offers no retry; every other refusal is tried again, and a gap the server reports goes on from its count with the next part the watch has.
- A full watch storage cannot crash the glance or the volume change of a call; the first full-storage error frees a reserve the app keeps, so a recording's end and the log still fit. The budget learned then is dropped again once a recording passes it without an error.
- A self-report whose part keeps failing for three days moves behind the newer ones, which still go; a report the server lost entirely is dropped.
- After a short hide in the middle of a turn the microphone starts again, so speaking goes on in the same turn (needs a server that reads a second Ogg Opus stream in a turn).
- After a long hide the menu is a fresh one, so its first entry is selected on the watch too.
- A notification no longer ends a Computer call or a self-report recording. After a hide of less than ten seconds (the music controls, the watch face) every screen is as it was, the same call included. After ten seconds hidden a call sends the turn being spoken and hangs up, a recording is ended and sent, and the app comes back on its menu with its first entry selected. The screens are closed only once the app is back on screen, which also ends the crash after a long hide.
- A self-report recording is kept on the watch until the server has it and sent again by itself (every few seconds without a phone, after half a minute and then longer after a server error, after Back and at the next start), never during a call; Back no longer drops a recording that ended. A recording whose screen closes after a long hide is kept and sent too.
- A Computer call without a phone connection waits for it for up to a minute, keeps recording and taps once when the call is up.
- The watch's log lines go to the server also when no call follows.
- Opening the app sends nothing until a sub-app is chosen. The check for a ringing alarm runs only after the menu has stayed on screen for a second; a ringing alarm is stopped with one short buzz and no screen. The glance stops a ringing alarm it sees the same way.

### Added

- A new alarm can be set as a time from now: Back from the hours of the time entry reaches the choice *At time* / *In*, and *In* picks hours, minutes and seconds starting at 0:00:00, shows when the alarm will ring and saves now plus the duration (zero is refused). An alarm whose time has seconds is listed with them.
- The Self-report sub-app, fourth in the menu after Alarm, for watches with audio: Skip or one of three faces (heavy, okay, good), then the microphone starts as it does in Computer, Start ends the recording and sends it once to `POST /api/watch/self-report`, two short buzzes and a *Saved* screen confirm the server has it, and the sub-app list returns after three seconds (Back returns at once). A failed send says why and Start sends the same recording again under the same id.
- The Alarm sub-app: create, edit and delete one-off alarms from the watch, and stop a ringing alarm by opening the app. The time entry for a new alarm starts at the current time and shows it while you pick.
- The Weather sub-app: the chance of rain in the next hour and the next twelve, coloured by verdict, with place and location age. Start refreshes.
- Weather pages for the forecast: the first screen gains a symbol for the next twelve hours with the highest over the lowest temperature, above the two rain rows; after the rain bars come Temperature (twelve bars, frost-coloured at or below 0 °C, symbol and temperature every third hour), UV index (the index now, twelve bars on a fixed scale) and Daily (four days: weekday, symbol, highest, lowest, chance of rain), then the radar picture. Symbols are drawn, not bitmaps. A page the answer cannot fill is left out; a failed refresh keeps an answer younger than 30 minutes with *not updated · HH:MM*; every page says *Updating...* while it asks. Needs the `conditions` block of `GET /api/watch/weather` (`docs/api.md`); without it the rain pages work as before.
- Weather pages: Down shows the next twelve hours as bars (height the chance, colour how hard it rains) with the heaviest hour and the total amount, Down again the radar picture half an hour ahead; Up pages back. The rows name the heaviest hour and the amount, and every line shrinks its font until it fits the round screen.
- The Computer screen, for watches with Toybox.Audio: opening it from the menu starts a call with the server. The microphone starts when the screen opens, before the call is up, and the open goes out once it has delivered; the screen says *Wait* until then and *Speak*, with one short buzz, when the microphone delivers; the watch records each turn by itself as Ogg Opus 16 kHz and streams it while you speak, Start sends the turn or cuts the answer and records again, the answer plays piece by piece as it arrives (Ogg Opus, one sentence a piece, each through its own audio source) with what the server heard on screen while it thinks and the sentence being spoken while it plays, the watch's own buzzes say that the microphone delivers, that the turn was sent, that any other press was taken (a short tap), that the call is over and that it stopped for an error, Up and Down change the volume, which is remembered, Back hangs up and returns to the menu once the server has heard it (two seconds at most), and an Up hold offers a new call. Requests are repeated with growing waits, the call resumes after a gap or is replaced when the server forgot it, and every error and retry goes to the server's log for the call.
- A "Mic filter" app setting (off by default) for noise and echo reduction on the microphone; the filters used are logged. The next turn starts as soon as the last piece has played, and a stall of the app's own clock longer than 1.5 s is logged. While you speak the watch asks the server for news only every five seconds and sends the audio about a second at a time, so nothing stands between the press and the answer; the microphone reports in small windows, so the buzz for *speak* comes sooner.
- A "Debug log" app setting (on in this beta): a line for every request and the capture states go to the server's log; piece fetches rank above played reports. Every turn leaves a summary line with its timings (microphone start, press to sent, to the first piece, to the first sound), and the log only travels while an answer plays or nothing is going on. The log also goes to `POST /api/watch/log` while no call is up and, for the lines a previous run kept, at launch.
- The Computer screen is one word in a ring of the state's colour (grey wait, green speak, yellow sending and thinking, blue speaking, red stopped) and is drawn again only when that picture changes. The lines a run could not send lead the next run's log, with an exit line saying whether Back or the system ended the app and after how long.
- Computer keeps a turn short: the press rides on the last audio request, played reports ride on the next request, and the answer's first piece is asked for before it is announced. The server ends a call after three minutes without a word in a turn the watch records; the watch then lets what plays finish, buzzes bye and returns to the menu. A call that Computer hands to a session shows only its state and the session's name, inside the round display; Back there returns to Computer, sending what was being recorded into the session's draft, unsent.
- A home menu with Computer (where the watch has audio), Weather and Alarm that appears at once; a check for a ringing alarm runs behind it, and a sub-app's request waits for that check.
- A glance that shows the next alarm, or that one rings.
- Server URL and watch key as app settings in Garmin Connect.

### Fixed

- A Computer call no longer gets stuck on *Sending* with a growing retry count when the phone stops bringing the answer's audio. A request that times out is cancelled instead of being left open, where it could keep holding one of the few requests a watch app may have in flight until none reached the phone any more; an audio piece times out after 12 seconds instead of 30 and is skipped after its second timeout (*Answer lost on the link*); and a call that has heard nothing back for 40 seconds while its requests fail stops with *Phone link lost* until Start tries again.
- Weather: an answer in which the server knows nothing (every source down) no longer replaces a good answer younger than 30 minutes, which stays with *not updated · HH:MM*; an hour without a UV value is a gap on the UV page, not a bar for none.
