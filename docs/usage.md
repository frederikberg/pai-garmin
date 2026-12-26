# Using the watch app

## Setup

The app needs the address of your server and a watch key. In Garmin Connect on the phone, open the watch's Connect IQ apps, choose PAI and fill in *Server URL* and *Watch key*. Until both are set the watch says so and sends nothing; a change arrives while the app runs and takes effect at once.

The key travels through Garmin's app settings, so revoke it on the server if you stop using the app.

## Opening it

However you open the app (the app list, a hot key set to the app, or the glance list, where the glance shows the next alarm, or that one rings, and Start opens the app) the menu comes first. It appears at once, without waiting for the network: *Computer* (selected, only on watches with audio), *Weather*, *Alarm* and, on watches with audio, *Self-report*. Start opens the screen you chose, and only then does anything go to the server, so from a hot key one more Start begins a call.

A notification never interrupts the app: a call and a self-report recording go on underneath it. When the app is hidden while it keeps running (the watch face, the music controls, another app, recent apps or the glance list) and comes back within ten seconds, every screen is as you left it, the same Computer call included; the watch switches the microphone off while the app is hidden, and it starts again as you come back, so you go on speaking in the same turn or self-report. After ten seconds hidden a call ends by itself: what you were saying goes to the server as your turn first, then it hangs up. A self-report being recorded is ended and sent the same way. Opening the app then shows the menu with its first entry selected, as after a fresh start. Back on the menu ends the app, so opening it again always shows the menu.

If the menu stays on screen for a second after the app opened or came back, with no sub-app chosen, the app checks whether an alarm rings. If one does, every ringing alarm is stopped and one short buzz says so; nothing else changes on screen. A sub-app chosen within that second skips the check, so a quick way in never waits for it; a sub-app chosen while the check is out shows "Loading..." until it is over. The glance stops a ringing alarm it sees in the same way, with the same buzz.

Back leaves a screen; Back on the menu exits the app.

<p align="center">
  <img src="images/home.png" alt="The menu with Computer selected and Weather below it" width="30%">
</p>

## Computer

Talking to the server from the wrist, on watches with audio. Start on *Computer* begins a call, and the watch listens at once, without waiting for the call to be up. The screen is one word in a ring of the state's colour: a grey *Wait* while the microphone starts, then one short buzz says *speak now* and a green *Speak* shows: the microphone is recording. Start sends the turn: a yellow *Sending* shows, and two short buzzes say the server has it. Taps on the screen do nothing. While the answer is generated the screen says *Thinking* (yellow) and shows what the server heard; while it plays it says *Speaking* (blue) and shows the sentence being spoken. Both texts are shown whole, in the largest type that holds them; a sentence too long even for the smallest type shows its end. Red means something stopped, with the reason underneath. When the answer has finished playing the watch stays idle: *Ready*, the microphone off, three very short buzzes (not the single *speak* buzz, which only ever means the microphone is live) saying Start is your move, and the whole answer on screen, which stays until your next turn begins. Start then begins your turn, with a tap and the *speak* buzz once the microphone delivers, as at the start of the call, so Start is the one button that ends your turn, begins the next one, or cuts the answer while it plays. A long answer is shown in pages that end where a sentence ends (only a sentence longer than a page is broken). The heading counts them (*Ready 2/4*, *Ready 4/4 end* on the last), dots on the left edge mark the page, and the hint says *Down: more* until the last page. Down shows the next page, Up the one before; when the answer fits on one screen, Up and Down are the volume as everywhere else. Start during the answer cuts it off at once and records again. Up and Down change the volume, which is kept for the next time; the change and other short messages show in orange under the text, never over it.

Holding Up detaches: the watch hands the call over to the server and returns to the menu without hanging up, so Computer finishes what it was asked while the watch is no longer connected, and the result is in the app as usual. If a turn is still being spoken, it is sent first, as Start would send it. A long buzz and a short one say the server took the call over, and the menu says *Goes on in app* under *Computer* for ten seconds; until then the screen says *Detaching*, and Back hangs up instead. When the server has not taken the call over after ten seconds (a bad link), the watch leaves anyway, with the error buzz and tone, and the menu says *Not confirmed*: the call is not hung up, so work in progress is not cut, and a turn the watch still holds stays kept. A server that refuses the detach leaves the call as it was, with *Cannot detach*, the error buzz and the error tone. In a session's call holding Up does the same. To start a fresh call, leave with Back and open Computer again.

