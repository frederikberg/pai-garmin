import Toybox.Application.Storage;
import Toybox.Communications;
import Toybox.Lang;
import Toybox.Test;

// Present in a unit test build only: the app sees it and opens the menu, never a call.
(:test)
module UnderTest {
}

// The device the client talks to, replaced by a recorder: requests wait until the test answers them,
// and time moves when the test says so.
(:test)
class FakeEnv extends CallEnv {
    var clock as Number = 0;
    var requests as Array<Dictionary> = [];
    var audioBytes as Number = 0;
    var phone as Boolean = true;
    var jsonForm as Boolean = false;

    // Every test starts with no turn kept, in memory or in storage.
    function initialize() {
        CallEnv.initialize();
        Kit.forgetTurns();
    }

    function now() as Number {
        return clock;
    }

    function check() as Number {
        return phone ? 0 : 2;
    }

    function baseUrl() as String {
        return "https://example.com";
    }

    function gateOpen() as Boolean {
        return true;
    }

    function debugLog() as Boolean {
        return false;
    }

    function jsonPieces() as Boolean {
        return jsonForm;
    }

    function rememberJsonPieces(on as Boolean) as Void {
        jsonForm = on;
    }

    function startClock(tick as Method() as Void, ms as Number) as Void {
    }

    function stopClock() as Void {
    }

    (:typecheck(false))
    function request(url as String, params as Object?, options as Dictionary, callback as Method) as Void {
        if (url.find("/audio") != null && options[:body] != null) {
            audioBytes += (options[:body] as ByteArray).size();
        }
        requests.add({:url => url, :params => params, :body => options[:body], :callback => callback, :open => true,
            :method => options[:method]});
    }

    // How many hang-ups (DELETE requests) went out.
    function deletes() as Number {
        var n = 0;
        for (var i = 0; i < requests.size(); i++) {
            if (requests[i][:method] == Communications.HTTP_REQUEST_METHOD_DELETE) {
                n += 1;
            }
        }
        return n;
    }

    function asked(part as String) as Boolean {
        for (var i = 0; i < requests.size(); i++) {
            if ((requests[i][:url] as String).find(part) != null) {
                return true;
            }
        }
        return false;
    }

    // A played report for piece n went out on an events request.
    function reportedPlayed(n as Number) as Boolean {
        for (var i = 0; i < requests.size(); i++) {
            var params = requests[i][:params];
            if (params instanceof Dictionary && params["played"] != null && (params["played"] as Number) == n) {
                return true;
            }
        }
        return false;
    }

    // Answers the oldest open request whose address contains part; false when there is none.
    function reply(part as String, code as Number, data as Object?) as Boolean {
        for (var i = 0; i < requests.size(); i++) {
            var r = requests[i];
            if ((r[:open] as Boolean) && (r[:url] as String).find(part) != null) {
                r[:open] = false;
                (r[:callback] as Method).invoke(code, data);
                return true;
            }
        }
        return false;
    }

    // The address of the one request in flight; an empty string when there is none or several.
    function onlyOpen() as String {
        var url = "";
        var count = 0;
        for (var i = 0; i < requests.size(); i++) {
            if (requests[i][:open] as Boolean) {
                count += 1;
                url = requests[i][:url] as String;
            }
        }
        return count == 1 ? url : "";
    }

    // The platform drops every request in flight; their answers never come.
    var cancels as Number = 0;

    function cancelRequests() as Void {
        cancels += 1;
        for (var i = 0; i < requests.size(); i++) {
            requests[i][:open] = false;
        }
    }

    // How many requests went out whose address contains part.
    function count(part as String) as Number {
        var n = 0;
        for (var i = 0; i < requests.size(); i++) {
            if ((requests[i][:url] as String).find(part) != null) {
                n += 1;
            }
        }
        return n;
    }

    // How many requests are in flight.
    function inFlight() as Number {
        var count = 0;
        for (var i = 0; i < requests.size(); i++) {
            if (requests[i][:open] as Boolean) {
                count += 1;
            }
        }
        return count;
    }

    // Answers the request in flight.
    function replyOnly(code as Number, data as Object?) as Void {
        for (var i = 0; i < requests.size(); i++) {
            var r = requests[i];
            if (r[:open] as Boolean) {
                r[:open] = false;
                (r[:callback] as Method).invoke(code, data);
                return;
            }
        }
    }

    // The wait asked of the oldest open events request.
    function eventsWait() as Number {
        for (var i = 0; i < requests.size(); i++) {
            var r = requests[i];
            if ((r[:open] as Boolean) && (r[:url] as String).find("/events") != null) {
                var params = r[:params] as Dictionary;
                return params["wait"] as Number;
            }
        }
        return -1;
    }

    // The parameters (or JSON body) of the oldest open request whose address contains part.
    function paramsOf(part as String) as Dictionary? {
        for (var i = 0; i < requests.size(); i++) {
            var r = requests[i];
            if ((r[:open] as Boolean) && (r[:url] as String).find(part) != null) {
                return r[:params] as Dictionary?;
            }
        }
        return null;
    }

    // The body of the oldest open request whose address contains part.
    function bodyOf(part as String) as ByteArray? {
        for (var i = 0; i < requests.size(); i++) {
            var r = requests[i];
            if ((r[:open] as Boolean) && (r[:url] as String).find(part) != null) {
                return r[:body] as ByteArray?;
            }
        }
        return null;
    }

    // The position of the first request whose address contains part, in the order they went out.
    function indexOf(part as String) as Number {
        for (var i = 0; i < requests.size(); i++) {
            if ((requests[i][:url] as String).find(part) != null) {
                return i;
            }
        }
        return -1;
    }

    // The position of the first request whose address ends with suffix.
    function indexEnding(suffix as String) as Number {
        for (var i = 0; i < requests.size(); i++) {
            var url = requests[i][:url] as String;
            if (url.length() >= suffix.length() && (url.substring(url.length() - suffix.length(), url.length()) as String).equals(suffix)) {
                return i;
            }
        }
        return -1;
    }

    // Answers what the request in flight asks until an events request is the one in flight.
    function settleUntilEvents() as Void {
        for (var round = 0; round < 60; round++) {
            var url = onlyOpen();
            if (url.length() == 0 || url.find("/events") != null || url.find("/piece/") != null) {
                return;
            }
            replyOnly(200, {});
        }
    }

    // Answers the request in flight, again and again, with what its content does not matter for: events
    // with nothing new, the rest with an empty answer. Stops at a piece, which the test answers itself.
    function settle() as Void {
        for (var round = 0; round < 60; round++) {
            var url = onlyOpen();
            if (url.length() == 0 || url.find("/piece/") != null) {
                return;
            }
            if (url.find("/events") != null) {
                reply("/events", 200, {"cursor" => 0, "events" => []});
            } else {
                replyOnly(200, {});
            }
        }
    }
}

(:test)
class FakeIo {
    var client as CallClient? = null;
    var captures as Number = 0;
    var startResult as Number = 0;
    var played as Array<Number> = [];
    var cues as Array<Number> = [];
    var closedCalls as Number = 0;
    var busyNow as Boolean = false;
    var flushOnStop as ByteArray? = null;

