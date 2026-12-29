package io.github.helloasv.framedate;

import java.time.*;
import java.time.temporal.ChronoUnit;

public final class DateMath {
  public static LocalDate parse(String s) {
    if (s == null || !s.matches("[0-9]{4}-[0-9]{2}-[0-9]{2}"))
      throw new IllegalArgumentException("YYYY-MM-DD required");
    LocalDate d = LocalDate.parse(s);
    if (d.getYear() < 1 || d.getYear() > 9999) throw new IllegalArgumentException("Date range");
    return d;
  }

  public static LocalDate anniversary(LocalDate date, int year, String leap) {
    if (date.getMonthValue() == 2 && date.getDayOfMonth() == 29 && !Year.isLeap(year))
      return "mar1".equals(leap) || "skip".equals(leap)
          ? LocalDate.of(year, 3, 1)
          : LocalDate.of(year, 2, 28);
    return date.withYear(year);
  }

  public static LocalDate target(LocalDate date, boolean annual, String leap, LocalDate today) {
    if (!annual || today.isBefore(date)) return date;
    int y = today.getYear();
    for (; y <= 9999; y++) {
      if ("skip".equals(leap)
          && date.getMonthValue() == 2
          && date.getDayOfMonth() == 29
          && !Year.isLeap(y)) continue;
      LocalDate t = anniversary(date, y, leap);
      if (!t.isBefore(today) && !t.isBefore(date)) return t;
    }
    throw new IllegalArgumentException("Date range");
  }

  public static long days(LocalDate from, LocalDate to) {
    return ChronoUnit.DAYS.between(from, to);
  }

  public static int years(LocalDate date, LocalDate today, String leap) {
    int y = today.getYear() - date.getYear();
    return Math.max(0, y - (today.isBefore(anniversary(date, today.getYear(), leap)) ? 1 : 0));
  }
}
