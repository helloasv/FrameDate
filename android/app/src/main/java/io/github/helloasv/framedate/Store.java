package io.github.helloasv.framedate;

import android.content.*;
import android.util.AtomicFile;
import java.io.*;
import java.time.*;
import java.util.*;
import org.json.*;

public final class Store {
  final Context context;
  JSONObject data;
  boolean readOnly;
  boolean newerSchema;
  String error = "";
  String rawSource;

  Store(Context c) {
    context = c;
    try {
      AtomicFile f = new AtomicFile(new File(c.getFilesDir(), "events.json"));
      if (f.getBaseFile().exists() || new File(f.getBaseFile() + ".bak").exists()) {
        rawSource = new String(f.readFully(), java.nio.charset.StandardCharsets.UTF_8);
        data = new JSONObject(rawSource);
      } else data = new JSONObject("{\"schemaVersion\":1,\"events\":[],\"settings\":{}}");
      newerSchema = data.optInt("schemaVersion", 1) > 1;
      validate(data);
      readOnly = data.getInt("schemaVersion") > 1;
    } catch (Exception e) {
      readOnly = true;
      error = "Storage needs recovery: " + e.getMessage();
      try {
        data = new JSONObject("{\"schemaVersion\":1,\"events\":[],\"settings\":{}}");
      } catch (Exception ignored) {
      }
    }
  }

  static void validate(JSONObject root) throws Exception {
    if (root.getInt("schemaVersion") < 1) throw new Exception("Unsupported schema");
    JSONArray a = root.getJSONArray("events");
    if (a.length() > 10000) throw new Exception("Too many events");
    Set<String> ids = new HashSet<>();
    for (int i = 0; i < a.length(); i++) {
      JSONObject e = a.getJSONObject(i);
      if (e.getString("id").isEmpty() || !ids.add(e.getString("id")))
        throw new Exception("Duplicate ID");
      if (e.getString("title").trim().isEmpty()) throw new Exception("Missing title");
      DateMath.parse(e.getString("date"));
      if (!Arrays.asList("feb28", "mar1", "skip").contains(e.optString("leap", "feb28")))
        throw new Exception("Leap policy");
    }
    JSONObject settings = root.getJSONObject("settings");
    String zone = settings.optString("timezone", "device");
    ZoneId.of(zone.equals("device") ? ZoneId.systemDefault().getId() : zone);
  }

  String exportSource() {
    return readOnly && rawSource != null ? rawSource : data.toString();
  }

  JSONObject settings() {
    return data.optJSONObject("settings");
  }

  String pref(String k, String d) {
    return settings().optString(k, d);
  }

  boolean flag(String k) {
    return settings().optBoolean(k, false);
  }

  void pref(String k, Object v) throws Exception {
    JSONObject old = new JSONObject(data.toString());
    try {
      settings().put(k, v);
      save();
    } catch (Exception ex) {
      data = old;
      throw ex;
    }
  }

  void save() throws Exception {
    if (readOnly) throw new Exception("Read-only: export your data before recovery");
    validate(data);
    File current = new File(context.getFilesDir(), "events.json");
    if (current.exists()) {
      AtomicFile previous = new AtomicFile(new File(context.getFilesDir(), "events.previous.json"));
      FileOutputStream copy = null;
      try {
        copy = previous.startWrite();
        try (InputStream input = new FileInputStream(current)) {
          byte[] bytes = new byte[8192];
          int n;
          while ((n = input.read(bytes)) != -1) copy.write(bytes, 0, n);
        }
        previous.finishWrite(copy);
      } catch (Exception ex) {
        if (copy != null) previous.failWrite(copy);
        throw ex;
      }
    }
    AtomicFile f = new AtomicFile(new File(context.getFilesDir(), "events.json"));
    FileOutputStream out = null;
    try {
      out = f.startWrite();
      out.write(data.toString(2).getBytes(java.nio.charset.StandardCharsets.UTF_8));
      f.finishWrite(out);
    } catch (Exception e) {
      if (out != null) f.failWrite(out);
      throw e;
    }
  }

  void replace(JSONObject incoming) throws Exception {
    validate(incoming);
    if (incoming.getInt("schemaVersion") != 1)
      throw new Exception("Newer schema cannot be imported");
    if (newerSchema)
      throw new Exception("Newer existing schema is protected; export before using a newer app");
    boolean wasReadOnly = readOnly;
    if (readOnly) preserveRecoveryBytes();
    readOnly = false;
    JSONObject old = data;
    data = incoming;
    try {
      save();
      error = "";
      rawSource = null;
    } catch (Exception e) {
      data = old;
      readOnly = wasReadOnly;
      throw e;
    }
  }

  private void preserveRecoveryBytes() throws IOException {
    File damaged = new File(context.getFilesDir(), "events.json");
    if (!damaged.exists()) return;
    File recovery =
        new File(context.getFilesDir(), "events.recovery-" + System.currentTimeMillis() + ".json");
    try (InputStream input = new FileInputStream(damaged);
        FileOutputStream output = new FileOutputStream(recovery)) {
      byte[] buffer = new byte[8192];
      int count;
      while ((count = input.read(buffer)) != -1) output.write(buffer, 0, count);
      output.getFD().sync();
    }
  }

  ZoneId zone() {
    return "device".equals(pref("timezone", "device"))
        ? ZoneId.systemDefault()
        : ZoneId.of(pref("timezone", "device"));
  }

  LocalDate today() {
    return LocalDate.now(zone());
  }

  ArrayList<JSONObject> events() {
    ArrayList<JSONObject> r = new ArrayList<>();
    JSONArray a = data.optJSONArray("events");
    for (int i = 0; i < a.length(); i++) r.add(a.optJSONObject(i));
    r.sort(
        (a1, b) -> {
          int p = Boolean.compare(b.optBoolean("pinned"), a1.optBoolean("pinned"));
          if (p != 0) return p;
          return target(a1).compareTo(target(b));
        });
    return r;
  }

  LocalDate target(JSONObject e) {
    return DateMath.target(
        DateMath.parse(e.optString("date")),
        e.optBoolean("annual"),
        e.optString("leap", "feb28"),
        today());
  }

  String count(JSONObject e, boolean en) {
    long n = DateMath.days(today(), target(e));
    return n == 0
        ? (en ? "Today" : "今天")
        : (n > 0 ? (en ? "In " : "还有 ") : (en ? "Since " : "已过 "))
            + Math.abs(n)
            + (en ? " days" : " 天");
  }

  void put(JSONObject e) throws Exception {
    JSONObject old = new JSONObject(data.toString());
    try {
      JSONArray a = data.getJSONArray("events");
      for (int i = 0; i < a.length(); i++)
        if (a.getJSONObject(i).getString("id").equals(e.getString("id"))) {
          a.put(i, e);
          save();
          return;
        }
      a.put(e);
      save();
    } catch (Exception ex) {
      data = old;
      throw ex;
    }
  }

  void delete(String id) throws Exception {
    JSONObject old = new JSONObject(data.toString());
    try {
      JSONArray a = data.getJSONArray("events");
      for (int i = 0; i < a.length(); i++)
        if (a.getJSONObject(i).getString("id").equals(id)) {
          a.remove(i);
          break;
        }
      save();
    } catch (Exception ex) {
      data = old;
      throw ex;
    }
  }
}