    function io() as CallIo {
        return new CallIo(method(:startCapture), method(:stopCapture), method(:play), method(:stopPlayback), method(:changed),
            method(:cue), method(:closed), method(:busy));
    }

    function cue(kind as Number) as Boolean {
        cues.add(kind);
        return true;
    }

    function busy() as Boolean {
        return busyNow;
    }

    function closed() as Void {
        closedCalls += 1;
    }

    function startCapture() as Number {
        if (startResult == 0) {
            captures += 1;
        }
        return startResult;
    }

    // a microphone that hands over its last data, in two windows, and says it stopped before stop returns
    function stopCapture() as Void {
        var c = client;
        var tail = flushOnStop;
        if (c != null && tail != null) {
            flushOnStop = null;
            c.chunk(tail.slice(0, tail.size() / 2));
            c.chunk(tail.slice(tail.size() / 2, null));
            c.captureEnded();
        }
    }

    function play(n as Number, ms as Number, pcm as ByteArray) as Void {
        played.add(n);
    }

    // the screen's player reports back when it is stopped
    function stopPlayback() as Void {
        var c = client;
        if (c != null) {
            c.playbackIdle();
        }
    }

    function changed() as Void {
    }
}

(:test)
module Kit {
function forgetTurns() as Void {
    for (var i = 0; i < Kept.turns.size(); i++) {
        var turn = Kept.turns[i];
        for (var n = 0; n < Kept.num(turn, "parts"); n++) {
            Storage.deleteValue(Kept.key(turn, n));
        }
    }
    Kept.turns = [];
    Kept.held = {};
    Kept.onDisk = false;
    Kept.loaded = true;
    Storage.deleteValue(Kept.KEY);
}

function opened(env as FakeEnv, io as FakeIo) as CallClient {
    Trace.lines = [];
    Trace.dropped = 0;
    Trace.reported = 0;
    var c = new CallClient(io.io(), env);
    io.client = c;
    c.start();
    c.tick();
    // the microphone delivers, which lets the open go out
    c.chunk(silence(10));
    c.tick();
    env.reply("voice/call", 201, {"call" => "c1"});
    return c;
}

// One turn spoken and sent, up to the events request that waits for the answer.
function turnSent(env as FakeEnv, c as CallClient) as Void {
    c.chunk(silence(300));
    c.press();
    c.captureEnded();
    env.settleUntilEvents();
}

function silence(n as Number) as ByteArray {
    var b = new [0]b;
    for (var i = 0; i < n; i++) {
        b.add(i % 200);
    }
    return b;
}
}

(:test)
function aCutLeavesRoomForTheNextAnswer(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    // the first turn is sent, then an answer of five pieces comes
    c.chunk(Kit.silence(300));
    c.press();
    c.captureEnded();
    env.settle();
    var events = [{"i" => 1, "state" => "generating"}];
    for (var n = 0; n < 5; n++) {
        events.add({"i" => 2 + n, "piece" => n, "ms" => 2000});
    }
    env.reply("/events", 200, {"cursor" => 6, "events" => events});
    for (var n = 0; n < 2; n++) {
        env.reply("/piece/" + n, 200, Kit.silence(30000));
    }
    var heldBack = !env.asked("/piece/2");
    // the answer is cut while two pieces are fetched and none has played
    c.press();
    c.chunk(Kit.silence(200));
    c.press();
    c.captureEnded();
    // the events request in flight brings the next answer's piece
    env.reply("/events", 200, {"cursor" => 8, "events" => [{"i" => 7, "state" => "generating"}, {"i" => 8, "piece" => 5, "ms" => 1000}]});
    env.settle();
    return heldBack && env.asked("/piece/5") && io.played.size() == 2;
}

(:test)
function aSlowAnswerNeverRestartsTheRecording(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    var recording = c.recording && io.captures == 1;
    c.chunk(Kit.silence(300));
    c.press();
    c.captureEnded();
    env.settle();
    // the press is taken, and nothing answers for twenty seconds
    for (var s = 1; s <= 20; s++) {
        env.clock = s * 1000;
        c.tick();
        env.settle();
    }
    return recording && io.captures == 1 && !c.recording;
}

(:test)
function aFailedMicrophoneStartIsTriedAgainWithStart(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    io.startResult = 2;
    var c = Kit.opened(env, io);
    var failed = !c.recording && c.stalled == null;
    io.startResult = 0;
    var pressed = c.press();
    return failed && pressed && c.recording && io.captures == 1;
}

(:test)
function theGoToneSoundsWhenTheMicrophoneDeliversInEveryTurn(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    // turn 1: the microphone delivered, the tone sounded then and not before
    var first = io.cues.size() == 1 && io.cues[0] == CallLogic.CUE_YOUR_TURN && c.micLive;
    c.chunk(Kit.silence(300));
    var once = io.cues.size() == 1;
    c.press();
    c.captureEnded();
    env.settle();
    // a one-piece answer; the player never says it stopped
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "piece" => 0, "ms" => 1500}, {"i" => 3, "state" => "listening"}]});
    env.reply("/piece/0", 200, Kit.silence(5000));
    var sentOnly = io.cues.size() == 2 && io.cues[1] == CallLogic.CUE_SENT;
    env.clock = 2500;
    c.tick();
    env.clock = 3000;
    c.tick();
    env.clock = 3600;
    c.tick();
    // the answer is over and nothing records until Start
    var idle = io.captures == 1 && !c.recording && io.cues.size() == 2;
    c.press();
    // turn 2: the microphone is on, but no tone and no "Speak" until it delivers
    var waiting = io.captures == 2 && c.recording && !c.micLive && io.cues.size() == 3 && io.cues[2] == CallLogic.CUE_TAKEN;
    c.chunk(Kit.silence(100));
    var second = io.cues.size() == 4 && io.cues[3] == CallLogic.CUE_YOUR_TURN && c.micLive;
    return first && once && sentOnly && idle && waiting && second;
}

(:test)
function theOpenWaitsForTheFirstMicrophoneDataButNotForever(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    Trace.lines = [];
    var c = new CallClient(io.io(), env);
    io.client = c;
    c.start();
    c.tick();
    env.clock = 2000;
    c.tick();
    var held = !env.asked("voice/call");
    env.clock = 2600;
    c.tick();
    var late = env.asked("voice/call");
    // and with data the open goes at once
    var env2 = new FakeEnv();
    var io2 = new FakeIo();
    var c2 = new CallClient(io2.io(), env2);
    io2.client = c2;
    c2.start();
    c2.chunk(Kit.silence(50));
    c2.tick();
    return held && late && env2.asked("voice/call");
}

(:test)
function piecesAreFetchedBeforePlayedReports(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.chunk(Kit.silence(300));
    c.press();
    c.captureEnded();
    env.settle();
    env.reply("/events", 200, {"cursor" => 4, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "piece" => 0, "ms" => 500}, {"i" => 3, "piece" => 1, "ms" => 500}]});
    // a played report is waiting when piece 0 arrives and piece 1 is wanted
    c.piecePlayed(99);
    env.reply("/piece/0", 200, Kit.silence(3000));
    // the next request is the piece, not the report
    var next = env.onlyOpen();
    return next.find("/piece/1") != null;
}

