package com.sablesit.bhakti;

/**
 * Low-precision astronomy for Panchang. A line-by-line port of
 * backend/panchang/astro.mjs; the golden tests require identical results.
 * StrictMath (fdlibm) is used so sin/tan/acos match the JavaScript engine.
 * All instants are milliseconds since the Unix epoch (UTC), as doubles.
 */
public final class Astro {
    private Astro() {}

    private static final double RAD = Math.PI / 180;
    private static final double DAY_MS = 86400000.0;
    private static final double MEAN_RATE = 12.19; // degrees per day, mean

    public static double norm(double d) {
        return ((d % 360) + 360) % 360;
    }

    private static double wrap180(double d) {
        return ((((d + 180) % 360) + 360) % 360) - 180;
    }

    private static double centuries(double ms) {
        return (ms / DAY_MS + 2440587.5 - 2451545) / 36525;
    }

    /** Lahiri ayanamsa in degrees. */
    public static double ayanamsa(double ms) {
        return 23.853 + 1.396 * centuries(ms);
    }

    // {D, M, M', F, coefficient in 1e-6 degrees}
    private static final int[][] MOON_TERMS = {
        {0, 0, 1, 0, 6288774}, {2, 0, -1, 0, 1274027}, {2, 0, 0, 0, 658314}, {0, 0, 2, 0, 213618},
        {0, 1, 0, 0, -185116}, {0, 0, 0, 2, -114332}, {2, 0, -2, 0, 58793}, {2, -1, -1, 0, 57066},
        {2, 0, 1, 0, 53322}, {2, -1, 0, 0, 45758}, {0, 1, -1, 0, -40923}, {1, 0, 0, 0, -34720},
        {0, 1, 1, 0, -30383}, {2, 0, 0, -2, 15327}, {0, 0, 1, 2, -12528}, {0, 0, 1, -2, 10980},
        {4, 0, -1, 0, 10675}, {0, 0, 3, 0, 10034}, {4, 0, -2, 0, 8548}, {2, 1, -1, 0, -7888},
        {2, 1, 0, 0, -6766}, {1, 0, -1, 0, -5163}, {1, 1, 0, 0, 4987}, {2, -1, 1, 0, 4036},
        {2, 0, 2, 0, 3994}, {4, 0, 0, 0, 3861}, {2, 0, -3, 0, 3665}, {0, 1, -2, 0, -2689},
        {2, 0, -1, 2, -2602}, {2, -1, -2, 0, 2390}, {1, 0, 1, 0, -2348}, {2, -2, 0, 0, 2236},
        {0, 1, 2, 0, -2120}, {0, 2, 0, 0, -2069}, {2, -2, -1, 0, 2048}, {2, 0, 1, -2, -1773},
        {2, 0, 0, 2, -1595}, {4, -1, -1, 0, 1215}, {0, 0, 2, 2, -1110}, {3, 0, -1, 0, -892},
        {2, 1, 1, 0, -810}, {4, -1, -2, 0, 759}, {0, 2, -1, 0, -713}, {2, 2, -1, 0, -700},
        {2, 1, -2, 0, 691}, {2, -1, 0, -2, 596}, {4, 0, 1, 0, 549}, {0, 0, 4, 0, 537},
        {4, -1, 0, 0, 520}, {1, 0, -2, 0, -487},
    };

    public static double moonTropical(double ms) {
        double t = centuries(ms);
        double t2 = t * t;
        double lp = 218.3164477 + 481267.88123421 * t - 0.0015786 * t2;
        double d = norm(297.8501921 + 445267.1114034 * t - 0.0018819 * t2);
        double m = norm(357.5291092 + 35999.0502909 * t - 0.0001536 * t2);
        double mp = norm(134.9633964 + 477198.8675055 * t + 0.0087414 * t2);
        double f = norm(93.272095 + 483202.0175233 * t - 0.0036539 * t2);
        double e = 1 - 0.002516 * t - 0.0000074 * t2;
        double sum = 0;
        for (int[] term : MOON_TERMS) {
            double arg = (term[0] * d + term[1] * m + term[2] * mp + term[3] * f) * RAD;
            int am = Math.abs(term[1]);
            double ef = am == 1 ? e : am == 2 ? e * e : 1;
            sum += term[4] * ef * StrictMath.sin(arg);
        }
        sum += 3958 * StrictMath.sin((119.75 + 131.849 * t) * RAD)
            + 1962 * StrictMath.sin((lp - f) * RAD)
            + 318 * StrictMath.sin((53.09 + 479264.29 * t) * RAD);
        return norm(lp + sum / 1e6);
    }

