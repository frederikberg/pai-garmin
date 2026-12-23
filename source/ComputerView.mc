import Toybox.Application.Storage;
import Toybox.Attention;
import Toybox.Graphics;
import Toybox.Lang;
import Toybox.System;
import Toybox.WatchUi;

// The Computer screen: opening it starts a call. A turn an earlier call left on the watch is offered
// first (Start sends it, Back drops it). The watch records the first turn by itself; Start sends a
// turn, cuts an answer and records again, or, once the answer has played, begins the next turn. Up
// and Down are the volume, or the pages of a long answer while it waits to be read; Back hangs up and
// returns to the menu, as does the end of the call by the server; holding Up hands the call over to
// the server and returns to the menu without hanging up. The screen shows what the call is doing as
// one word in a ring of the state's colour (CallScreen), and is drawn again only when that picture
// changes.
// Toybox.Audio exists on some products only; the menu offers this screen where it does (Home), and
// the checker skips the class so the other products build.
(:typecheck(false))
class ComputerView extends WatchUi.View {
    const START_VOLUME = 70;
    const VOLUME_STEP = 10;
    // where the volume is kept between openings
    const VOLUME_KEY = "volume";
    // the width of the ring that carries the state's colour
    const RING = 10;
    // where a read answer stands on the round screen, in percent of its height and width
    const READ_TOP = 23;
    const READ_BOTTOM = 79;
    const READ_WIDTH = 68;

    private var _client as CallClient;
    private var _speaker as Speaker;
    private var _recorder as Recorder;
    private var _volume as Number = START_VOLUME;
    // the screen has been left some way other than the end of the hang-up
    private var _left as Boolean = false;
    // the key of the face on screen
    private var _shown as String = "";
    // the watch has the screen on screen (onShow until onHide)
    private var _onScreen as Boolean = false;
    // the answer being read: the page on screen, how many there are, and the text they were cut from
    private var _page as Number = 0;
    private var _pages as Number = 1;
    private var _read as String = "";
    private var _reading as Boolean = false;

    function initialize() {
        View.initialize();
        var t0 = System.getTimer();
        var saved = Storage.getValue(VOLUME_KEY);
        if (saved instanceof Number && saved >= 0 && saved <= 100) {
            _volume = saved;
        }
        _client = build();
        _recorder = new Recorder(_client);
        var t1 = System.getTimer();
        _client.start();
        var t2 = System.getTimer();
        _speaker = new Speaker(_client, _volume);
        var t3 = System.getTimer();
        Home.target = self;
        // how long each piece of the screen's start took: a stall of the watch shows here
        Trace.add("startup", {"setup_ms" => t1 - t0, "client_start_ms" => t2 - t1, "speaker_ms" => t3 - t2});
    }

    private function build() as CallClient {
        var io = new CallIo(method(:startCapture), method(:stopCapture), method(:play), method(:stopPlayback), method(:changed),
            method(:cue), method(:leave), method(:busy));
        return new CallClient(io, new CallEnv());
    }

    // On screen again: after a notification, a short hide or the menu above it the call goes on; a
    // call that ended meanwhile closes the screen now.
    function onShow() as Void {
        _onScreen = true;
        if (!_left) {
            Home.target = self;
        }
        Home.showing(self);
        if (!Home.covered) {
            _client.resumeMic();
        }
        Home.redraw();
    }

    // Back on screen after a short hide: a microphone the watch stopped meanwhile starts again.
    function shownAgain() as Void {
        _client.resumeMic();
    }

    // The watch hides the screen for a notification, the watch face and the menu opened on top
    // alike, and the call goes on through all of them. Only the screen closing (Back, the end of
    // the call, a reset after a long hide) ends it.
    function onHide() as Void {
        _onScreen = false;
        if (_left || Home.resetting) {
            _left = true;
            if (Home.target == self) {
                Home.target = null;
            }
            _client.hangUp();
        }
    }

    // The app has been hidden for Home.KEEP_MS: the call ends, after what is being said went as the turn.
    function hiddenTooLong() as Void {
        _client.endAfterTurn();
    }

    function hangUp() as Void {
        _client.hangUp();
    }

    // The app ends: a turn being spoken stays on the watch.
    function appStopped() as Void {
        _client.appStopped();
    }