(:test)
function listeningBeginsBeforeTheCallExistsAndItsAudioFollows(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    Trace.lines = [];
    var c = new CallClient(io.io(), env);
    io.client = c;
    c.start();
    // recording began at once, with no request answered
    var listening = c.recording && io.captures == 1 && !env.asked("/events");
    c.chunk(Kit.silence(2100));
    c.tick();
    env.reply("voice/call", 201, {"call" => "c1"});
    var first = env.onlyOpen().find("/audio?turn=1&seq=0") != null;
    var firstBody = env.bodyOf("/audio");
    c.chunk(Kit.silence(50));
    env.replyOnly(200, {});
    // a little audio waits for more while he speaks, and goes when the turn is over
    var waits = env.inFlight() == 0;
    c.press();
    c.captureEnded();
    var second = env.onlyOpen().find("seq=1") != null;
    var secondBody = env.bodyOf("/audio");
    return listening && first && firstBody != null && firstBody.size() == 2100 && waits && second && secondBody != null && secondBody.size() == 50;
}

(:test)
function aHangUpIsHeardByTheServerAndThenTheScreenLeavesAtOnce(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    env.clock = 6000;
    c.tick();
    var polling = env.onlyOpen().find("/events") != null;
    Trace.add("x", null);
    c.hangUp();
    // the events request that was in flight is forgotten; the hang-up is the only one now
    env.reply("/events", 200, {});
    var open = env.onlyOpen();
    var hangUp = open.length() > 0 && env.indexEnding("/c1") >= 0 && open.find("/events") == null;
    var waiting = io.closedCalls == 0;
    env.replyOnly(200, {});
    // nothing else is waited for: the log's rest is kept for the exit
    return polling && hangUp && waiting && io.closedCalls == 1 && env.inFlight() == 0 && !env.asked("/log");
}

(:test)
function aHangUpNobodyAnswersLeavesAfterAShortWait(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    env.clock = 1000;
    c.hangUp();
    env.clock = 2500;
    c.tick();
    var waiting = io.closedCalls == 0;
    env.clock = 3100;
    c.tick();
    return waiting && io.closedCalls == 1;
}

(:test)
function requestsGoOneAtATimeInPriorityOrder(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    // a turn that is sent, with the log full, while one request is in flight
    c.chunk(Kit.silence(300));
    c.press();
    c.captureEnded();
    for (var i = 0; i < 25; i++) {
        Trace.add("x", null);
    }
    var order = [] as Array<String>;
    for (var step = 0; step < 3; step++) {
        var url = env.onlyOpen();
        if (url.find("/audio") != null && url.find("&end=1") != null) {
            order.add("audio+press");
        } else if (url.find("/audio") != null) {
            order.add("audio");
        } else if (url.find("/command") != null) {
            order.add("command");
        } else if (url.find("/log") != null) {
            order.add("log");
        } else if (url.find("/events") != null) {
            order.add("events");
        } else {
            order.add("?" + url);
        }
        env.replyOnly(200, {"cursor" => 0, "events" => []});
    }
    // the press rides on the turn's audio, the answer is waited for with the events, and the log stays
    // behind them
    return order[0].equals("audio+press") && order[1].equals("events") && order[2].equals("events")
        && env.eventsWait() == 1 && !env.asked("/command");
}

(:test)
function whileHeSpeaksTheEventsAreAskedOnlyNowAndThenAndWithoutAWait(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    var quiet = true;
    for (var t = 250; t <= 4750; t += 250) {
        env.clock = t;
        c.tick();
        quiet = quiet && env.inFlight() == 0;
    }
    env.clock = 5250;
    c.tick();
    var asked = env.onlyOpen().find("/events") != null && env.eventsWait() == 0;
    env.replyOnly(200, {"cursor" => 0, "events" => []});
    return c.recording && quiet && asked && env.inFlight() == 0;
}

(:test)
function aPlayerThatIsStillPlayingKeepsTheClockFromEndingTheAnswer(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.chunk(Kit.silence(300));
    c.press();
    c.captureEnded();
    env.settle();
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "piece" => 0, "ms" => 1500}, {"i" => 3, "state" => "listening"}]});
    env.reply("/piece/0", 200, Kit.silence(5000));
    // the piece is late on the watch: long past its length by the clock, the player still plays it
    io.busyNow = true;
    for (var t = 2000; t <= 6000; t += 500) {
        env.clock = t;
        c.tick();
    }
    var held = io.captures == 1 && !c.recording && CallScreen.face(c).headline.equals("Speaking");
    io.busyNow = false;
    env.clock = 6500;
    c.tick();
    env.clock = 7000;
    c.tick();
    // the player is done: the screen waits for Start, with the microphone off
    return held && io.captures == 1 && !c.recording && CallScreen.face(c).headline.equals("Ready");
}

(:test)
function aPieceThatCannotPlayStopsListeningWithTheErrorCueOnce(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.playbackFailed(0);
    c.playbackFailed(0);
    var errors = 0;
    for (var i = 0; i < io.cues.size(); i++) {
        if (io.cues[i] == CallLogic.CUE_ERROR) {
            errors += 1;
        }
    }
    return errors == 1 && c.stalled != null && !c.recording;
}

(:test)
function theLogGoesWhileTheAnswerPlays(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    for (var i = 0; i < 25; i++) {
        Trace.add("x", null);
    }
    c.chunk(Kit.silence(200));
    c.press();
    c.captureEnded();
    env.settleUntilEvents();
    env.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "state" => "speaking"}]});
    // his turn, the wait for the answer and the piece on its way all had the link to themselves
    var waited = !env.asked("/log") && env.onlyOpen().find("/piece/0") != null;
    env.replyOnly(200, Kit.silence(3000));
    // the second piece, asked for ahead, has not come yet: the log goes while the first one plays
    env.reply("/piece/1", 204, null);
    return waited && io.played.size() == 1 && env.onlyOpen().find("/log") != null;
}

(:test)
function theMicrophoneStaysOffAfterTheLastPieceUntilStart(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.chunk(Kit.silence(300));
    c.press();
    c.captureEnded();
    env.settle();
    env.clock = 5000;
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "piece" => 0, "ms" => 1500}, {"i" => 3, "state" => "listening"}]});
    env.reply("/piece/0", 200, Kit.silence(5000));
    var waiting = io.captures == 1 && !c.recording;
    // the player finishes the last piece, and nothing else happens: no tick, no event
    c.piecePlayed(0);
    c.playbackIdle();
    c.answerEnded();
    env.clock = 9000;
    c.tick();
    // the answer's own buzz says Start is his move, not the one that says the microphone is live
    var idle = io.captures == 1 && !c.recording && io.cues.size() == 3 && io.cues[2] == CallLogic.CUE_ANSWER_END
        && CallScreen.face(c).headline.equals("Ready");
    // Start is his move: the tap, then the microphone
    c.press();
    return waiting && idle && io.captures == 2 && c.recording;
}

(:test)
function aStallOfTheClockIsTraced(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Trace.lines = [];
    env.clock = 1000;
    c.tick();
    env.clock = 1250;
    c.tick();
    var quiet = Trace.lines.size() == 0;
    env.clock = 5000;
    c.tick();
    var last = Trace.lines.size() > 0 ? Trace.lines[Trace.lines.size() - 1] : null;
    return quiet && last != null && (last["ev"] as String).equals("stall") && (last["gap_ms"] as Number) == 3750;
}