<p align="center">
  <img src="images/computer-thinking.png" alt="Computer thinking: what the server heard under Thinking, with the hint Start: interrupt" width="30%">
  <img src="images/computer-idle.png" alt="Computer idle after its answer: Ready, the first page of the answer, its page count in the heading, dots for its pages and the hint Down: more" width="30%">
</p>

Back hangs up: two short buzzes and a longer one say the call is over, and the menu shows again once the server has heard it, two seconds at most. The server ends the call the same way when you have said nothing for three minutes in your turn, so a call left running by mistake does not run for ever; Computer can also end a call. Either way the bye buzz comes once what was playing has finished, and the menu shows again.

What you say is never thrown away because of the connection. While the link is down, the server is being replaced or the phone is out of reach, the microphone keeps running, *Speak* stays, and the last line says *no link · keeping 0:27*; what the server does not have yet is stored on the watch and follows in order once the link is back, also into a new call. If you press Start while nothing gets through, one long buzz and an orange *Kept* say the watch has the turn and the server not yet. You can wait, and the two short buzzes follow when it has gone, or leave: the turn stays on the watch. The menu then shows *1 kept turn* under Computer, and opening Computer starts with *Kept turn*, when you said it and for how long: Start sends it, Back drops it, and only then does the watch listen again. The same question comes during a call when a turn reaches the server more than two minutes after your press, so nothing old runs without your word. A turn you were still speaking when the call ended (Back, the server, the app closing) is kept the same way if you spoke for ten seconds or more; a shorter one is dropped, as a hang-up always did. The storage is shared with the self-reports; when it is full the recording ends with *Storage full* and the turn is kept.

After Computer has done something (moved todos, set an alarm) it says so in one sentence, and that sentence stays on screen, under *Ready* when no answer text came with it and then under *Speak*, until your next press.