    // A short buzz tells the press was taken; the server answers it a moment later.
    function press() as Void {
        _client.press();
    }

    // The Up hold: the call is handed to the server to finish, and the screen leaves when it has it.
    function detach() as Void {
        if (!_client.detach()) {
            _client.say("Cannot detach now");
        }
    }

    // Up: the page before while a long answer is read, else the volume.
    function louder() as Void {
        if (!turnPage(-1)) {
            setVolume(_speaker.volume() + VOLUME_STEP);
        }
    }

    // Down: the next page while a long answer is read, else the volume.
    function quieter() as Void {
        if (!turnPage(1)) {
            setVolume(_speaker.volume() - VOLUME_STEP);
        }
    }

    // Another page of the answer on screen; false when it fits on one page or none is read.
    private function turnPage(step as Number) as Boolean {
        if (!_reading || _pages < 2) {
            return false;
        }
        var page = _page + step;
        _page = page < 0 ? 0 : (page >= _pages ? _pages - 1 : page);
        Home.redraw();
        return true;
    }

    private function setVolume(volume as Number) as Void {
        _speaker.setVolume(volume);
        try {
            Storage.setValue(VOLUME_KEY, _speaker.volume());
        } catch (ex) {
            // a full store forgets the volume at the next start, never the call
        }
        _client.say("Volume " + _speaker.volume());
    }

    // Back: the bye buzz, the hang-up goes to the server, then the screen leaves for the menu; a second
    // Back leaves at once. In a session's call it asks for Computer instead, and on a kept turn that
    // waits for his word it drops the turn.
    function back() as Boolean {
        if (_client.asking && !_client.closed()) {
            _client.answer(false);
            return true;
        }
        if (_client.inSession() && !_client.closed() && !_client.ending() && !_client.detaching) {
            // in a session's call Back returns to Computer; the call goes on
            _client.back();
            return true;
        }
        if (_client.closed()) {
            _left = true;
            return false;
        }
        _client.bye();
        Home.redraw();
        return true;
    }

    // The hang-up is over: the menu shows again.
    // Only if the screen is still the one on top: a second Back or an alarm may have left it already.
    function leave() as Void {
        if (!_left) {
            _left = true;
            Home.close(self, _onScreen);
        }
    }

    // A signal. The turn signals are buzzes only: no sound plays while the microphone runs. The error
    // adds the system's error tone, since the microphone is off then.
    function cue(kind as Number) as Boolean {
        Trace.add("buzz", {"cue" => CallLogic.cueName(kind)});
        if (Home.covered) {
            // a hidden app may not vibrate or sound
            return true;
        }
        if (Attention has :vibrate) {
            var pattern = CallLogic.buzz(kind);
            var profile = [] as Array<Attention.VibeProfile>;
            for (var i = 0; i < pattern.size(); i++) {
                profile.add(new Attention.VibeProfile(pattern[i][0], pattern[i][1]));
            }
            Attention.vibrate(profile);
        }
        if (kind == CallLogic.CUE_ERROR && Attention has :playTone) {
            Attention.playTone(Attention.TONE_ERROR);
        }
        return true;
    }

    function busy() as Boolean {
        return _speaker.busy();
    }

    // the client's audio side
    function startCapture() as Number {
        return _recorder.start();
    }

    function stopCapture() as Void {
        _recorder.stop();
    }

    function play(n as Number, ms as Number, pcm as ByteArray) as Void {
        _speaker.play(n, ms, pcm);
    }

    function stopPlayback() as Void {
        _speaker.stop();
    }

    // The client's state moved: the screen is drawn again when that changes what it shows.
    function changed() as Void {
        if (!CallScreen.face(_client).key().equals(_shown)) {
            Home.redraw();
        }
    }