(:test)
function aMicrophoneThatFlushesInsideItsStopSendsTheRestInOneRequest(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.chunk(Kit.silence(300));
    io.flushOnStop = Kit.silence(120);
    c.press();
    // nothing went out from inside the stop: one request carries what was waiting, the tail and the press
    var body = env.bodyOf("/audio");
    var whole = env.inFlight() == 1 && body != null && body.size() == 430 && env.onlyOpen().find("&end=1") != null;
    env.replyOnly(200, {});
    return whole && env.onlyOpen().find("/events") != null && !env.asked("/command");
}

(:test)
function theScreenChangesWithTheCallAndNotWithEveryAnswer(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    Trace.lines = [];
    var c = new CallClient(io.io(), env);
    io.client = c;
    c.start();
    // the microphone is on but has not delivered: he must not speak yet
    var wait = CallScreen.face(c).headline;
    c.chunk(Kit.silence(300));
    c.tick();
    env.reply("voice/call", 201, {"call" => "c1"});
    var speak = CallScreen.face(c);
    c.press();
    c.captureEnded();
    var sending = CallScreen.face(c).headline;
    env.settleUntilEvents();
    env.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 1, "heard" => "add milk"}, {"i" => 2, "state" => "generating"}]});
    var thinking = CallScreen.face(c);
    // the first piece, asked for ahead, is not there yet, and a poll brings nothing: the picture stays
    env.reply("/piece/0", 204, null);
    env.reply("/events", 200, {"cursor" => 2, "events" => []});
    env.reply("/piece/0", 204, null);
    var same = CallScreen.face(c).key().equals(thinking.key());
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 3, "state" => "speaking"}]});
    var speaking = CallScreen.face(c);
    // two grey states differ by their word alone
    var a = new Face();
    a.headline = "Wait";
    var b = new Face();
    b.headline = "Connecting";
    if (a.key().equals(b.key())) {
        return false;
    }
    return wait.equals("Wait") && speak.headline.equals("Speak") && sending.equals("Sending")
        && thinking.headline.equals("Thinking") && thinking.body.equals("add milk") && same
        && speaking.headline.equals("Speaking") && !speaking.key().equals(thinking.key())
        && !speak.key().equals(thinking.key());
}

(:test)
function thePressRidesOnTheLastAudio(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.chunk(Kit.silence(2500));
    var early = env.onlyOpen().find("/audio") != null && env.onlyOpen().find("end=") == null;
    c.chunk(Kit.silence(300));
    env.replyOnly(200, {});
    c.press();
    c.captureEnded();
    var last = env.onlyOpen();
    var rides = last.find("/audio") != null && last.find("&end=1") != null;
    // the request fails once: it goes again with the same press
    env.replyOnly(503, null);
    env.clock = 600;
    c.tick();
    var again = env.onlyOpen().find("&end=1") != null;
    var sending = c.sending();
    env.replyOnly(200, {});
    // no command follows: the answer is waited for at once
    return early && rides && again && sending && !env.asked("/command") && env.onlyOpen().find("/events") != null
        && env.eventsWait() == 1 && CallScreen.face(c).headline.equals("Sending");
}

(:test)
function playedReportsRideOnTheNextRequest(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "state" => "speaking"}, {"i" => 3, "piece" => 0, "ms" => 1500}]});
    env.reply("/piece/0", 200, Kit.silence(4000));
    c.piecePlayed(0);
    // whatever is in flight is answered: the report goes with the events request after it
    env.replyOnly(200, {"cursor" => 3, "events" => []});
    var params = env.paramsOf("/events");
    var rides = params != null && (params["played"] as Number?) == 0;
    env.replyOnly(200, {"cursor" => 3, "events" => []});
    var after = env.paramsOf("/events");
    return rides && after != null && !after.hasKey("played") && !env.asked("/played");
}

(:test)
function theFirstPieceIsAskedForAheadOfItsAnnouncement(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 1, "events" => [{"i" => 1, "state" => "generating"}]});
    var ahead = env.onlyOpen().find("/piece/0?wait=") != null;
    // it has not come in time: the events are asked without a wait, then the piece again
    env.replyOnly(204, null);
    var between = env.onlyOpen().find("/events") != null && env.eventsWait() == 0;
    env.replyOnly(200, {"cursor" => 1, "events" => []});
    var again = env.onlyOpen().find("/piece/0?wait=") != null;
    env.replyOnly(200, Kit.silence(4000));
    var playing = io.played.size() == 1 && io.played[0] == 0;
    // while it plays the second piece is asked for ahead too, once
    var second = env.onlyOpen().find("/piece/1?wait=") != null;
    env.replyOnly(204, null);
    // the announcements follow: piece 0 is not fetched again, piece 1 is fetched as announced
    env.reply("/events", 200, {"cursor" => 4, "events" => [{"i" => 2, "state" => "speaking"}, {"i" => 3, "piece" => 0, "ms" => 1500}, {"i" => 4, "piece" => 1, "ms" => 1500}]});
    var next = env.onlyOpen();
    var announced = next.find("/piece/1") != null && next.find("wait=") == null;
    env.replyOnly(200, Kit.silence(4000));
    // and the third is left to the events
    return ahead && between && again && playing && second && announced && io.played.size() == 2
        && env.onlyOpen().find("/events") != null;
}

(:test)
function inASessionsCallTheMicrophoneFollowsItsPhasesAndBackAsksForComputer(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    // Computer hands the call to a session, which waits: no turn starts by itself
    env.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "state" => "wake", "owner" => "session", "session" => "Notes"}]});
    var face = CallScreen.face(c);
    var waiting = c.inSession() && io.captures == 1 && !c.recording && face.who.equals("Notes") && face.headline.equals("Listening");
    // Start begins a turn there; the session's recording phase begins one by itself
    c.press();
    var byPress = io.captures == 2 && c.recording;
    env.replyOnly(200, {"cursor" => 2, "events" => []});
    c.chunk(Kit.silence(300));
    c.press();
    c.captureEnded();
    env.settleUntilEvents();
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 3, "state" => "recording", "owner" => "session", "session" => "Notes"}]});
    var byPhase = io.captures == 3 && c.recording;
    // Back: the microphone stops, the rest of the turn's audio goes without a press, then the back command
    c.chunk(Kit.silence(100));
    var cues = io.cues.size();
    c.back();
    var tapped = io.cues.size() == cues + 1 && io.cues[cues] == CallLogic.CUE_TAKEN && !c.recording;
    var waits = !env.asked("/command");
    c.captureEnded();
    var audio = env.onlyOpen();
    var unsent = audio.find("/audio?turn=3") != null && audio.find("end=") == null;
    env.replyOnly(200, {});
    var command = env.paramsOf("/command");
    var asked = command != null && (command["action"] as String).equals("back") && (command["back"] as Number) == 1;
    env.replyOnly(200, {});
    // the turn he left is over: the server hears that it is dropped
    var dropped = env.paramsOf("/command");
    var told = dropped != null && (dropped["action"] as String).equals("drop") && (dropped["id"] as Object?) instanceof String;
    env.replyOnly(200, {"turn" => "dropped"});
    env.reply("/events", 200, {"cursor" => 4, "events" => [{"i" => 4, "state" => "recording", "owner" => "session", "session" => "Notes"}]});
    var held = io.captures == 3;
    env.reply("/events", 200, {"cursor" => 5, "events" => [{"i" => 5, "state" => "listening", "owner" => "computer", "session" => null}]});
    // Computer has the call again and waits for Start
    return waiting && byPress && byPhase && tapped && waits && unsent && asked && told && held && !c.inSession() && io.captures == 3
        && !c.recording && CallScreen.face(c).who.equals("") && CallScreen.face(c).headline.equals("Ready");
}