Every press the call takes buzzes, so you know without looking that it worked: the two short buzzes once a send has reached the server (one long buzz instead when the watch keeps it for later), and a single very short tap for anything else (cutting an answer, beginning a turn, going back to Computer from a session), followed by the *speak* buzz once the microphone listens. A long buzz with a sound means the call stopped for a reason, which is on the screen. The patterns are listed in [api.md](api.md#signals).

Without a phone connection the call waits for it, keeps recording and says *No phone, waiting*; a short tap says the call is up once the phone is back, and what you said meanwhile goes out. When requests fail the watch repeats them with growing waits, carries on with the same call when the link returns and opens a new call when the server no longer knows the old one; an orange line near the bottom names what is being repeated and how often. A request whose answer does not come is cancelled, so it cannot hold up the requests after it. A piece of an answer that does not arrive is asked for once more in another form, and skipped when that does not come either with *Sound lost on the link*, and the call goes on; its words are on the screen all the same. When nothing has come back through the phone for 40 seconds while requests fail and no turn of yours is open (the answer is being waited for), the call stops with *Phone link lost* until Start tries again; a turn that was kept before is offered then. Everything that goes wrong, with the codes Connect IQ reports, is sent to the server's log for the call. A key that is not the owner's is told that Computer is only for the owner. When recording fails several times in a row (the microphone) it stops and says why until Start tries again.

Computer can connect the call to one of your sessions when you ask it to, ready for you to speak or to listen. The screen then shows only the state and the session's name, in the middle where the round display has room for it: *Speak* (green) while you record, *Listening* while the session may answer, *Speaking* (blue) while it does. Neither what you say nor what the session says shows. Start sends what you said, cuts what plays, or begins a turn while the screen says *Listening*; after the session has spoken the watch never records by itself, so you can stay listening as long as you like (a server may still cap a whole call; PAI Cloud ends any call after four hours). When the session has finished speaking, the three very short buzzes say that Start is your move. Back returns to Computer instead of hanging up; if you were speaking, what was heard goes into the session's draft, unsent, as it does when the call ends any other way. Once you are back with Computer, Back hangs up as usual.

The app settings in Garmin Connect also have a *Mic filter* switch (noise and echo reduction on the microphone, off by default). The app settings in Garmin Connect have a *Debug log* switch. With it on, the trace of a Computer call is detailed (a line for every request and every piece), which shows where time goes; either way a turn leaves one summary line with its timings besides the errors.

Opening the app from the glance list and pressing Up or Down now and then keeps it open.

## Self-report

A spoken diary entry, on watches with audio. Start on *Self-report* shows *Skip* (selected) and three faces: *Heavy* (blue, frowning), *Okay* (grey, flat) and *Good* (amber, smiling). Pick one, or Skip to send only your words; Start on it opens the microphone at once, the same way Computer does. A grey *Wait* turns into a green *Speak* with one short buzz when the microphone delivers; the chosen face shows below it. Speak as long as you like: while you do, the watch keeps the recording in its storage and sends it in parts, and a part the server has leaves the watch. Start ends the recording and sends the rest (a recording ends by itself at the most the server takes, about 40 minutes). While the rest goes the screen says *Sending*; when the server has it, two short buzzes sound and *Saved* shows for three seconds before the sub-app list returns, or at once on Back.

If it does not go through, a long buzz sounds and the screen says *Not sent* with the reason. Start sends it again at once; otherwise the watch sends it by itself, every few seconds while the phone connection is missing and after half a minute when the server failed (longer with each failure in a row, up to ten minutes), also after Back and at the next start of the app, but never during a Computer call. The server knows a recording by its id, so a repeat is never a second entry; one the server refuses for good is dropped, and the screen then says *Not sent* without offering to try again. Back while you speak ends the recording like Start, since parts of it may be on the server already: the last of the audio is waited for, it goes, and *Saved* returns to the sub-app list by itself. A second Back leaves at once; what was recorded still goes.

Without the phone the parts wait in the watch's storage, and the screen says so under *Speak* once one waits. The menu entry *Self-report* shows how many recordings wait on the watch ("1 waiting"). Once the storage is full, with room kept for everything else the app stores, the recording stops: a long buzz sounds, the screen says *Storage full* in orange, and what was recorded is kept. It goes by itself once the phone is back, also after the app was closed and opened again, and the screen turns to *Saved* if it is still open. A new self-report does not start while the recordings waiting fill the storage (or twenty of them wait); the screen says *Storage full* at once. Nothing plays and nothing is answered: the server turns the audio into a diary entry afterwards.

<p align="center">
  <img src="images/self-report.png" alt="Self-report: Skip and the faces Heavy, Okay and Good" width="30%">
  <img src="images/self-report-speak.png" alt="Self-report recording: Speak with the chosen face and the hint Start: send" width="30%">
  <img src="images/self-report-saved.png" alt="Self-report sent: Saved" width="30%">
</p>

## Weather

Start on *Weather* asks the server once. The first screen shows a symbol for the next twelve hours (a moon when most of them are dark) with the highest temperature over the lowest beside it, and under that two rows:

- **Now** is the chance of rain in the next hour, from the rain radar. When rain is on its way the time it reaches you follows, with a line below such as "8 km W, closing in"; "raining now, until 15:40" while it rains; "dry around you" when nothing is near. Where no radar covers the place the line says "forecast only".
- **Later** is the chance over the next twelve hours and, if rain is likely, when it starts, with a line naming the hour it rains hardest and how much falls in all ("heaviest 21:00 · 11 mm").

The colour follows the server's verdict: blue for rain, yellow for maybe, green for unlikely or dry, grey when there is no answer. The line under the rows names the place and how long ago the phone reported it. Start asks again, Back returns to the menu.

Down walks the pages, Up walks back, and both wrap, so the radar picture is one Up from the first screen. The dots on the left edge show which page is open.

- **Rain**: the next twelve hours as bars, each as tall as the hour's chance and as dark a blue as the rain is heavy, with every third hour named below.
- **Temperature**: the same twelve hours as bars (orange, ice blue at or below 0 °C), with the symbol, hour and temperature of every third hour and the temperature now at the bottom.
- **UV index**: the index valid now at the top, in the colour of its band (none, low, moderate, high, very high, extreme), then twelve bars on one fixed scale, so a bar means the same in July and in November, and the peak with its hour. At night it reads *UV 0 · none*.
- **Daily**: today and the next three days as in the watch's own daily glance: weekday, symbol, highest, lowest and the chance of rain, credited to Open-Meteo.
- **Radar**: the rain radar half an hour ahead around you, the dot in the middle being you.

A page the answer cannot fill does not exist. If the forecast is down, the first screen says *no forecast* and only the rain pages are left; if the rain is down, its row says *no answer* and the forecast pages stay. While Start asks again the last line of the page reads *Updating...*; if that fails, or the server answers that nothing is known, the answer stays for up to 30 minutes with *not updated* and the time it arrived in orange, and after that the screen says what failed.

<p align="center">
  <img src="images/weather.png" alt="Weather: a rain symbol with 14 over 8 degrees, Now 70 % with rain 8 km west closing in, Later 100 % with the heaviest hour and 11 mm, Aachen, 12 minutes ago" width="30%">
  <img src="images/weather-hours.png" alt="Weather, next 12 hours: bars rising to a peak at 22:00, heaviest 21:00 with 11 mm" width="30%">
  <img src="images/weather-temp.png" alt="Weather, temperature: twelve bars from 8 to 14 degrees with the symbol, hour and temperature of every third hour" width="30%">
  <img src="images/weather-uv.png" alt="Weather, UV index: UV 1, low, with twelve small bars and the peak at 20:00" width="30%">
  <img src="images/weather-days.png" alt="Weather, daily: four days with weekday, symbol, highest, lowest and chance of rain" width="30%">
  <img src="images/weather-unknown.png" alt="Weather without a location: pick your iPhone in PAI Settings, Location" width="30%">
</p>

Without a location the screen says to pick your iPhone in PAI Settings, Location. If the weather source is down it says to try again, and a rejected key, a missing phone connection or a server error are worded like on the other screens.

## Alarms

The Alarm screen lists *+ New* first, then the armed alarms, soonest first, each with its time and day.

| Where | Button | Does |
|---|---|---|
| Computer | Start | send the turn being recorded; during the answer, cut it and record again; begin a turn when the screen says *Ready* or *Listening*; on *Kept turn*, send it |
| Computer | Up / Down | volume up / down; page back / on while a long answer is read on *Ready* |
| Computer | hold Up | detach: the call finishes on the server, the watch returns to the menu |
| Computer | Back | hang up and return to the menu; in a session's call, back to Computer; on *Kept turn*, drop it |
| list | Down / Up | move through the list |
| list, on *+ New* | Start | create an alarm |
| list, on an alarm | Start | change its time |
| list, on an alarm | hold Up | open its menu, whose only entry deletes it |
| time entry | Up / Down | add / subtract one to the marked number, wrapping; held, it repeats and speeds up |
| time entry | Start | to the next number, then save |
| time entry | Back | to the previous number; from the first number of a new alarm to the choice *At time* / *In*, then cancel |
| time entry, on the choice | Up / Down | switch between *At time* and *In* |

An alarm has no name and rings once. A new alarm is set *At time* (the default): hour and minute, ringing at the next time the clock shows them, starting at the current time with the current time shown underneath; setting it to the minute it is now means tomorrow. Back from the hours moves to the choice *At time* / *In*; *In* sets a duration from now as hours, minutes and seconds, starting at 0:00:00 (hours 0 to 23), shows when it will ring, and saves now plus that duration; a duration of zero is refused. A change is always a clock time and starts at the alarm's own time. An alarm whose time has seconds, which only a duration produces, is listed with them. After saving, the list is read from the server again and the saved alarm is selected, so the list always shows what the server holds, including alarms made on other devices.

<p align="center">
  <img src="images/alarms.png" alt="The alarm list with + New above two alarms, one selected, and the hint Hold Up: delete" width="30%">
  <img src="images/new-alarm.png" alt="The time entry for a new alarm: At time chosen, the clock time with the hours marked, the current time underneath and the hint Back: At time / In" width="30%">
  <img src="images/new-alarm-in.png" alt="The time entry for a new alarm in In mode: 0:00:00 with the hours marked" width="30%">
</p>

## When something is wrong

The screen names the problem and Start tries again: no phone connection, server URL or key not set, key rejected, no answer within 25 seconds, or the server's HTTP status.
