import Toybox.Graphics;
import Toybox.WatchUi;
import Toybox.System;
import Toybox.Time;
import Toybox.Time.Gregorian;
import Toybox.ActivityMonitor;
import Toybox.Sensor;
import Toybox.Position;
import Toybox.SensorHistory;
import Toybox.Math;

// Design 2: Zeichnung in 280-px-Koordinaten (wie design2.html), auf die echte Displaygröße skaliert.
class EnduroFaceView extends WatchUi.WatchFace {
    const WHITE = 0xFFFFFF;
    const GREY = 0x888888;
    const TRACK = 0x2A2A2A;
    const RING = 0x444444;
    const RED = 0xFF3B30;
    const ORANGE = 0xFF9500;
    const BLUE = 0x4DA3FF;
    const GREEN = 0x34C759;
    const RING_R = 100;

    var _s = 1.0;

    function initialize() {
        WatchFace.initialize();
    }

    function p(v) {
        return (v * _s).toNumber();
    }

    function pw(v) {
        var x = p(v);
        return x < 1 ? 1 : x;
    }

    // Punkt auf der Kreisbahn, Winkel im Uhrzeigersinn ab 12 Uhr (Grad)
    function ringPoint(deg) {
        var r = deg * Math.PI / 180.0;
        return [p(140 + RING_R * Math.sin(r)), p(140 - RING_R * Math.cos(r))];
    }

    function pad2(n) {
        return n < 10 ? "0" + n.toString() : n.toString();
    }