(:test)
function afterThePressTheAudioWaitsAMomentForTheMicrophonesLastData(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.chunk(Kit.silence(300));
    env.clock = 1000;
    c.press();
    env.clock = 1250;
    c.tick();
    // the capture has not said it stopped: its last data may still come
    var held = env.inFlight() == 0;
    c.chunk(Kit.silence(100));
    c.captureEnded();
    var body = env.bodyOf("/audio");
    var whole = body != null && body.size() == 410;
    // a capture that never says so is not waited for long
    var env2 = new FakeEnv();
    var io2 = new FakeIo();
    var c2 = Kit.opened(env2, io2);
    c2.chunk(Kit.silence(300));
    env2.clock = 1000;
    c2.press();
    env2.clock = 1500;
    c2.tick();
    return held && whole && env2.onlyOpen().find("/audio") != null;
}

(:test)
function whenAnAnswerHasEndedItsOwnSignalSaysStartIsHisMove(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "state" => "wake", "owner" => "session", "session" => "Notes"}, {"i" => 3, "piece" => 0, "ms" => 1500}]});
    env.reply("/piece/0", 200, Kit.silence(4000));
    var before = io.cues.size();
    c.piecePlayed(0);
    c.playbackIdle();
    c.answerEnded();
    var buzzed = io.cues.size() == before + 1 && io.cues[before] == CallLogic.CUE_ANSWER_END && !c.recording;
    // with Computer the same signal, and no microphone until Start
    var env2 = new FakeEnv();
    var io2 = new FakeIo();
    var c2 = Kit.opened(env2, io2);
    Kit.turnSent(env2, c2);
    env2.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "piece" => 0, "ms" => 1500}, {"i" => 3, "state" => "listening"}]});
    env2.reply("/piece/0", 200, Kit.silence(4000));
    var before2 = io2.cues.size();
    c2.piecePlayed(0);
    c2.playbackIdle();
    c2.answerEnded();
    return buzzed && io2.cues.size() == before2 + 1 && io2.cues[before2] == CallLogic.CUE_ANSWER_END && !c2.recording
        && c2.press() && c2.recording;
}

(:test)
function triesOfAPieceAskedForAheadDoNotCountAgainstAnAnnouncedOne(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 1, "events" => [{"i" => 1, "state" => "generating"}]});
    // the piece asked for ahead fails five times, with the events asked in between
    for (var k = 1; k <= 5; k++) {
        if (!env.reply("/piece/0", 503, null)) {
            return false;
        }
        env.clock += 7000;
        c.tick();
        env.reply("/events", 200, {"cursor" => 1, "events" => []});
    }
    // then it is announced, and its first fetch fails once: it is tried again, not dropped
    env.replyOnly(204, null);
    env.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 2, "piece" => 0, "ms" => 1500}]});
    env.reply("/piece/0", 503, null);
    env.clock += 7000;
    c.tick();
    env.reply("/events", 200, {"cursor" => 2, "events" => []});
    env.clock += 7000;
    c.tick();
    return env.reply("/piece/0", 200, Kit.silence(4000)) && io.played.size() == 1;
}

(:test)
function everyPressTheWatchTakesBuzzes(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    // send: the two short buzzes, once the server has the turn
    c.chunk(Kit.silence(300));
    c.press();
    c.captureEnded();
    var notYet = io.cues.indexOf(CallLogic.CUE_SENT) < 0;
    env.settleUntilEvents();
    var sent = io.cues[io.cues.size() - 1] == CallLogic.CUE_SENT;
    env.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "piece" => 0, "ms" => 1500}]});
    env.reply("/piece/0", 200, Kit.silence(4000));
    // cut: the tap at once
    var before = io.cues.size();
    c.press();
    var cut = io.cues.size() == before + 1 && io.cues[before] == CallLogic.CUE_TAKEN && c.recording;
    // a send of a turn the microphone never filled: the tap, and nothing goes
    var env2 = new FakeEnv();
    var io2 = new FakeIo();
    Trace.lines = [];
    var c2 = new CallClient(io2.io(), env2);
    io2.client = c2;
    c2.start();
    c2.press();
    c2.captureEnded();
    var empty = io2.cues.size() == 1 && io2.cues[0] == CallLogic.CUE_TAKEN;
    // hang-up: the bye, and a press after it is not taken
    c.bye();
    var bye = io.cues[io.cues.size() - 1] == CallLogic.CUE_BYE;
    var count = io.cues.size();
    var refused = !c.press() && io.cues.size() == count;
    return notYet && sent && cut && empty && bye && refused;
}

(:test)
function startInAWaitingSessionTapsAndBackToComputerTapsOnce(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "state" => "wake", "owner" => "session", "session" => "Notes"}]});
    var before = io.cues.size();
    c.press();
    var speak = io.cues.size() == before + 1 && io.cues[before] == CallLogic.CUE_TAKEN && c.recording;
    c.back();
    var back = io.cues.size() == before + 2 && io.cues[before + 1] == CallLogic.CUE_TAKEN;
    // a second Back while the first is on its way does nothing, and Start waits for Computer too
    c.back();
    var pressed = c.press();
    return speak && back && io.cues.size() == before + 2 && !pressed && CallScreen.face(c).headline.equals("To Computer");
}

(:test)
function theServerEndingTheCallLetsWhatPlaysFinishThenSaysBye(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "piece" => 0, "ms" => 1500, "text" => "Bye."}]});
    env.reply("/piece/0", 200, Kit.silence(4000));
    c.noteGap(0, 0, false);
    io.busyNow = true;
    env.clock = 1000;
    c.tick();
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 3, "ended" => "idle"}]});
    // the goodbye still plays: no bye yet, no recording, no hang-up
    var playing = io.cues.indexOf(CallLogic.CUE_BYE) < 0 && !c.closed() && !c.recording && c.ending();
    io.busyNow = false;
    c.playbackIdle();
    c.answerEnded();
    var bye = io.cues.indexOf(CallLogic.CUE_BYE) >= 0 && c.closed() && env.onlyOpen().find("/c1") != null;
    env.replyOnly(200, {});
    // the hang-up is heard: the screen leaves for the menu
    var left = io.closedCalls == 1;
    // nothing playing: the end is at once
    var env2 = new FakeEnv();
    var io2 = new FakeIo();
    var c2 = Kit.opened(env2, io2);
    env2.clock = 6000;
    c2.tick();
    env2.reply("/events", 200, {"cursor" => 1, "events" => [{"i" => 1, "ended" => "idle"}]});
    return playing && bye && left && c2.closed() && io2.cues.indexOf(CallLogic.CUE_BYE) >= 0 && !c2.recording;
}