    public static double sunTropical(double ms) {
        double t = centuries(ms);
        double l0 = 280.46646 + 36000.76983 * t;
        double m = (357.52911 + 35999.05029 * t) * RAD;
        double c = (1.914602 - 0.004817 * t) * StrictMath.sin(m)
            + 0.019993 * StrictMath.sin(2 * m) + 0.000290 * StrictMath.sin(3 * m);
        double omega = (125.04 - 1934.136 * t) * RAD;
        return norm(l0 + c - 0.00569 - 0.00478 * StrictMath.sin(omega));
    }

    public static double moonSidereal(double ms) {
        return norm(moonTropical(ms) - ayanamsa(ms));
    }

    public static double sunSidereal(double ms) {
        return norm(sunTropical(ms) - ayanamsa(ms));
    }

    /** Moon-minus-sun longitude, 0..360. 12 degrees = one tithi. */
    public static double elongation(double ms) {
        return norm(moonTropical(ms) - sunTropical(ms));
    }

    /** Finds the instant near guessMs when elongation equals target degrees. */
    public static double solveElongation(double target, double guessMs) {
        double t = guessMs;
        for (int i = 0; i < 14; i++) {
            double err = wrap180(elongation(t) - target);
            t -= (err / MEAN_RATE) * DAY_MS;
        }
        return t;
    }

    /** Instant when the current tithi ends. */
    public static double tithiEnd(double ms) {
        double e = elongation(ms);
        double target = ((Math.floor(e / 12) + 1) * 12) % 360;
        double guess = ms + ((((target - e) % 360) + 360) % 360 / MEAN_RATE) * DAY_MS;
        return solveElongation(target, guess);
    }

    public static double previousNewMoon(double ms) {
        return solveElongation(0, ms - (elongation(ms) / MEAN_RATE) * DAY_MS);
    }

    public static double nextNewMoon(double ms) {
        return solveElongation(0, previousNewMoon(ms) + 29.53 * DAY_MS);
    }

    /** UTC milliseconds of 00:00 UTC on the given calendar date. */
    public static double utcMs(int year, int month, int day) {
        return java.time.LocalDate.of(year, month, day).toEpochDay() * DAY_MS;
    }

    public record SunTimes(double sunrise, double sunset) {}

    /** NOAA sunrise/sunset for a local calendar date; results are UTC ms. */
    public static SunTimes sunriseSunset(int year, int month, int day, double lat, double lon) {
        double base = utcMs(year, month, day);
        return new SunTimes(sunEvent(base, lat, lon, true), sunEvent(base, lat, lon, false));
    }

    private static double sunEvent(double base, double lat, double lon, boolean rising) {
        double tMs = base + (720 - 4 * lon) * 60000; // local solar noon, first guess
        for (int i = 0; i < 4; i++) {
            double t = centuries(tMs);
            double l0 = norm(280.46646 + 36000.76983 * t) * RAD;
            double m = (357.52911 + 35999.05029 * t) * RAD;
            double ecc = 0.016708634 - 0.000042037 * t;
            double eps = (23.4393 - 0.013 * t) * RAD;
            double y = StrictMath.pow(StrictMath.tan(eps / 2), 2);
            double eqTime = 4 / RAD * (y * StrictMath.sin(2 * l0) - 2 * ecc * StrictMath.sin(m)
                + 4 * ecc * y * StrictMath.sin(m) * StrictMath.cos(2 * l0)
                - 0.5 * y * y * StrictMath.sin(4 * l0) - 1.25 * ecc * ecc * StrictMath.sin(2 * m));
            double lam = sunTropical(tMs) * RAD;
            double decl = StrictMath.asin(StrictMath.sin(eps) * StrictMath.sin(lam));
            double latR = lat * RAD;
            double cosHa = StrictMath.cos(90.833 * RAD) / (StrictMath.cos(latR) * StrictMath.cos(decl))
                - StrictMath.tan(latR) * StrictMath.tan(decl);
            double ha = StrictMath.acos(Math.max(-1, Math.min(1, cosHa))) / RAD;
            double minutes = 720 - 4 * lon - eqTime + (rising ? -4 * ha : 4 * ha);
            tMs = base + minutes * 60000;
        }
        return tMs;
    }
}
