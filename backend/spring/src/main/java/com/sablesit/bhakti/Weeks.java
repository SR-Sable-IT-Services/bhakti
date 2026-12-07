package com.sablesit.bhakti;

import java.time.DayOfWeek;
import java.time.LocalDate;

/** Weeks run Monday..Sunday; a weekly forecast is keyed by its Monday. */
public final class Weeks {
    private Weeks() {}

    public static String addDays(String date, int n) {
        return LocalDate.parse(date).plusDays(n).toString();
    }

    /** The Monday on or before date. */
    public static String weekStartOf(String date) {
        LocalDate d = LocalDate.parse(date);
        return d.minusDays(d.getDayOfWeek().getValue() - DayOfWeek.MONDAY.getValue()).toString();
    }

    public static String weekEndOf(String weekStart) {
        return addDays(weekStart, 6);
    }
}
