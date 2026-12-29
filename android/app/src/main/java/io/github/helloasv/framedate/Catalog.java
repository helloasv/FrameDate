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
    try {
      File f = new File(c.getFilesDir(), "catalog.json");
      byte[] bytes;
      try (InputStream in =
          f.exists() ? new FileInputStream(f) : c.getAssets().open("catalog.json")) {
        bytes = MainActivity.read(in, 1024 * 1024);
      }
      root = new JSONObject(new String(bytes, java.nio.charset.StandardCharsets.UTF_8));
      validate(root);
    } catch (Exception e) {
      try (InputStream in = safeAsset(c)) {
        root =
            new JSONObject(
                new String(
                    MainActivity.read(in, 1024 * 1024), java.nio.charset.StandardCharsets.UTF_8));
      } catch (Exception ex) {
        root = new JSONObject();
      }
    }
  }

  static InputStream safeAsset(Context c) throws IOException {
    return c.getAssets().open("catalog.json");
  }

  static void validate(JSONObject r) throws Exception {
    if (r.getInt("version") != 1) throw new Exception("Unsupported catalog");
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