(:test)
function computersSentenceShowsWhileItsPiecePlaysAndASessionShowsOnlyItsName(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 4, "events" => [{"i" => 1, "heard" => "weather tomorrow"}, {"i" => 2, "state" => "speaking"},
        {"i" => 3, "piece" => 0, "ms" => 1500, "text" => "Rain from ten."}, {"i" => 4, "piece" => 1, "ms" => 1500, "text" => "Dry after two."}]});
    env.reply("/piece/0", 200, Kit.silence(4000));
    env.reply("/piece/1", 200, Kit.silence(4000));
    // the pieces are with the player, which has not started the first one
    var before = CallScreen.face(c).body;
    c.noteGap(0, 0, false);
    var first = CallScreen.face(c);
    c.piecePlayed(0);
    c.noteGap(1, 0, false);
    var second = CallScreen.face(c).body;
    // a piece without a sentence goes on with the one before; one whose event is late shows its own
    // sentence once the event comes
    c.noteGap(2, 0, false);
    var none = CallScreen.face(c).body;
    env.reply("/events", 200, {"cursor" => 5, "events" => [{"i" => 5, "piece" => 2, "ms" => 1500, "text" => "Wind from the west."}]});
    var late = CallScreen.face(c).body;
    env.reply("/piece/2", 200, Kit.silence(4000));
    // a session: its name and the state, no words of either side
    c.playbackIdle();
    env.settle();
    env.reply("/events", 200, {"cursor" => 8, "events" => [{"i" => 6, "heard" => "tell notes"}, {"i" => 7, "state" => "wake", "owner" => "session", "session" => "Notes"},
        {"i" => 8, "piece" => 3, "ms" => 1500}]});
    env.reply("/piece/3", 200, Kit.silence(4000));
    c.noteGap(3, 0, false);
    var session = CallScreen.face(c);
    return before.equals("Rain from ten. Dry after two.") && first.headline.equals("Speaking") && first.body.equals("Rain from ten.") && second.equals("Dry after two.")
        && none.equals("Dry after two.") && late.equals("Wind from the west.") && session.headline.equals("Speaking") && session.body.equals("")
        && session.who.equals("Notes");
}

(:test)
function aCallThatEndedWhileHeSpokeEndsWithTheByeAndNoNewTurn(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    // the server ended the call meanwhile: its audio route answers 404 before the events say why.
    // The microphone goes on, and nothing more goes to the call until the events have answered
    c.chunk(Kit.silence(2500));
    var cues = io.cues.size();
    env.reply("/audio", 404, {"detail" => "ended"});
    var held = c.recording && io.captures == 1 && env.onlyOpen().find("/events") != null;
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 3, "ended" => "idle"}]});
    return held && !c.recording && io.captures == 1 && io.cues.size() == cues + 1 && io.cues[cues] == CallLogic.CUE_BYE && c.closed();
}

(:test)
function theLastPiecesPlayedReportGoesBeforeAQuickReplysPress(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 1, "state" => "speaking"}, {"i" => 2, "piece" => 0, "ms" => 1500}, {"i" => 3, "state" => "listening"}]});
    env.reply("/piece/0", 200, Kit.silence(4000));
    env.settle();
    // the answer ends, he starts the next turn; the report goes before his short reply's press
    c.piecePlayed(0);
    c.playbackIdle();
    c.answerEnded();
    var idle = !c.recording;
    c.press();
    // the poll that was out when the answer ended comes back with nothing
    env.reply("/events", 200, {"cursor" => 3, "events" => []});
    var report = env.paramsOf("/events");
    var first = idle && report != null && (report["played"] as Number?) == 0 && c.recording;
    env.replyOnly(200, {"cursor" => 3, "events" => []});
    c.chunk(Kit.silence(300));
    c.press();
    c.captureEnded();
    return first && env.onlyOpen().find("&end=") != null;
}

(:test)
function aCallWithoutItsPhoneWaitsForItAndKeepsTheTurn(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    Trace.lines = [];
    env.phone = false;
    var c = new CallClient(io.io(), env);
    io.client = c;
    c.start();
    c.chunk(Kit.silence(2100));
    for (var t = 0; t <= 40; t++) {
        env.clock = t * 1000;
        c.tick();
    }
    var waited = c.stalled == null && c.recording && !env.asked("voice/call");
    env.phone = true;
    env.clock = 41000;
    c.tick();
    env.reply("voice/call", 201, {"call" => "c1"});
    var tapped = io.cues.indexOf(CallLogic.CUE_TAKEN) >= 0;
    // the turn recorded while waiting goes out once the call is up
    env.settle();
    return waited && tapped && env.audioBytes == 2100;
}

(:test)
function aLongHideSendsTheTurnBeingSpokenBeforeTheCallHangsUp(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.chunk(Kit.silence(2500));
    env.replyOnly(200, {});
    c.endAfterTurn();
    c.captureEnded();
    // the turn's press goes, and the call is still up until the server has it
    var pressed = env.onlyOpen().find("/command") != null && env.indexEnding("/c1") < 0;
    env.replyOnly(200, {});
    return pressed && env.indexEnding("/c1") >= 0;
}

(:test)
function aTurnSentForALongHideHangsUpAfterTwentySecondsWithoutAnAnswer(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.chunk(Kit.silence(2500));
    env.replyOnly(200, {});
    c.endAfterTurn();
    c.captureEnded();
    env.clock = 19000;
    c.tick();
    var waiting = env.indexEnding("/c1") < 0;
    env.clock = 21000;
    c.tick();
    env.replyOnly(200, {});
    c.tick();
    return waiting && env.indexEnding("/c1") >= 0;
}

(:test)
function aMicrophoneTheWatchStoppedMidTurnStartsAgainInTheSameTurn(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.chunk(Kit.silence(2500));
    env.replyOnly(200, {});
    // the app is hidden: the watch ends the capture with no press
    c.captureEnded();
    c.resumeMic();
    var again = io.captures == 2 && c.recording;
    // a second call does nothing while the new capture runs
    c.resumeMic();
    c.chunk(Kit.silence(2500));
    env.settle();
    return again && io.captures == 2 && env.audioBytes >= 5000 && env.indexOf("turn=1") >= 0 && env.indexOf("turn=2") < 0;
}

(:test)
function aGapAnswersNextSeqAsTheSimulatorHandsItOverAFloat(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.chunk(Kit.silence(2500));
    var first = env.onlyOpen().find("seq=0") != null;
    // the server has chunk 0 already: the watch asks where the turn stands and goes on from there
    env.replyOnly(409, null);
    var command = env.paramsOf("/command");
    var asked = command != null && (command["action"] as String).equals("turn") && (command["id"] as Object?) instanceof String;
    env.replyOnly(200, {"turn" => "open", "next_seq" => 1.0});
    c.chunk(Kit.silence(2500));
    return first && asked && c.recording && env.onlyOpen().find("seq=1") != null;
}

