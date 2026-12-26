import Toybox.Graphics;
import Toybox.Lang;

// What the Computer screen shows at one moment. Two faces with the same key draw the same picture,
// so the screen is drawn again only when the key changes.
class Face {
    var headline as String = "";
    var color as Graphics.ColorType = Graphics.COLOR_WHITE;
    // what was heard or is being said, in Computer's call
    var body as String = "";
    // the body is Computer's whole answer, read while the call waits for Start
    var reading as Boolean = false;
    // the body is what Computer's call hears or says right now, shown whole in the same place
    var said as Boolean = false;
    // the session the call is with, in a session's call
    var who as String = "";
    var hint as String = "";
    var foot as String = "";

    function key() as String {
        return headline + "|" + color + "|" + body + "|" + reading + "|" + said + "|" + who + "|" + hint + "|" + foot;
    }
}

// The call's state as one word in one colour: grey while the watch is not ready, green when he can
// speak, yellow while his turn is on its way or the answer is made, orange while the watch keeps a
// turn the server does not have yet, blue while the answer plays, red when something stopped. In Computer's call the words heard
// and spoken show under it, and once the answer has played the whole of it, until the next turn begins; in a session's call
// only the session's name does.
module CallScreen {
    function face(c as CallClient) as Face {
        var f = new Face();
        var fatal = c.fatal;
        var stalled = c.stalled;
        var session = c.inSession();
        if (session) {
            f.who = c.sessionTitle.length() > 0 ? c.sessionTitle : "Session";
        }
        if (c.closed() || c.ending()) {
            f.headline = c.unconfirmed ? "Not confirmed" : (c.detached ? "Detached" : "Hanging up");
            f.color = Graphics.COLOR_LT_GRAY;
        } else if (fatal != null) {
            f.headline = "Unavailable";
            f.color = Graphics.COLOR_RED;
            f.body = fatal;
        } else if (stalled != null && !c.recording) {
            f.headline = "Not listening";
            f.color = Graphics.COLOR_RED;
            f.body = stalled;
            f.hint = "Start: try again";
        } else if (c.asking) {
            // a kept turn waits for his word; nothing is recorded meanwhile
            f.headline = "Kept turn";
            f.color = Graphics.COLOR_ORANGE;
            f.body = c.keptLabel();
            f.foot = "Start: send";
            f.hint = "Back: drop";
        } else if (c.leaving()) {
            // Back in a session's call: the call goes back to Computer
            f.headline = "To Computer";
            f.color = Graphics.COLOR_LT_GRAY;
        } else if (c.detaching && !c.kept) {
            // Up was held: the turn goes first, then the call is handed over
            f.headline = "Detaching";
            f.color = Graphics.COLOR_YELLOW;
            f.hint = "Back: hang up";
        } else if (c.recording && !c.micLive) {
            // the microphone has not delivered yet: nothing he says now is recorded
            f.headline = "Wait";
            f.color = Graphics.COLOR_LT_GRAY;
        } else if (c.recording) {
            f.headline = "Speak";
            f.color = Graphics.COLOR_GREEN;
            f.body = session ? "" : c.done;
            f.hint = "Start: send";
        } else if (c.kept) {
            // he pressed, and the turn is on the watch until the server has it
            f.headline = "Kept";
            f.color = Graphics.COLOR_ORANGE;
            f.body = "Goes when the link is back";
        } else if (!c.hasCall()) {
            f.headline = "Connecting";
            f.color = Graphics.COLOR_LT_GRAY;
        } else if (c.sending()) {
            f.headline = "Sending";
            f.color = Graphics.COLOR_YELLOW;
        } else if (c.engine.equals("speaking") || c.playbackActive) {
            f.headline = "Speaking";
            f.color = Graphics.COLOR_BLUE;
            // until the first sentence plays, what is known of the answer shows, and until then his
            // question, so the screen is never empty while the sound is late
            f.body = session ? "" : (c.spoken.length() > 0 ? c.spoken : (c.answerText.length() > 0 ? c.answerText : c.heard));
            f.said = !session;
            f.hint = "Start: interrupt";
        } else if (c.engine.equals("generating")) {
            f.headline = "Thinking";
            f.color = Graphics.COLOR_YELLOW;
            f.body = session ? "" : c.heard;
            f.said = !session;
            f.hint = "Start: interrupt";
        } else {
            // a session that waits for what comes, or Computer once its answer has played: the microphone
            // is off until Start, and the answer stays to be read
            f.headline = session ? "Listening" : "Ready";
            if (!session) {
                f.body = c.answerText.length() > 0 ? c.answerText : c.done;
                f.reading = f.body.length() > 0;
            }
            f.hint = "Start: speak";
        }
        var notice = c.notice;
        var words = f.reading || f.said;
        if (notice != null && !words) {
            // a notice is short-lived and says what just happened: it goes over the name and the
            // short text of a state
            f.body = notice;
        }
        var keeping = c.keepingS();
        if (c.asking) {
            return f;
        }
        f.foot = keeping > 0 ? "no link · keeping " + (keeping / 60) + ":" + (keeping % 60).format("%02d") : c.linkTrouble();
        if (notice != null && words) {
            // beside words he reads it stands under them, never over them
            f.foot = notice;
        }
        return f;
    }
}