    // The answer in the middle of the round screen: in the largest font that shows all of it, else in
    // pages of the middle one, whose dots stand on the left edge.
    private function readAnswer(dc as Graphics.Dc, text as String) as Void {
        if (!text.equals(_read)) {
            _read = text;
            _page = 0;
        }
        var top = dc.getHeight() * READ_TOP / 100;
        var room = dc.getHeight() * (READ_BOTTOM - READ_TOP) / 100;
        var width = dc.getWidth() * READ_WIDTH / 100;
        var fonts = [Graphics.FONT_SMALL, Graphics.FONT_TINY, Graphics.FONT_XTINY];
        var font = fonts[1];
        var lines = Draw.wrap(dc, text, font, width);
        for (var i = 0; i < fonts.size(); i++) {
            var fit = Draw.wrap(dc, text, fonts[i], width);
            if (fit.size() * dc.getFontHeight(fonts[i]) <= room) {
                font = fonts[i];
                lines = fit;
                break;
            }
        }
        var height = dc.getFontHeight(font);
        var visible = room / height;
        visible = visible < 1 ? 1 : visible;
        _pages = (lines.size() + visible - 1) / visible;
        _page = _page >= _pages ? _pages - 1 : _page;
        var first = _page * visible;
        var shown = lines.size() - first < visible ? lines.size() - first : visible;
        // a single page sits in the middle of the room, the pages of a long one at the top
        var y = top + (_pages == 1 ? (room - shown * height) / 2 : 0);
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_TRANSPARENT);
        for (var i = 0; i < shown; i++) {
            dc.drawText(dc.getWidth() / 2, y + i * height, font, lines[first + i], Graphics.TEXT_JUSTIFY_CENTER);
        }
        // inside the ring that carries the state's colour
        Draw.dots(dc, _pages, _page, 12);
    }

    function onUpdate(dc as Graphics.Dc) as Void {
        var face = CallScreen.face(_client);
        _shown = face.key();
        Draw.background(dc);
        var w = dc.getWidth();
        var h = dc.getHeight();
        dc.setColor(face.color, Graphics.COLOR_TRANSPARENT);
        dc.setPenWidth(RING);
        dc.drawCircle(w / 2, h / 2, (w < h ? w : h) / 2 - RING / 2);
        dc.setPenWidth(1);
        // nothing near the top edge: the watch draws its own microphone sign there while it records
        dc.setColor(face.color, Graphics.COLOR_TRANSPARENT);
        var lower = face.body.length() > 0 ? face.body : face.who;
        var text = lower.length() > 0;
        _reading = face.reading;
        if (face.reading) {
            Draw.fitted(dc, 13, face.headline, [Graphics.FONT_SMALL, Graphics.FONT_XTINY]);
            readAnswer(dc, face.body);
        } else {
            Draw.fitted(dc, text ? 32 : 45, face.headline, [Graphics.FONT_LARGE, Graphics.FONT_MEDIUM, Graphics.FONT_SMALL]);
            if (text) {
                Draw.paragraph(dc, lower, 44, 76);
            }
        }
        if (face.foot.length() > 0) {
            dc.setColor(Graphics.COLOR_ORANGE, Graphics.COLOR_TRANSPARENT);
            dc.drawText(w / 2, h * 79 / 100, Graphics.FONT_XTINY, face.foot, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
        }
        if (face.hint.length() > 0) {
            Draw.hint(dc, face.hint);
        }
    }
}

class ComputerDelegate extends WatchUi.BehaviorDelegate {
    private var _view as ComputerView;
    // the press being handled is the Start button's: a tap on the screen maps to the same select
    private var _startDown as Boolean = false;

    function initialize(view as ComputerView) {
        BehaviorDelegate.initialize();
        _view = view;
    }

    function onKeyPressed(evt as WatchUi.KeyEvent) as Boolean {
        _startDown = evt.getKey() == WatchUi.KEY_ENTER;
        return false;
    }

    function onSelect() as Boolean {
        if (_startDown) {
            _startDown = false;
            _view.press();
        }
        return true;
    }

    // A tap (a sleeve, sweat) is not a press: only the button sends or cuts. It is logged, to tell
    // whether taps keep an app opened from the glance list alive.
    function onTap(evt as WatchUi.ClickEvent) as Boolean {
        _startDown = false;
        Trace.add("tap", {"uptime_ms" => System.getTimer() - Trace.bornAt});
        return true;
    }

    function onPreviousPage() as Boolean {
        _view.louder();
        return true;
    }

    function onNextPage() as Boolean {
        _view.quieter();
        return true;
    }

    // The Up hold: the call is handed over to the server and the screen returns to the menu.
    function onMenu() as Boolean {
        _view.detach();
        return true;
    }

    function onBack() as Boolean {
        return _view.back();
    }
}