(:test)
function aPieceThatNeverArrivesIsCancelledAndTheAnswerGoesOn(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 1, "state" => "speaking"}, {"i" => 2, "piece" => 0, "ms" => 2000}]});
    // the phone never brings the piece; everything else is answered
    var crowded = false;
    for (var t = 250; t <= 40000; t += 250) {
        env.clock = t;
        c.tick();
        crowded = crowded || env.inFlight() > 1;
        if (env.onlyOpen().find("/events") != null) {
            env.reply("/events", 200, {"cursor" => 2, "events" => []});
        } else if (env.onlyOpen().find("/piece/") == null) {
            env.replyOnly(200, {});
        }
    }
    var asked = env.count("/piece/0");
    logger.debug("piece asks " + asked + ", cancels " + env.cancels + ", notice " + c.notice);
    // each request given up on was cancelled, the piece was given up after one try in each form, and
    // the call goes on; the server hears that the piece is done with
    return asked == 2 && env.count("as=json") == 1 && env.cancels == 2 && !crowded && !c.moreToPlay() && c.stalled == null
        && (env.asked("played=0") || env.reportedPlayed(0));
}

(:test)
function aPhoneThatStopsBringingBinaryAnswersIsAskedForJsonAndTheNextCallRemembers(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 1, "state" => "speaking"},
        {"i" => 2, "piece" => 0, "ms" => 2000, "text" => "One."}, {"i" => 3, "piece" => 1, "ms" => 2000, "text" => "Two."}]});
    // the binary answer never comes; the words show meanwhile
    var binary = env.asked("/piece/0") && !env.asked("as=json");
    var words = CallScreen.face(c).body;
    for (var t = 250; t <= 14000 && !env.asked("as=json"); t += 250) {
        env.clock = t;
        c.tick();
        if (env.onlyOpen().find("/events") != null) {
            env.reply("/events", 200, {"cursor" => 3, "events" => []});
        }
    }
    var swapped = env.asked("/piece/0?as=json");
    // "SGFsbG8=" is five bytes
    env.reply("/piece/0", 200, {"opus" => "SGFsbG8="});
    var played = io.played.size() == 1;
    env.settle();
    var stays = env.asked("/piece/1?as=json");
    logger.debug("binary " + binary + ", words " + words + ", swapped " + swapped + ", played " + played + ", stays " + stays
        + ", kept " + env.jsonForm);
    return binary && words.equals("One. Two.") && swapped && played && stays && env.jsonForm && c.notice == null;
}

(:test)
function onASlowLinkTheFirstPieceWaitsWhileMoreIsComing(logger as Logger) as Boolean {
    var held = [] as Array<Boolean>;
    // the request ahead of the answer comes back empty, on a good link and on a slow one
    var rtts = [2400, 4000] as Array<Number>;
    for (var i = 0; i < rtts.size(); i++) {
        var env = new FakeEnv();
        var c = Kit.opened(env, new FakeIo());
        Kit.turnSent(env, c);
        env.reply("/events", 200, {"cursor" => 1, "events" => [{"i" => 1, "state" => "generating"}]});
        env.clock += rtts[i];
        env.reply("/piece/0", 204, null);
        env.reply("/events", 200, {"cursor" => 1, "events" => []});
        env.clock += 1500;
        env.reply("/piece/0", 200, Kit.silence(11000));
        held.add(c.holdBack);
        held.add(c.moreComing());
        // nothing is behind it
        env.reply("/piece/1", 204, null);
        held.add(c.moreComing());
    }
    logger.debug("held " + held);
    return !held[0] && held[1] && !held[2] && held[3] && held[4] && !held[5];
}

(:test)
function wordsWhoseSoundIsLateShowInsteadOfTheSentencePlayedLast(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 1, "state" => "speaking"},
        {"i" => 2, "piece" => 0, "ms" => 2000, "text" => "One."}, {"i" => 3, "piece" => 1, "ms" => 2000, "text" => "Two."}]});
    env.reply("/piece/0", 200, Kit.silence(4000));
    c.noteGap(0, 0, false);
    var playing = CallScreen.face(c).body;
    // the first piece is over and the second has not come
    c.piecePlayed(0);
    c.playbackIdle();
    var late = CallScreen.face(c).body;
    env.reply("/piece/1", 200, Kit.silence(4000));
    c.noteGap(1, 0, false);
    var second = CallScreen.face(c).body;
    c.piecePlayed(1);
    c.playbackIdle();
    env.settle();
    // Computer goes on after some work, without a new turn of his
    env.reply("/events", 200, {"cursor" => 4, "events" => [{"i" => 4, "piece" => 2, "ms" => 2000, "text" => "Three."}]});
    var more = CallScreen.face(c).body;
    return playing.equals("One.") && late.equals("One. Two.") && second.equals("Two.") && more.equals("One. Two. Three.");
}

(:test)
function aServerWithoutTheJsonFormIsAskedForTheBinaryOne(logger as Logger) as Boolean {
    var env = new FakeEnv();
    env.jsonForm = true;
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 1, "state" => "speaking"}, {"i" => 2, "piece" => 0, "ms" => 2000}]});
    // the body is not JSON
    var json = env.reply("/piece/0?as=json", -400, null);
    env.clock = 5000;
    c.tick();
    env.settle();
    return json && env.count("as=json") == 1 && env.reply("/piece/0", 200, Kit.silence(4000)) && io.played.size() == 1 && !env.jsonForm;
}

(:test)
function anAnswerWhoseSoundIsLostEndsWithItsSignalAndItsWords(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 3, "events" => [{"i" => 1, "state" => "speaking"},
        {"i" => 2, "piece" => 0, "ms" => 2000, "text" => "One."}, {"i" => 3, "state" => "listening"}]});
    var before = io.cues.size();
    for (var t = 250; t <= 30000; t += 250) {
        env.clock = t;
        c.tick();
        if (env.onlyOpen().find("/events") != null) {
            env.reply("/events", 200, {"cursor" => 3, "events" => []});
        } else if (env.onlyOpen().find("/piece/") == null) {
            env.replyOnly(200, {});
        }
    }
    var face = CallScreen.face(c);
    return io.cues.size() == before + 1 && io.cues[before] == CallLogic.CUE_ANSWER_END
        && face.headline.equals("Ready") && face.body.equals("One.");
}

(:test)
function theWholeAnswerStaysOnScreenOnceItHasPlayedUntilTheNextTurnBegins(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 4, "events" => [{"i" => 1, "heard" => "weather tomorrow"}, {"i" => 2, "state" => "speaking"},
        {"i" => 3, "piece" => 0, "ms" => 1500, "text" => "Rain from ten."}, {"i" => 4, "piece" => 1, "ms" => 1500, "text" => "Dry after two."}]});
    env.reply("/piece/0", 200, Kit.silence(4000));
    env.reply("/piece/1", 200, Kit.silence(4000));
    c.noteGap(0, 0, false);
    var first = CallScreen.face(c);
    c.piecePlayed(0);
    c.noteGap(1, 0, false);
    var second = CallScreen.face(c);
    c.piecePlayed(1);
    c.playbackIdle();
    env.settle();
    env.reply("/events", 200, {"cursor" => 5, "events" => [{"i" => 5, "state" => "listening"}]});
    c.answerEnded();
    var idle = CallScreen.face(c);
    // the same sentence told again by a repeated event is not added twice
    env.settle();
    env.reply("/events", 200, {"cursor" => 6, "events" => [{"i" => 6, "piece" => 1, "ms" => 1500, "text" => "Dry after two."}]});
    var once = CallScreen.face(c).body.equals("Rain from ten. Dry after two.");
    // Start begins his turn, and the answer is gone from the screen
    c.press();
    var next = CallScreen.face(c);
    return first.body.equals("Rain from ten.") && !first.reading && second.body.equals("Dry after two.")
        && idle.headline.equals("Ready") && idle.reading && idle.body.equals("Rain from ten. Dry after two.")
        && idle.hint.equals("Start: speak") && once && next.headline.equals("Wait") && next.body.equals("") && !next.reading;
}

