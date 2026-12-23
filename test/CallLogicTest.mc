import Toybox.Lang;
import Toybox.Test;

(:test)
function backoffGrowsAndStopsAtTheCeiling(logger as Logger) as Boolean {
    return CallLogic.backoff(1) == 500 && CallLogic.backoff(3) == 2000 && CallLogic.backoff(5) == 8000
        && CallLogic.backoff(40) == 8000 && CallLogic.backoff(0) == 500;
}

(:test)
function onlyTransportAndServerErrorsAreRetried(logger as Logger) as Boolean {
    return CallLogic.retryable(-104) && CallLogic.retryable(-101) && CallLogic.retryable(-300)
        && CallLogic.retryable(503) && CallLogic.retryable(429)
        && !CallLogic.retryable(400) && !CallLogic.retryable(404) && !CallLogic.retryable(422);
}

(:test)
function traceKeepsAFixedNumberOfLines(logger as Logger) as Boolean {
    Trace.lines = [];
    Trace.dropped = 0;
    Trace.reported = 0;
    for (var i = 0; i < Trace.MAX_LINES + 5; i++) {
        Trace.add("x", {"i" => i});
    }
    var kept = Trace.lines.size() == Trace.MAX_LINES && Trace.dropped == 5 && (Trace.lines[0]["i"] as Number) == 0
        && (Trace.lines[Trace.KEEP_FIRST]["i"] as Number) == Trace.KEEP_FIRST + 5;
    var batch = Trace.batch(20);
    Trace.confirm(20);
    var rest = Trace.lines.size() == Trace.MAX_LINES - 20 && Trace.dropped == 0;
    Trace.lines = [];
    return kept && batch.size() == 21 && rest;
}

(:test)
function theTurnSignalsAreBuzzesThatDiffer(logger as Logger) as Boolean {
    var speak = CallLogic.buzz(CallLogic.CUE_YOUR_TURN);
    var sent = CallLogic.buzz(CallLogic.CUE_SENT);
    var error = CallLogic.buzz(CallLogic.CUE_ERROR);
    // one short buzz to speak, two short ones (with a pause) when sent, one long one for an error
    return speak.size() == 1 && sent.size() == 3 && sent[1][0] == 0 && sent[0][1] < 200 && error.size() == 1
        && error[0][1] > 4 * speak[0][1];
}

(:test)
function whatARunKeptLeadsTheNextRunsLogOnce(logger as Logger) as Boolean {
    Trace.lines = [];
    Trace.add("old", null);
    Trace.keep();
    // the next run: a line of its own exists before the kept ones are read
    Trace.lines = [];
    Trace.add("new", null);
    Trace.restore();
    var order = Trace.lines.size() == 3 && (Trace.lines[0]["ev"] as String).equals("old")
        && (Trace.lines[1]["ev"] as String).equals("stored_end") && (Trace.lines[2]["ev"] as String).equals("new");
    Trace.restore();
    var once = Trace.lines.size() == 3;
    // a run that sent everything leaves nothing behind, also where an earlier run had
    Trace.add("unsent", null);
    Trace.keep();
    Trace.lines = [];
    Trace.keep();
    Trace.restore();
    var nothing = Trace.lines.size() == 0;
    return order && once && nothing;
}

(:test)
function eachPressNamesItsBuzz(logger as Logger) as Boolean {
    // what Start does, by the state it meets
    var none = CallLogic.pressAction(true, true, true, true, true) == CallLogic.PRESS_NONE;
    var retry = CallLogic.pressAction(false, true, false, false, false) == CallLogic.PRESS_RETRY;
    var send = CallLogic.pressAction(false, false, true, true, false) == CallLogic.PRESS_SEND;
    var cut = CallLogic.pressAction(false, false, false, true, false) == CallLogic.PRESS_CUT;
    var waits = CallLogic.pressAction(false, false, false, false, true) == CallLogic.PRESS_NONE;
    var speak = CallLogic.pressAction(false, false, false, false, false) == CallLogic.PRESS_SPEAK;
    // the tap is one buzz, well under the length of "speak"; "kept" is one buzz well over it, and
    // shorter than the error's
    var tap = CallLogic.buzz(CallLogic.CUE_TAKEN);
    var kept = CallLogic.buzz(CallLogic.CUE_KEPT);
    var distinct = tap.size() == 1 && tap[0][1] * 2 < CallLogic.buzz(CallLogic.CUE_YOUR_TURN)[0][1]
        && kept.size() == 1 && kept[0][1] >= 3 * CallLogic.buzz(CallLogic.CUE_YOUR_TURN)[0][1]
        && kept[0][1] < CallLogic.buzz(CallLogic.CUE_ERROR)[0][1] && CallLogic.cueName(CallLogic.CUE_KEPT).equals("kept");
    return none && retry && send && cut && waits && speak && distinct;
}

(:test)
function theDetachBuzzIsALongOneAndAShortOne(logger as Logger) as Boolean {
    var detach = CallLogic.buzz(CallLogic.CUE_DETACH);
    var bye = CallLogic.buzz(CallLogic.CUE_BYE);
    // long then short, which neither the kept buzz (one long) nor the bye (short, short, long) is
    return detach.size() == 3 && detach[0][1] > detach[2][1] * 2 && detach[1][0] == 0 && detach.size() != bye.size()
        && CallLogic.cueName(CallLogic.CUE_DETACH).equals("detached");
}

(:test)
function theAnswerEndBuzzIsNotAnyOtherBuzz(logger as Logger) as Boolean {
    var end = CallLogic.buzz(CallLogic.CUE_ANSWER_END);
    var all = [CallLogic.CUE_SENT, CallLogic.CUE_YOUR_TURN, CallLogic.CUE_ERROR, CallLogic.CUE_BYE, CallLogic.CUE_TAKEN,
        CallLogic.CUE_KEPT, CallLogic.CUE_DETACH];
    var distinct = true;
    for (var i = 0; i < all.size(); i++) {
        var other = CallLogic.buzz(all[i]);
        var same = other.size() == end.size();
        for (var j = 0; same && j < end.size(); j++) {
            same = other[j][0] == end[j][0] && other[j][1] == end[j][1];
        }
        distinct = distinct && !same;
    }
    // three very short buzzes: nothing like the single one that says the microphone is live
    return distinct && end.size() == 5 && end[0][1] * 2 < CallLogic.buzz(CallLogic.CUE_YOUR_TURN)[0][1]
        && CallLogic.cueName(CallLogic.CUE_ANSWER_END).equals("answer");
}
