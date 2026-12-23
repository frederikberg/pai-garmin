import Toybox.Graphics;
import Toybox.Lang;
import Toybox.Math;
import Toybox.System;
import Toybox.WatchUi;

// Text placement shared by the screens, as fractions of the screen so every round display fits.
module Draw {
    function background(dc as Graphics.Dc) as Void {
        dc.setColor(Graphics.COLOR_WHITE, Graphics.COLOR_BLACK);
        dc.clear();
    }

    // The small grey heading near the top edge.
    function title(dc as Graphics.Dc, text as String) as Void {
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * 14 / 100, Graphics.FONT_XTINY, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // The small grey line near the bottom edge.
    function hint(dc as Graphics.Dc, text as String) as Void {
        dc.setColor(Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
        dc.drawText(dc.getWidth() / 2, dc.getHeight() * 86 / 100, Graphics.FONT_XTINY, text,
            Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // Wrapped text centered in the band from top to bottom (percent of the height).
    function paragraph(dc as Graphics.Dc, text as String, top as Number, bottom as Number) as Void {
        var width = dc.getWidth() * 70 / 100;
        var area = new WatchUi.TextArea({
            :text => text,
            :color => Graphics.COLOR_WHITE,
            :font => [Graphics.FONT_SMALL, Graphics.FONT_XTINY],
            :locX => (dc.getWidth() - width) / 2,
            :locY => dc.getHeight() * top / 100,
            :width => width,
            :height => dc.getHeight() * (bottom - top) / 100,
            :justification => Graphics.TEXT_JUSTIFY_CENTER
        });
        area.draw(dc);
    }

    // The text broken into lines no wider than width in the font, at the spaces; a word wider than a line
    // is cut where it no longer fits.
    function wrap(dc as Graphics.Dc, text as String, font as Graphics.FontType, width as Number) as Array<String> {
        var lines = [] as Array<String>;
        var line = "";
        var rest = text;
        while (rest.length() > 0) {
            var at = rest.find(" ");
            var word = at == null ? rest : rest.substring(0, at) as String;
            rest = at == null ? "" : rest.substring(at + 1, null) as String;
            if (word.length() == 0) {
                continue;
            }
            var joined = line.length() > 0 ? line + " " + word : word;
            if (dc.getTextWidthInPixels(joined, font) <= width) {
                line = joined;
                continue;
            }
            if (line.length() > 0) {
                lines.add(line);
            }
            line = word;
            while (line.length() > 1 && dc.getTextWidthInPixels(line, font) > width) {
                var n = line.length() - 1;
                while (n > 1 && dc.getTextWidthInPixels(line.substring(0, n) as String, font) > width) {
                    n -= 1;
                }
                lines.add(line.substring(0, n) as String);
                line = line.substring(n, null) as String;
            }
        }
        if (line.length() > 0) {
            lines.add(line);
        }
        return lines;
    }

    // The text broken into lines for a round screen: each line is as wide as the screen is at its own
    // height, with gap pixels left to the edge (a ring), for lines of the given height from top down.
    // The middle of the screen holds more than its top and bottom; a word wider than its line has the
    // line to itself.
    function wrapRound(dc as Graphics.Dc, text as String, font as Graphics.FontType, top as Number, height as Number, gap as Number) as Array<String> {
        var lines = [] as Array<String>;
        var line = "";
        var rest = text;
        while (rest.length() > 0) {
            var at = rest.find(" ");
            var word = at == null ? rest : rest.substring(0, at) as String;
            rest = at == null ? "" : rest.substring(at + 1, null) as String;
            if (word.length() == 0) {
                continue;
            }
            var joined = line.length() > 0 ? line + " " + word : word;
            var room = widthAt(dc, top + lines.size() * height + height / 2, height) - gap;
            if (line.length() == 0 || dc.getTextWidthInPixels(joined, font) <= room) {
                line = joined;
            } else {
                lines.add(line);
                line = word;
            }
        }
        if (line.length() > 0) {
            lines.add(line);
        }
        return lines;
    }

    // The text cut into sentences: a word that ends in a full stop, an exclamation or a question mark
    // closes one.
    function sentences(text as String) as Array<String> {
        var out = [] as Array<String>;
        var current = "";
        var rest = text;
        while (rest.length() > 0) {
            var at = rest.find(" ");
            var word = at == null ? rest : rest.substring(0, at) as String;
            rest = at == null ? "" : rest.substring(at + 1, null) as String;
            if (word.length() == 0) {
                continue;
            }
            current = current.length() > 0 ? current + " " + word : word;
            var last = word.substring(word.length() - 1, word.length()) as String;
            if (last.equals(".") || last.equals("!") || last.equals("?")) {
                out.add(current);
                current = "";
            }
        }
        if (current.length() > 0) {
            out.add(current);
        }
        return out;
    }

    // The text in pages of at most rows lines, each sentence starting on a line of its own. A page
    // ends where a sentence ends when the next sentence would not fit on it, unless that sentence
    // is longer than a page itself; only such a sentence is broken, at a line.
    function pages(dc as Graphics.Dc, text as String, font as Graphics.FontType, width as Number, rows as Number) as Array<Array<String>> {
        var out = [] as Array<Array<String>>;
        var page = [] as Array<String>;
        var all = sentences(text);
        for (var i = 0; i < all.size(); i++) {
            var lines = wrap(dc, all[i], font, width);
            if (page.size() > 0 && page.size() + lines.size() > rows && lines.size() <= rows) {
                out.add(page);
                page = [] as Array<String>;
            }
            for (var j = 0; j < lines.size(); j++) {
                if (page.size() >= rows) {
                    out.add(page);
                    page = [] as Array<String>;
                }
                page.add(lines[j]);
            }
        }
        if (page.size() > 0 || out.size() == 0) {
            out.add(page);
        }
        return out;
    }

    // Small dots on the left edge, one per page, the current one filled; x is the percent of the width
    // they stand at.
    function dots(dc as Graphics.Dc, count as Number, current as Number, x as Number) as Void {
        if (count < 2) {
            return;
        }
        var left = dc.getWidth() * x / 100;
        var step = dc.getHeight() * 6 / 100;
        var y0 = dc.getHeight() / 2 - step * (count - 1) / 2;
        for (var i = 0; i < count; i++) {
            dc.setColor(i == current ? Graphics.COLOR_WHITE : Graphics.COLOR_LT_GRAY, Graphics.COLOR_TRANSPARENT);
            if (i == current) {
                dc.fillCircle(left, y0 + i * step, 5);
            } else {
                dc.drawCircle(left, y0 + i * step, 4);
            }
        }
    }

    // Text centred on y (percent of the height) in the first font whose width fits the round
    // screen at that height, or the last one when none does.
    function fitted(dc as Graphics.Dc, y as Number, text as String, fonts as Array<Graphics.FontType>) as Void {
        var cy = dc.getHeight() * y / 100;
        var font = fonts[fonts.size() - 1];
        for (var i = 0; i < fonts.size(); i++) {
            if (dc.getTextWidthInPixels(text, fonts[i]) <= widthAt(dc, cy, dc.getFontHeight(fonts[i]))) {
                font = fonts[i];
                break;
            }
        }
        dc.drawText(dc.getWidth() / 2, cy, font, text, Graphics.TEXT_JUSTIFY_CENTER | Graphics.TEXT_JUSTIFY_VCENTER);
    }

    // How wide a line of text centred on cy can be without touching the edge of the screen.
    function widthAt(dc as Graphics.Dc, cy as Number, lineHeight as Number) as Number {
        var round = System.getDeviceSettings().screenShape == System.SCREEN_SHAPE_ROUND;
        return chord(dc.getWidth(), dc.getHeight(), round, cy, lineHeight);
    }

    // On a round screen the narrower of the line's top and bottom chord, less a small margin.
    function chord(width as Number, height as Number, round as Boolean, cy as Number, lineHeight as Number) as Number {
        var margin = width * 6 / 100;
        if (!round) {
            return width - 2 * margin;
        }
        var r = width / 2.0;
        var dy = (cy - height / 2.0).abs() + lineHeight / 2.0;
        if (dy >= r) {
            return 0;
        }
        return (2 * Math.sqrt(r * r - dy * dy)).toNumber() - 2 * margin;
    }
}