(:test)
function aMicrophoneThatFailedIsStillTriedAgainByItself(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    io.startResult = 2;
    var c = Kit.opened(env, io);
    var failed = !c.recording && io.captures == 0;
    io.startResult = 0;
    env.clock = 2500;
    c.tick();
    env.reply("/events", 200, {"cursor" => 1, "events" => [{"i" => 1, "state" => "listening"}]});
    env.clock = 5000;
    c.tick();
    return failed && io.captures == 1 && c.recording;
}

(:test)
function holdingUpWhileComputerThinksHandsTheCallOverAndSendsNoHangUp(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 1, "heard" => "add milk"}, {"i" => 2, "state" => "generating"}]});
    var before = io.cues.size();
    var taken = c.detach();
    var tapped = io.cues.size() == before + 1 && io.cues[before] == CallLogic.CUE_TAKEN && CallScreen.face(c).headline.equals("Detaching");
    // Start does nothing meanwhile, and a second hold neither
    var blocked = !c.press() && !c.detach();
    for (var i = 0; i < 5 && env.onlyOpen().find("/command") == null; i++) {
        env.replyOnly(200, {"cursor" => 2, "events" => []});
    }
    var command = env.paramsOf("/command");
    var sent = command != null && (command["action"] as String).equals("detach");
    var open = !c.closed() && io.closedCalls == 0;
    env.reply("/command", 200, {});
    var last = io.cues[io.cues.size() - 1];
    return taken && tapped && blocked && sent && open && last == CallLogic.CUE_DETACH && io.cues.indexOf(CallLogic.CUE_BYE) < 0
        && c.closed() && io.closedCalls == 1 && env.deletes() == 0 && env.count("/command") == 1
        && CallScreen.face(c).headline.equals("Detached");
}

(:test)
function holdingUpWhileHeSpeaksSendsTheTurnFirstAndThenHandsTheCallOver(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    c.chunk(Kit.silence(300));
    var before = io.cues.size();
    c.detach();
    // the microphone runs until it stops: no buzz into the recording
    var silent = io.cues.size() == before && c.detaching;
    c.captureEnded();
    var audio = env.onlyOpen();
    var turnFirst = audio.find("/audio") != null && audio.find("&end=") != null && !env.asked("/command");
    env.replyOnly(200, {"next_seq" => 1, "turn" => "pressed"});
    var sentBuzz = io.cues.indexOf(CallLogic.CUE_SENT) >= 0;
    for (var i = 0; i < 5 && env.onlyOpen().find("/command") == null; i++) {
        env.replyOnly(200, {"cursor" => 0, "events" => []});
    }
    var command = env.paramsOf("/command");
    var then = command != null && (command["action"] as String).equals("detach");
    env.reply("/command", 200, {});
    // the server has the turn: the next opening of Computer does not offer it again
    return silent && turnFirst && sentBuzz && then && c.closed() && Kept.waiting() == null && env.deletes() == 0
        && io.cues[io.cues.size() - 1] == CallLogic.CUE_DETACH;
}

(:test)
function aServerThatRefusesTheDetachKeepsTheCallAndSaysSo(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 1, "events" => [{"i" => 1, "state" => "generating"}]});
    c.detach();
    for (var i = 0; i < 5 && env.onlyOpen().find("/command") == null; i++) {
        env.replyOnly(200, {"cursor" => 1, "events" => []});
    }
    env.reply("/command", 422, {"detail" => "bad command"});
    var face = CallScreen.face(c);
    return !c.detaching && !c.closed() && io.cues[io.cues.size() - 1] == CallLogic.CUE_ERROR && face.foot.equals("Cannot detach")
        && face.body.equals(c.heard) && env.deletes() == 0;
}

(:test)
function aDetachTheServerNeverTakesLetsTheWatchLeaveWithTheErrorCue(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 1, "events" => [{"i" => 1, "state" => "generating"}]});
    var start = env.clock;
    c.detach();
    var waiting = c.detaching && !c.closed();
    // the link is bad: no answer comes, the clock passes the deadline
    env.clock = start + 11000;
    c.tick();
    return waiting && c.closed() && c.detached && c.unconfirmed && io.cues[io.cues.size() - 1] == CallLogic.CUE_ERROR
        && CallScreen.face(c).headline.equals("Not confirmed") && env.deletes() == 0;
}

(:test)
function theServerEndingTheCallWhileHeDetachesCountsAsDetached(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    // the events request is out: the detach waits behind it, and its answer says the call is over
    c.detach();
    env.reply("/events", 200, {"cursor" => 1, "events" => [{"i" => 1, "ended" => "detached"}]});
    return c.closed() && c.detached && io.cues.indexOf(CallLogic.CUE_BYE) < 0 && io.cues[io.cues.size() - 1] == CallLogic.CUE_DETACH
        && env.deletes() == 0;
}

(:test)
function backWhileDetachingHangsUpAsUsual(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    c.detach();
    c.bye();
    return c.closed() && !c.detached && io.cues[io.cues.size() - 1] == CallLogic.CUE_BYE && env.deletes() == 1
        && CallScreen.face(c).headline.equals("Hanging up");
}

(:test)
function aKeptTurnQuestionOrANoCallHasNothingToDetach(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    Trace.lines = [];
    var c = new CallClient(io.io(), env);
    io.client = c;
    // nothing was said and no call exists yet
    var nothing = !c.detach() && !c.detaching;
    // a session's call detaches too
    var env2 = new FakeEnv();
    var io2 = new FakeIo();
    var c2 = Kit.opened(env2, io2);
    Kit.turnSent(env2, c2);
    env2.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "state" => "wake", "owner" => "session", "session" => "Notes"}]});
    var session = c2.detach() && c2.detaching;
    return nothing && session;
}

(:test)
function aNoticeStandsUnderTheWordsHeReadsNotOverThem(logger as Logger) as Boolean {
    var env = new FakeEnv();
    var io = new FakeIo();
    var c = Kit.opened(env, io);
    Kit.turnSent(env, c);
    env.reply("/events", 200, {"cursor" => 2, "events" => [{"i" => 1, "state" => "generating"}, {"i" => 2, "heard" => "Will it rain tonight"}]});
    c.say("Volume 60");
    var face = CallScreen.face(c);
    return face.headline.equals("Thinking") && face.said && face.body.equals("Will it rain tonight") && face.foot.equals("Volume 60");
}