    function onUpdate(dc) {
        _s = dc.getWidth() / 280.0;
        dc.setColor(WHITE, Graphics.COLOR_BLACK);
        dc.clear();

        var now = Time.now();
        var clock = System.getClockTime();
        var tzHours = clock.timeZoneOffset / 3600.0;
        var hourNow = clock.hour + clock.min / 60.0;

        // Sonne und Mond, Daten
        var pos = Position.getInfo().position;
        var times = (pos != null) ? sunTimes(pos.toDegrees(), now, tzHours) : null;
        var bb = bodyBattery();
        var info = ActivityMonitor.getInfo();
        var hr = Sensor.getInfo().heartRate;
        var stats = System.getSystemStats();

        // Kreisbahn (eine Bahn für alles)
        dc.setColor(0x161616, Graphics.COLOR_BLACK);
        dc.setPenWidth(1);
        dc.drawCircle(p(140), p(140), p(RING_R));

        // Body Battery: Bahn 8–10 Uhr, Füllung nach Wert
        dc.setColor(TRACK, Graphics.COLOR_BLACK);
        dc.setPenWidth(pw(4));
        dc.drawArc(p(140), p(140), p(RING_R), Graphics.ARC_COUNTER_CLOCKWISE, 150, 210);
        if (bb != null) {
            dc.setColor(WHITE, Graphics.COLOR_BLACK);
            dc.drawArc(p(140), p(140), p(RING_R), Graphics.ARC_CLOCKWISE, 210, 210 - 60.0 * bb / 100.0);
        }

        // Sonne: Bogen 10–2 Uhr, Punkt = aktuelle Tagesposition
        dc.setColor(RING, Graphics.COLOR_BLACK);
        dc.setPenWidth(pw(1.5));
        dc.drawArc(p(140), p(140), p(RING_R), Graphics.ARC_CLOCKWISE, 146, 34);
        if (times != null) {
            var frac = (hourNow - times[0]) / (times[1] - times[0]);
            if (frac < 0) { frac = 0; }
            if (frac > 1) { frac = 1; }
            var dot = ringPoint(304 + frac * 112);
            dc.setColor(WHITE, Graphics.COLOR_BLACK);
            dc.fillCircle(dot[0], dot[1], pw(2.5));
        }

        // Mond: Bogen 4–8 Uhr
        dc.setColor(RING, Graphics.COLOR_BLACK);
        dc.drawArc(p(140), p(140), p(RING_R), Graphics.ARC_COUNTER_CLOCKWISE, 214, 326);

        // Sonnenauf-/untergang
        if (times != null) {
            dc.setColor(WHITE, Graphics.COLOR_BLACK);
            dc.drawText(p(72), p(100), Graphics.FONT_XTINY, fmtHour(times[0]), Graphics.TEXT_JUSTIFY_CENTER);
            dc.drawText(p(208), p(100), Graphics.FONT_XTINY, fmtHour(times[1]), Graphics.TEXT_JUSTIFY_CENTER);
        }
        drawSunIcon(dc, 72, 82, true);
        drawSunIcon(dc, 208, 82, false);

        // Datum mit blauer KW, rechtsbündig
        var kw = "KW " + pad2(isoWeek(now, tzHours));
        var kwW = dc.getTextWidthInPixels(kw, Graphics.FONT_TINY);
        dc.setColor(WHITE, Graphics.COLOR_BLACK);
        dc.drawText(p(208) - kwW, p(120), Graphics.FONT_TINY, dayDate(now, tzHours) + " · ", Graphics.TEXT_JUSTIFY_RIGHT);
        dc.setColor(BLUE, Graphics.COLOR_BLACK);
        dc.drawText(p(208), p(120), Graphics.FONT_TINY, kw, Graphics.TEXT_JUSTIFY_RIGHT);

        // Uhrzeit zentral, rechtsbündig
        dc.setColor(WHITE, Graphics.COLOR_BLACK);
        dc.drawText(p(208), p(156), Graphics.FONT_NUMBER_MEDIUM,
            pad2(clock.hour) + ":" + pad2(clock.min), Graphics.TEXT_JUSTIFY_RIGHT);

        // Body Battery: Blitz und Wert
        drawBolt(dc, 62, 126, 8, WHITE);
        dc.setColor(WHITE, Graphics.COLOR_BLACK);
        dc.drawText(p(68), p(146), Graphics.FONT_XTINY, bb != null ? bb.toString() : "--", Graphics.TEXT_JUSTIFY_CENTER);

        // Akku: klein, grün, unter der Uhrzeit
        var bat = stats.battery;
        dc.setColor(GREEN, Graphics.COLOR_BLACK);
        dc.setPenWidth(1);
        dc.drawRectangle(p(184), p(161), p(16), p(9));
        dc.fillRectangle(p(201), p(164), p(2), p(3));
        dc.fillRectangle(p(185.5), p(162.5), p(11.3 * bat / 100.0), p(6));
        dc.setColor(GREY, Graphics.COLOR_BLACK);
        dc.drawText(p(204), p(169), Graphics.FONT_XTINY, bat.toNumber().toString() + "%", Graphics.TEXT_JUSTIFY_LEFT);

        // Mondphase
        drawMoon(dc, 140, 240, 6, now);

        // Werte mit Symbolen: Puls (rot), Schritte, Gesamtkalorien (orange)
        dc.setColor(RED, Graphics.COLOR_BLACK);
        drawHeart(dc, 80, 190, 12);
        dc.setColor(WHITE, Graphics.COLOR_BLACK);
        dc.drawText(p(80), p(212), Graphics.FONT_SMALL, hr != null ? hr.toString() : "--", Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(WHITE, Graphics.COLOR_BLACK);
        drawFoot(dc, 140, 190, 12);
        dc.drawText(p(140), p(212), Graphics.FONT_SMALL, thousands(info.steps), Graphics.TEXT_JUSTIFY_CENTER);

        dc.setColor(ORANGE, Graphics.COLOR_BLACK);
        drawFlame(dc, 200, 190, 12);
        dc.setColor(WHITE, Graphics.COLOR_BLACK);
        dc.drawText(p(200), p(212), Graphics.FONT_SMALL, thousands(info.calories), Graphics.TEXT_JUSTIFY_CENTER);
    }

    function thousands(n) {
        if (n == null) { return "--"; }
        if (n < 1000) { return n.toString(); }
        return (n / 1000).toString() + "." + (n % 1000 < 100 ? "0" : "") + (n % 1000 < 10 ? "0" : "") + (n % 1000).toString();
    }

    function fmtHour(h) {
        var hh = h.toNumber();
        var mm = ((h - hh) * 60).toNumber();
        return pad2(hh) + ":" + pad2(mm);
    }

    function bodyBattery() {
        if (Toybox has :SensorHistory && SensorHistory has :getBodyBatteryHistory) {
            var it = SensorHistory.getBodyBatteryHistory({:period => 1, :order => SensorHistory.ORDER_NEWEST_FIRST});
            if (it != null) {
                var smp = it.next();
                if (smp != null && smp.data != null) {
                    return smp.data.toNumber();
                }
            }
        }
        return null;
    }

    // Sonnenauf/-untergang in Ortszeit (Stunden), NOAA-Näherung. null, wenn Sonne nicht auf-/untergeht.
    function sunTimes(loc, now, tzHours) {
        var localSec = now.value() + System.getClockTime().timeZoneOffset;
        var y = Gregorian.info(now, Time.FORMAT_SHORT).year;
        var jan1 = Gregorian.moment({:year => y, :month => 1, :day => 1}).value();
        var n = (localSec - jan1) / 86400.0 + 1.0;
        var decl = -23.44 * Math.cos(2 * Math.PI * (n + 10) / 365.0) * Math.PI / 180.0;
        var b = 2 * Math.PI * (n - 81) / 364.0;
        var eot = 9.87 * Math.sin(2 * b) - 7.53 * Math.cos(b) - 1.5 * Math.sin(b);
        var latR = loc[0] * Math.PI / 180.0;
        var cosH = (Math.cos(90.833 * Math.PI / 180.0) - Math.sin(latR) * Math.sin(decl)) / (Math.cos(latR) * Math.cos(decl));
        if (cosH > 1 || cosH < -1) { return null; }
        var halfDay = Math.acos(cosH) * 180.0 / Math.PI / 15.0;
        var noon = 12.0 - loc[1] / 15.0 - eot / 60.0;
        var rise = (noon - halfDay + tzHours + 48) % 24;
        var set = (noon + halfDay + tzHours + 48) % 24;
        return [rise, set];
    }

    // Kalenderwoche (ISO), Montag = Wochenstart
    function isoWeek(now, tzHours) {
        var localDays = ((now.value() + System.getClockTime().timeZoneOffset) / 86400).toNumber();
        var info = Gregorian.info(now, Time.FORMAT_SHORT);
        var wd = info.day_of_week == 1 ? 7 : info.day_of_week - 1;
        var thuSec = (localDays + 4 - wd) * 86400;
        var thuYear = Gregorian.info(new Time.Moment(thuSec), Time.FORMAT_SHORT).year;
        var jan1 = Gregorian.moment({:year => thuYear, :month => 1, :day => 1}).value();
        return (thuSec - jan1) / 604800 + 1;
    }

    function dayDate(now, tzHours) {
        var info = Gregorian.info(now, Time.FORMAT_SHORT);
        var names = ["SO", "MO", "DI", "MI", "DO", "FR", "SA"];
        return names[info.day_of_week - 1] + " " + pad2(info.day) + "." + pad2(info.month) + ".";
    }

    // Mondphase: Beleuchtungsanteil f, zunehmend = rechts beleuchtet
    function drawMoon(dc, cx, cy, R, now) {
        var cyc = 29.530588853;
        var ageDays = (now.value() + 631065600 - 947182440) / 86400.0;
        var age = ageDays - cyc * Math.floor(ageDays / cyc);
        var f = (1 - Math.cos(2 * Math.PI * age / cyc)) / 2;
        var waxing = age < cyc / 2;
        var rx = R * (1 - 2 * f).abs();
        var sgn = f > 0.5 ? -1 : 1;

        dc.setColor(0x333333, Graphics.COLOR_BLACK);
        dc.fillCircle(p(cx), p(cy), p(R));

        var pts = [];
        for (var t = -90; t <= 90; t += 10) {
            var a = t * Math.PI / 180.0;
            pts.add([p(cx + R * Math.cos(a)), p(cy + R * Math.sin(a))]);
        }
        for (var u = 90; u >= -90; u -= 10) {
            var a = u * Math.PI / 180.0;
            pts.add([p(cx + sgn * rx * Math.cos(a)), p(cy + R * Math.sin(a))]);
        }
        if (!waxing) {
            for (var i = 0; i < pts.size(); i++) {
                pts[i] = [2 * p(cx) - pts[i][0], pts[i][1]];
            }
        }
        dc.setColor(WHITE, Graphics.COLOR_BLACK);
        dc.fillPolygon(pts);
    }

    function drawSunIcon(dc, cx, cy, rising) {
        dc.setColor(WHITE, Graphics.COLOR_BLACK);
        dc.setPenWidth(pw(1.2));
        dc.drawArc(p(cx), p(cy + 2), p(5), Graphics.ARC_COUNTER_CLOCKWISE, 0, 180);
        dc.drawLine(p(cx - 7), p(cy + 2), p(cx + 7), p(cy + 2));
        var tip = rising ? cy - 8 : cy - 2;
        var base = rising ? cy - 2 : cy - 8;
        dc.fillPolygon([[p(cx), p(tip)], [p(cx - 3), p(base)], [p(cx + 3), p(base)]]);
    }

    function drawHeart(dc, cx, cy, r) {
        dc.fillCircle(p(cx - r * 0.5), p(cy - r * 0.2), p(r * 0.55));
        dc.fillCircle(p(cx + r * 0.5), p(cy - r * 0.2), p(r * 0.55));
        dc.fillPolygon([[p(cx - r), p(cy - r * 0.1)], [p(cx + r), p(cy - r * 0.1)], [p(cx), p(cy + r)]]);
    }

    function drawFoot(dc, cx, cy, r) {
        dc.fillCircle(p(cx), p(cy + r * 0.2), p(r * 0.6));
        dc.fillCircle(p(cx - r * 0.6), p(cy - r * 0.7), p(r * 0.22));
        dc.fillCircle(p(cx - r * 0.2), p(cy - r * 0.95), p(r * 0.22));
        dc.fillCircle(p(cx + r * 0.3), p(cy - r * 0.95), p(r * 0.22));
        dc.fillCircle(p(cx + r * 0.7), p(cy - r * 0.7), p(r * 0.22));
    }

    function drawFlame(dc, cx, cy, r) {
        var pts = [[0, -1], [0.5, -0.3], [0.9, 0.2], [0.6, 0.9], [0, 1], [-0.6, 0.9], [-0.9, 0.2], [-0.5, -0.3]];
        var out = [];
        for (var i = 0; i < pts.size(); i++) {
            out.add([p(cx + pts[i][0] * r), p(cy + pts[i][1] * r)]);
        }
        dc.fillPolygon(out);
    }

    function drawBolt(dc, cx, cy, r, color) {
        var pts = [[0.3, -1], [-0.6, 0.1], [0, 0.1], [-0.3, 1], [0.6, -0.2], [0, -0.2]];
        var out = [];
        for (var i = 0; i < pts.size(); i++) {
            out.add([p(cx + pts[i][0] * r), p(cy + pts[i][1] * r)]);
        }
        dc.setColor(color, Graphics.COLOR_BLACK);
        dc.fillPolygon(out);
    }
}
