package io.github.helloasv.framedate;

import android.content.*;
import android.graphics.*;
import java.io.*;
import java.time.*;
import java.util.*;
import org.json.*;

final class Catalog {
  JSONObject root;
  final Context context;

  Catalog(Context c) {
    context = c;
    JSONObject bundled = null, cached = null;
    try (InputStream in = safeAsset(c)) {
      bundled = read(in);
    } catch (Exception ignored) {
    }
    // AtomicFile may recover an interrupted write when opening for reading.
    // Share the refresh lock even for widget reads.
    synchronized (Catalog.class) {
      try (InputStream in =
          new android.util.AtomicFile(new File(c.getFilesDir(), "catalog.json")).openRead()) {
        cached = read(in);
      } catch (Exception ignored) {
      }
    }
    root = preferred(bundled, cached);
    if (root == null) root = new JSONObject();
  }

  static JSONObject read(InputStream in) throws Exception {
    return new JSONObject(new String(MainActivity.read(in, 1024 * 1024),
        java.nio.charset.StandardCharsets.UTF_8));
  }

  // Missing editions are legacy; trailing zero components are equivalent.
  // Compare digit strings to avoid overflowing on untrusted edition components.
  static int compareEdition(String left, String right) {
    if (left.isEmpty() || right.isEmpty())
      return left.isEmpty() ? (right.isEmpty() ? 0 : -1) : 1;
    String[] a = left.split("\\."), b = right.split("\\.");
    for (int i = 0; i < Math.max(a.length, b.length); i++) {
      String x = (i < a.length ? a[i] : "0").replaceFirst("^0+(?!$)", "");
      String y = (i < b.length ? b[i] : "0").replaceFirst("^0+(?!$)", "");
      int order = Integer.compare(x.length(), y.length());
      if (order == 0) order = x.compareTo(y);
      if (order != 0) return order;
    }
    return 0;
  }

  static JSONObject validOrNull(JSONObject candidate) {
    try {
      validate(candidate);
      return candidate;
    } catch (Exception ignored) {
      return null;
    }
  }

  static JSONObject preferred(JSONObject bundled, JSONObject cached) {
    bundled = validOrNull(bundled);
    cached = validOrNull(cached);
    if (bundled == null) return cached;
    if (cached == null) return bundled;
    return compareEdition(cached.optString("edition"), bundled.optString("edition")) > 0
        ? cached : bundled;
  }

  static InputStream safeAsset(Context c) throws IOException {
    return c.getAssets().open("catalog.json");
  }

  static void validate(JSONObject r) throws Exception {
    if (r.getInt("version") != 1) throw new Exception("Unsupported catalog");
    if (r.has("edition") && (!(r.get("edition") instanceof String)
        || !r.getString("edition").matches("[0-9]+(\\.[0-9]+)*")))
      throw new Exception("Invalid catalog edition");
    JSONArray a = r.getJSONArray("cards");
    if (a.length() < 1 || a.length() > 5000) throw new Exception("Invalid cards");
    for (int i = 0; i < a.length(); i++) {
      JSONObject x = a.getJSONObject(i);
      for (String k : new String[] {"id", "tag", "zh", "en", "by"})
        if (x.getString(k).length() > 4000) throw new Exception("Text too long");
      if (x.getInt("art") < 0 || x.getInt("art") > 7) throw new Exception("Invalid artwork");
    }
    r.getJSONObject("days");
  }

  String region(Store store) {
    String selection = store.pref("region", "auto");
    JSONObject countries = root.optJSONObject("days");
    if (!selection.equals("auto"))
      return countries != null && countries.has(selection) ? selection : "none";
    JSONObject zones = root.optJSONObject("zones");
    String code = zones == null ? "" : zones.optString(store.zone().getId());
    if (code.isEmpty() && store.pref("timezone", "device").equals("device"))
      code = Locale.getDefault().getCountry();
    return countries != null && countries.has(code) ? code : "none";
  }

  JSONObject day(Store s, LocalDate d) {
    JSONObject regions = root.optJSONObject("days");
    JSONObject days = regions == null ? null : regions.optJSONObject(region(s));
    return days == null ? null : days.optJSONObject(d.toString());
  }

  JSONObject select(Store s, LocalDate d) {
    JSONArray a = root.optJSONArray("cards");
    if (a == null || a.length() == 0) return new JSONObject();
    ArrayList<String> tags = new ArrayList<>();
    JSONObject day = day(s, d);
    if (day != null) tags.add(day.optString("tag"));
    for (JSONObject e : s.events())
      if (DateMath.target(
              DateMath.parse(e.optString("date")),
              e.optBoolean("annual"),
              e.optString("leap", "feb28"),
              d)
          .equals(d)) {
        tags.add("anniversary");
        break;
      }
    JSONObject tomorrow = day(s, d.plusDays(1));
    if (tomorrow != null && "exam".equals(tomorrow.optString("kind"))) tags.add("exam-eve");
    String tomorrowMood = s.pref("tomorrowMood", "");
    tags.add(
        d.toString().equals(s.pref("tomorrowMoodDate", "")) && !tomorrowMood.isEmpty()
            ? tomorrowMood
            : s.pref("mood", ""));
    JSONObject forecast = s.settings().optJSONObject("forecast");
    String weather = forecast == null ? "" : forecast.optString(d.toString());
    String manual = s.pref("weather", "");
    tags.add(manual.isEmpty() ? weather : manual);
    for (String tag : tags) {
      ArrayList<JSONObject> found = new ArrayList<>();
      if (tag.isEmpty()) continue;
      for (int i = 0; i < a.length(); i++)
        if (tag.equals(a.optJSONObject(i).optString("tag"))) found.add(a.optJSONObject(i));
      if (!found.isEmpty()) return found.get((int) Math.floorMod(d.toEpochDay(), found.size()));
    }
    JSONObject picks = root.optJSONObject("picks");
    String pick = picks == null ? "" : picks.optString(d.toString());
    for (int i = 0; i < a.length(); i++)
      if (pick.equals(a.optJSONObject(i).optString("id"))) return a.optJSONObject(i);
    ArrayList<JSONObject> everyday = new ArrayList<>();
    for (int i = 0; i < a.length(); i++)
      if ("everyday".equals(a.optJSONObject(i).optString("tag"))) everyday.add(a.optJSONObject(i));
    return everyday.isEmpty()
        ? a.optJSONObject(0)
        : everyday.get((int) Math.floorMod(d.toEpochDay(), everyday.size()));
  }

  Bitmap art(int index) {
    try (InputStream in = context.getAssets().open(index < 4 ? "poetry.webp" : "season.webp")) {
      Bitmap atlas = BitmapFactory.decodeStream(in);
      int w = atlas.getWidth() / 2, h = atlas.getHeight() / 2, n = index % 4;
      return Bitmap.createBitmap(atlas, (n % 2) * w, (n / 2) * h, w, h);
    } catch (Exception e) {
      return null;
    }
  }
}
