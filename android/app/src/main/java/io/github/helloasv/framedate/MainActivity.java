package io.github.helloasv.framedate;

import android.app.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.graphics.*;
import android.graphics.drawable.*;
import android.net.Uri;
import android.os.*;
import android.view.*;
import android.widget.*;
import java.io.*;
import java.time.*;
import java.time.format.*;
import java.util.*;
import org.json.*;

public class MainActivity extends Activity {
  Store store;
  Catalog catalog;
  LinearLayout page;
  boolean en;
  LocalDate cardDate;
  JSONObject photoEvent;
  final int BG = 0xffe9edf1, INK = 0xff252b31, MUTED = 0xff718091, RED = 0xffdf613e;
  String exportJson;
  String visibleScreen = "home", visibleSignature = "";
  JSONObject visibleEvent;
  boolean followToday;
  final Handler dayHandler = new Handler(Looper.getMainLooper());
  final Runnable dayRefresh =
      new Runnable() {
        public void run() {
          refreshVisible(false);
          dayHandler.postDelayed(this, 15000);
        }
      };

  String dateSignature() {
    return store.today() + "|" + store.zone().getId();
  }

  void refreshVisible(boolean force) {
    if (store == null || (!force && visibleSignature.equals(dateSignature()))) return;
    visibleSignature = dateSignature();
    if (visibleScreen.equals("daily")) daily(followToday ? store.today() : cardDate);
    else if (visibleScreen.equals("detail") && visibleEvent != null) detail(visibleEvent);
    else if (visibleScreen.equals("settings")) settings();
    else home();
    DateWidget.refresh(this);
    ReminderReceiver.schedule(this);
  }

  @Override
  protected void onPause() {
    dayHandler.removeCallbacks(dayRefresh);
    super.onPause();
  }

  public void onCreate(Bundle b) {
    super.onCreate(b);
    store = new Store(this);
    catalog = new Catalog(this);
    en = store.pref("language", "zh").equals("en");
    getWindow().setStatusBarColor(BG);
    getWindow().setNavigationBarColor(BG);
    home();
  }

  protected void onResume() {
    super.onResume();
    if (store != null) {
      refreshVisible(true);
      dayHandler.removeCallbacks(dayRefresh);
      dayHandler.postDelayed(dayRefresh, 15000);
      DateWidget.refresh(this);
      ReminderReceiver.schedule(this);
    }
  }

  String t(String zh, String english) {
    return en ? english : zh;
  }

  int dp(float n) {
    return (int) (n * getResources().getDisplayMetrics().density + .5f);
  }

  TextView text(String s, float size, int color) {
    TextView v = new TextView(this);
    v.setText(s);
    v.setTextSize(size);
    v.setTextColor(color);
    v.setPadding(dp(3), dp(6), dp(3), dp(6));
    return v;
  }

  GradientDrawable surface(int color, int radius) {
    GradientDrawable g = new GradientDrawable();
    g.setColor(color);
    g.setCornerRadius(dp(radius));
    g.setStroke(dp(1), 0x66ffffff);
    return g;
  }

  LinearLayout column() {
    LinearLayout l = new LinearLayout(this);
    l.setOrientation(1);
    return l;
  }

  void shell(String title) {
    getWindow().setStatusBarColor(BG);
    getWindow().setNavigationBarColor(BG);
    ScrollView scroll = new ScrollView(this);
    scroll.setFillViewport(true);
    scroll.setBackgroundColor(BG);
    page = column();
    page.setPadding(dp(23), dp(24), dp(23), dp(32));
    scroll.addView(page);
    scroll.setOnApplyWindowInsetsListener(
        (v, i) -> {
          v.setPadding(
              i.getSystemWindowInsetLeft(),
              i.getSystemWindowInsetTop(),
              i.getSystemWindowInsetRight(),
              i.getSystemWindowInsetBottom());
          return i;
        });
    setContentView(scroll);
    TextView h = text(title, 25, INK);
    h.setTypeface(null, 1);
    page.addView(h);
    if (store.readOnly)
      page.addView(
          text(
              store.error.isEmpty()
                  ? t("较新数据：只读，请先导出", "Newer data: read-only; export to recover")
                  : store.error,
              13,
              RED));
  }

  void button(LinearLayout into, String title, Runnable action) {
    TextView b = text(title, 15, INK);
    b.setGravity(Gravity.CENTER);
    b.setPadding(dp(14), dp(12), dp(14), dp(12));
    b.setBackground(surface(BG, 22));
    b.setElevation(dp(3));
    LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(-1, -2);
    p.setMargins(dp(2), dp(9), dp(2), dp(7));
    into.addView(b, p);
    b.setOnClickListener(v -> action.run());
  }

  void home() {
    visibleScreen = "home";
    visibleSignature = dateSignature();
    LocalDate today = store.today();
    ArrayList<JSONObject> list = store.events();
    shell(
        list.isEmpty()
            ? t("日帧", "FrameDate")
            : today.format(
                DateTimeFormatter.ofPattern(
                    en ? "dd MMM" : "M月d日", en ? Locale.UK : Locale.CHINA)));
    TextView title = (TextView) page.getChildAt(0);
    page.removeView(title);
    LinearLayout nav = new LinearLayout(this);
    nav.setGravity(Gravity.CENTER_VERTICAL);
    nav.addView(title, new LinearLayout.LayoutParams(0, -2, 1));
    page.addView(nav, 0);
    for (String label : new String[] {t("日签", "Daily card"), t("设置", "Settings")}) {
      TextView b = text(label, 14, INK);
      b.setGravity(Gravity.CENTER);
      b.setPadding(dp(16), dp(11), dp(16), dp(11));
      b.setMinHeight(dp(44));
      b.setBackground(surface(0xfff5f7f8, 22));
      b.setElevation(dp(3));
      LinearLayout.LayoutParams param = new LinearLayout.LayoutParams(-2, -2);
      param.setMarginStart(dp(10));
      nav.addView(b, param);
      b.setOnClickListener(
          v -> {
            if (label.equals(t("日签", "Daily card"))) daily(store.today());
            else settings();
          });
    }
    String region = regionLabel(catalog.region(store));
    if (list.isEmpty()) {
      DailyArt todayCard = new DailyArt(this, catalog.select(store, today), today);
      todayCard.setOnClickListener(v -> daily(today));
      LinearLayout.LayoutParams artParams = new LinearLayout.LayoutParams(-1, dp(490));
      artParams.setMargins(0, dp(23), 0, dp(12));
      page.addView(todayCard, artParams);
    } else {
      page.addView(text(today.getYear() + "  ·  " + region + "  ·  " + store.zone(), 12, MUTED));
      JSONObject day = catalog.day(store, today);
      if (day != null)
        page.addView(
            text(
                day.optString("name")
                    + ("workday".equals(day.optString("kind")) ? t(" · 补班", " · Working day") : ""),
                14,
                RED));
    }
    for (int i = 0; i < list.size(); i++) {
      JSONObject event = list.get(i);
      LinearLayout card = column();
      card.setPadding(dp(15), dp(13), dp(15), dp(13));
      card.setBackground(surface(BG, 23));
      card.setElevation(dp(5));
      LinearLayout.LayoutParams p = new LinearLayout.LayoutParams(-1, -2);
      p.setMargins(0, dp(12), 0, dp(5));
      page.addView(card, p);
      if (i == 0) {
        ImageView img = new ImageView(this);
        img.setScaleType(ImageView.ScaleType.CENTER_CROP);
        Bitmap bitmap = photo(event);
        if (bitmap == null)
          try (InputStream in = getAssets().open("sunrise.jpg")) {
            bitmap = BitmapFactory.decodeStream(in);
          } catch (Exception ignored) {
          }
        if (bitmap != null && !store.flag("privacy")) {
          img.setImageBitmap(bitmap);
          img.setClipToOutline(true);
          img.setBackground(surface(BG, 17));
          card.addView(img, new LinearLayout.LayoutParams(-1, dp(150)));
        }
        card.addView(new Ruler(this, event), new LinearLayout.LayoutParams(-1, dp(34)));
      }
      TextView name =
          text(
              store.flag("privacy")
                  ? t("私密日子", "Private day")
                  : (event.optBoolean("pinned") ? "⌖  " : "") + event.optString("title"),
              17,
              INK);
      name.setTypeface(null, 1);
      card.addView(name);
      card.addView(text(store.count(event, en), i == 0 ? 29 : 23, INK));
      if (!store.flag("privacy"))
        card.addView(
            text(
                event.optString("date")
                    + "  ·  "
                    + event.optString("category", t("生活", "Life"))
                    + (event.optBoolean("annual") ? t(" · 每年", " · Annual") : ""),
                12,
                MUTED));
      card.setOnClickListener(v -> detail(event));
    }
    button(page, t("＋ 新建日子", "＋ Add a day"), () -> edit(null));
    if (list.isEmpty()) {
      TextView create = (TextView) page.getChildAt(page.getChildCount() - 1);
      create.setBackground(surface(INK, 24));
      create.setTextColor(Color.WHITE);
      create.setMinHeight(dp(48));
      TextView privacy =
          text(t("日子和照片只留在你的设备上", "Your days and photos stay on this device"), 12, MUTED);
      privacy.setGravity(Gravity.CENTER);
      page.addView(privacy);
    }
  }

  Bitmap photo(JSONObject e) {
    if (e.optString("photo").isEmpty()) return null;
    try (InputStream in = getContentResolver().openInputStream(Uri.parse(e.optString("photo")))) {
      BitmapFactory.Options options = new BitmapFactory.Options();
      options.inSampleSize = 2;
      return BitmapFactory.decodeStream(in, null, options);
    } catch (Exception ex) {
      return null;
    }
  }

  void detail(JSONObject e) {
    visibleScreen = "detail";
    visibleEvent = e;
    visibleSignature = dateSignature();
    shell(t("日子详情", "Day details"));
    button(page, t("‹ 返回", "‹ Back"), this::home);
    page.addView(
        text(store.flag("privacy") ? t("私密日子", "Private day") : e.optString("title"), 27, INK));
    page.addView(text(store.count(e, en), 38, INK));
    page.addView(new Ruler(this, e), new LinearLayout.LayoutParams(-1, dp(45)));
    page.addView(
        text(
            t("目标日  ", "Target  ")
                + store.target(e)
                + "\n"
                + t("原始日期  ", "Original date  ")
                + e.optString("date")
                + "\n"
                + store.zone(),
            15,
            MUTED));
    button(page, t("编辑", "Edit"), () -> edit(e));
    button(
        page,
        e.optBoolean("pinned") ? t("取消封面", "Unpin cover") : t("设为封面", "Pin as cover"),
        () ->
            run(
                () -> {
                  e.put("pinned", !e.optBoolean("pinned"));
                  store.put(e);
                  home();
                }));
    button(
        page,
        t("选择照片", "Choose photo"),
        () -> {
          photoEvent = e;
          Intent pick = new Intent(Intent.ACTION_OPEN_DOCUMENT);
          pick.setType("image/*");
          pick.addCategory(Intent.CATEGORY_OPENABLE);
          pick.addFlags(
              Intent.FLAG_GRANT_READ_URI_PERMISSION | Intent.FLAG_GRANT_PERSISTABLE_URI_PERMISSION);
          startActivityForResult(pick, 12);
        });
    button(
        page,
        t("删除这个日子", "Delete this day"),
        () ->
            new AlertDialog.Builder(this)
                .setMessage(t("确定删除？", "Delete this day?"))
                .setNegativeButton(t("取消", "Cancel"), null)
                .setPositiveButton(
                    t("删除", "Delete"),
                    (a, b) ->
                        run(
                            () -> {
                              store.delete(e.optString("id"));
                              home();
                            }))
                .show());
  }

  interface Work {
    void go() throws Exception;
  }

  void run(Work w) {
    try {
      w.go();
      DateWidget.refresh(this);
      ReminderReceiver.schedule(this);
    } catch (Exception e) {
      new AlertDialog.Builder(this).setMessage(e.getMessage()).setPositiveButton("OK", null).show();
    }
  }

  EditText field(LinearLayout box, String hint, String value) {
    EditText f = new EditText(this);
    f.setSingleLine(true);
    f.setHint(hint);
    f.setText(value);
    box.addView(f);
    return f;
  }

  void edit(JSONObject source) {
    LinearLayout box = column();
    box.setPadding(dp(22), dp(8), dp(22), 0);
    EditText title = field(box, t("标题", "Title"), source == null ? "" : source.optString("title"));
    EditText date =
        field(
            box,
            "YYYY-MM-DD",
            source == null ? store.today().toString() : source.optString("date"));
    EditText category =
        field(
            box,
            t("分类", "Category"),
            source == null ? t("生活", "Life") : source.optString("category"));
    CheckBox annual = new CheckBox(this);
    annual.setText(t("每年重复", "Repeat annually"));
    annual.setChecked(source != null && source.optBoolean("annual"));
    box.addView(annual);
    TextView label = text(t("闰日规则", "February 29 policy"), 13, MUTED);
    box.addView(label);
    Spinner leap = new Spinner(this);
    String[] leaps = {"feb28", "mar1", "skip"};
    leap.setAdapter(new ArrayAdapter<>(this, android.R.layout.simple_spinner_dropdown_item, leaps));
    if (source != null)
      leap.setSelection(Arrays.asList(leaps).indexOf(source.optString("leap", "feb28")));
    box.addView(leap);
    AlertDialog dialog =
        new AlertDialog.Builder(this)
            .setTitle(t("留住日子", "Keep a day"))
            .setView(box)
            .setNegativeButton(t("取消", "Cancel"), null)
            .setPositiveButton(t("保存", "Save"), null)
            .create();
    dialog.setOnShowListener(
        v ->
            dialog
                .getButton(-1)
                .setOnClickListener(
                    w ->
                        run(
                            () -> {
                              DateMath.parse(date.getText().toString());
                              if (title.getText().toString().trim().isEmpty())
                                throw new Exception(t("请填写标题", "Please enter a title"));
                              JSONObject e =
                                  source == null
                                      ? new JSONObject()
                                      : new JSONObject(source.toString());
                              e.put(
                                  "id",
                                  source == null
                                      ? UUID.randomUUID().toString()
                                      : source.optString("id"));
                              e.put("title", title.getText().toString().trim());
                              e.put("date", date.getText().toString());
                              e.put("category", category.getText().toString());
                              e.put("annual", annual.isChecked());
                              e.put("leap", leaps[leap.getSelectedItemPosition()]);
                              store.put(e);
                              dialog.dismiss();
                              home();
                            })));
    dialog.show();
  }

  void settings() {
    visibleScreen = "settings";
    visibleSignature = dateSignature();
    shell(t("设置", "Settings"));
    button(page, t("‹ 返回", "‹ Back"), this::home);
    button(
        page, t("地区：", "Region: ") + regionLabel(store.pref("region", "auto")), this::chooseRegion);
    page.addView(
        text(
            t(
                "自动地区按所选时区识别；未知地区不显示地区日历",
                "Automatic region follows time zone; unknown regions have no regional calendar"),
            12,
            MUTED));
    choice(t("日签语言", "Card language"), "language", new String[] {"zh", "en"}, en ? "en" : "zh");
    choice(t("心情（手动）", "Mood (manual)"), "mood", new String[] {"", "calm", "energy"}, "");
    choice(
        t("为明天：心情意向", "For tomorrow: intention"),
        "tomorrowMood",
        new String[] {"", "calm", "energy"},
        "");
    button(page, t("获取城市天气（可选）", "Fetch city weather (optional)"), this::weatherCity);
    page.addView(
        text(
            "Weather data by Open-Meteo.com · CC BY 4.0\n"
                + t(
                    "非商业开发预览 · 仅适用预报日期；其他日期使用手动天气。",
                    "Noncommercial developer preview · Forecast dates only; other dates use manual"
                        + " weather."),
            12,
            MUTED));
    choice(t("天气（手动）", "Weather (manual)"), "weather", new String[] {"", "rain", "sun"}, "");
    button(
        page,
        t("时区：", "Time zone: ") + store.pref("timezone", "device"),
        () -> {
          EditText f = new EditText(this);
          f.setHint("device / Asia/Shanghai / Europe/London");
          f.setText(store.pref("timezone", "device"));
          new AlertDialog.Builder(this)
              .setTitle(t("公历日时区", "Calendar time zone"))
              .setView(f)
              .setNegativeButton(t("取消", "Cancel"), null)
              .setPositiveButton(
                  "OK",
                  (a, b) ->
                      run(
                          () -> {
                            String z = f.getText().toString().trim();
                            if (!z.equals("device")) ZoneId.of(z);
                            store.pref("timezone", z);
                            settings();
                          }))
              .show();
        });
    toggle(t("隐私模式（含小组件）", "Privacy (including widgets)"), "privacy");
    toggle(t("中号组件显示日签", "Daily card in medium widget"), "widgetCard");
    toggle(t("小号组件显示所选照片", "Selected photo in small widget"), "widgetSmallPhoto");
    button(
        page,
        t("提醒：", "Reminders: ") + (store.flag("reminders") ? "ON" : "OFF"),
        () -> {
          if (!store.flag("reminders")) {
            new AlertDialog.Builder(this)
                .setMessage(
                    t(
                        "在目标日早上 9 点提醒。系统可能延迟；不会申请精确闹钟权限。",
                        "Notify at 9 am on the target date. Delivery may be delayed by the"
                            + " system."))
                .setNegativeButton(t("取消", "Cancel"), null)
                .setPositiveButton(
                    t("启用", "Enable"),
                    (a, b) -> {
                      if (Build.VERSION.SDK_INT >= 33
                          && checkSelfPermission("android.permission.POST_NOTIFICATIONS")
                              != PackageManager.PERMISSION_GRANTED)
                        requestPermissions(
                            new String[] {"android.permission.POST_NOTIFICATIONS"}, 30);
                      else
                        run(
                            () -> {
                              store.pref("reminders", true);
                              settings();
                            });
                    })
                .show();
          } else
            run(
                () -> {
                  store.pref("reminders", false);
                  settings();
                });
        });
    page.addView(
        text(
            t(
                "数据仅存本机；系统备份已关闭。提醒按天重排，强制停止可能中断。",
                "Data stays on this device; system backup is disabled. Reminders reschedule daily;"
                    + " force-stop can interrupt delivery."),
            12,
            MUTED));
    button(
        page,
        t("导出备份 JSON", "Export backup JSON"),
        () -> {
          exportJson = store.exportSource();
          Intent i = new Intent(Intent.ACTION_CREATE_DOCUMENT);
          i.setType("application/json");
          i.putExtra(Intent.EXTRA_TITLE, "FrameDate-backup.json");
          startActivityForResult(i, 10);
        });
    button(
        page,
        t("导入备份（替换）", "Import backup (replace)"),
        () ->
            new AlertDialog.Builder(this)
                .setMessage(
                    t(
                        "先导出备份。导入会替换当前日子与设置。",
                        "Export a backup first. Import replaces current days and settings."))
                .setNegativeButton(t("取消", "Cancel"), null)
                .setPositiveButton(
                    t("选择文件", "Choose file"),
                    (a, b) -> {
                      Intent i = new Intent(Intent.ACTION_OPEN_DOCUMENT);
                      i.setType("application/json");
                      startActivityForResult(i, 11);
                    })
                .show());
    button(page, t("刷新公共日历与日签", "Refresh public calendar and cards"), this::refreshCatalog);
    page.addView(
        text(
            t(
                "仅下载公共 JSON（最大 1 MB），不上传日子、照片或心情。联网会向 GitHub 暴露 IP。",
                "Downloads public JSON only (max 1 MB); no days, photos or mood uploaded."
                    + " Connecting exposes your IP to GitHub."),
            12,
            MUTED));
  }

  String regionLabel(String code) {
    if (code.equals("auto")) return t("自动（时区）", "Automatic (time zone)");
    if (code.equals("none")) return t("无地区日历", "No regional calendar");
    String name = new Locale("", code).getDisplayCountry(en ? Locale.ENGLISH : Locale.CHINESE);
    if (code.equals("US")) name += t("（联邦）", " (federal)");
    if (code.equals("GB")) name += t("（英格兰与威尔士）", " (England & Wales)");
    return name;
  }

  void chooseRegion() {
    ArrayList<String> codes = new ArrayList<>();
    JSONObject days = catalog.root.optJSONObject("days");
    if (days != null) {
      Iterator<String> keys = days.keys();
      while (keys.hasNext()) codes.add(keys.next());
    }
    codes.sort((a, b) -> regionLabel(a).compareTo(regionLabel(b)));
    codes.add(0, "none");
    codes.add(0, "auto");
    String[] labels = new String[codes.size()];
    for (int i = 0; i < codes.size(); i++) labels[i] = regionLabel(codes.get(i));
    new AlertDialog.Builder(this)
        .setTitle(t("地区日历", "Regional calendar"))
        .setItems(
            labels,
            (dialog, index) ->
                run(
                    () -> {
                      store.pref("region", codes.get(index));
                      settings();
                    }))
        .show();
  }

  void choice(String label, String key, String[] values, String fallback) {
    button(
        page,
        label + ": " + store.pref(key, fallback),
        () ->
            new AlertDialog.Builder(this)
                .setTitle(label)
                .setItems(
                    values,
                    (a, b) ->
                        run(
                            () -> {
                              if (key.equals("tomorrowMood")) {
                                store
                                    .settings()
                                    .put("tomorrowMoodDate", store.today().plusDays(1).toString());
                              }
                              store.pref(key, values[b]);
                              en = store.pref("language", "zh").equals("en");
                              settings();
                            }))
                .show());
  }

  void toggle(String label, String key) {
    button(
        page,
        label + "  " + (store.flag(key) ? "●" : "○"),
        () ->
            run(
                () -> {
                  store.pref(key, !store.flag(key));
                  settings();
                }));
  }

  void daily(LocalDate d) {
    visibleScreen = "daily";
    followToday = d.equals(store.today());
    visibleSignature = dateSignature();
    cardDate = d;
    shell(t("小毛日签", "Xiaomao · Daily"));
    final int paper = 0xfffffdf9;
    ((View) page.getParent()).setBackgroundColor(paper);
    getWindow().setStatusBarColor(paper);
    getWindow().setNavigationBarColor(paper);
    TextView heading = (TextView) page.getChildAt(0);
    heading.setTextSize(14);
    heading.setTypeface(Typeface.create("serif", Typeface.NORMAL));
    final JSONObject readingCard = catalog.select(store, d);
    LinearLayout tools = new LinearLayout(this);
    tools.setGravity(Gravity.CENTER_VERTICAL);
    TextView back = text(t("‹ 返回", "‹ Back"), 14, INK);
    back.setGravity(Gravity.START | Gravity.CENTER_VERTICAL);
    back.setMinHeight(dp(44));
    back.setOnClickListener(v -> home());
    tools.addView(back, new LinearLayout.LayoutParams(0, -2, 1));
    TextView more = text(t("出处与更多", "Sources & details"), 14, INK);
    more.setGravity(Gravity.END | Gravity.CENTER_VERTICAL);
    more.setMinHeight(dp(44));
    more.setOnClickListener(v -> dailyDetails(readingCard, d));
    tools.addView(more, new LinearLayout.LayoutParams(-2, -2));
    page.addView(tools);
    page.addView(new DailyArt(this, readingCard, d, true), new LinearLayout.LayoutParams(-1, -2));
    LinearLayout nav = new LinearLayout(this);
    page.addView(nav);
    button(nav, t("前一天", "Previous day"), () -> daily(d.minusDays(1)));
    button(nav, t("今天", "Today"), () -> daily(store.today()));
    button(nav, t("后一天", "Next day"), () -> daily(d.plusDays(1)));
    for (int i = 0; i < nav.getChildCount(); i++) {
      TextView item = (TextView) nav.getChildAt(i);
      LinearLayout.LayoutParams layout = new LinearLayout.LayoutParams(0, -2, 1);
      layout.setMargins(dp(3), dp(12), dp(3), dp(4));
      item.setLayoutParams(layout);
      item.setPadding(dp(2), dp(12), dp(2), dp(12));
      item.setMinHeight(dp(44));
      item.setTextSize(13);
    }
    // Daily actions stay ordinary text controls on the same warm page.
    for (int i = 0; i < page.getChildCount(); i++) {
      View child = page.getChildAt(i);
      if (child instanceof TextView && child != heading) {
        child.setBackgroundColor(Color.TRANSPARENT);
        child.setElevation(0);
      }
    }
    for (int i = 0; i < nav.getChildCount(); i++) {
      nav.getChildAt(i).setBackgroundColor(Color.TRANSPARENT);
      nav.getChildAt(i).setElevation(0);
    }
  }

  void dailyDetails(JSONObject card, LocalDate day) {
    StringBuilder details = new StringBuilder(day.toString());
    JSONObject fact = catalog.day(store, day);
    if (fact != null)
      details
          .append("\n\n")
          .append(fact.optString("name"))
          .append(" · ")
          .append(fact.optString("kind"));
    details.append("\n\n").append(card.optString("zh").replace("\\n", "\n"));
    String original = card.optString("original").replace("\\n", "\n");
    if (!original.isEmpty() && !original.equals(card.optString("zh")))
      details.append("\n\n").append(t("原文", "Original")).append("\n").append(original);
    if (!card.optString("en").isEmpty())
      details.append("\n\n").append(card.optString("en").replace("\\n", "\n"));
    details.append("\n\n").append(card.optString("by"));
    String aside = card.optString(en ? "asideEn" : "aside", card.optString("aside"));
    if (!aside.isEmpty()) details.append("\n\n").append(aside.replace("\\n", "\n"));
    String source = card.optString("source");
    JSONObject sources = catalog.root.optJSONObject("sources");
    if (sources != null) source = sources.optString(source, source);
    if (!source.isEmpty()) details.append("\n\n").append(source);
    TextView content = text(details.toString(), 17, INK);
    content.setPadding(dp(24), dp(20), dp(24), dp(24));
    content.setTextIsSelectable(true);
    content.setAutoLinkMask(android.text.util.Linkify.WEB_URLS);
    ScrollView scroll = new ScrollView(this);
    scroll.addView(content);
    new AlertDialog.Builder(this)
        .setTitle(t("出处与更多", "Sources & details"))
        .setView(scroll)
        .setPositiveButton(t("完成", "Done"), null)
        .show();
  }

  static byte[] read(InputStream in, int max) throws IOException {
    ByteArrayOutputStream out = new ByteArrayOutputStream();
    byte[] b = new byte[8192];
    int n;
    while ((n = in.read(b)) != -1) {
      if (out.size() + n > max) throw new IOException("File exceeds size limit");
      out.write(b, 0, n);
    }
    return out.toByteArray();
  }

  void weatherCity() {
    String[] cities = {"Beijing 北京", "Shanghai 上海", "London 伦敦", "New York 纽约"};
    String[] coords = {
      "39.90&longitude=116.41",
      "31.23&longitude=121.47",
      "51.51&longitude=-0.13",
      "40.71&longitude=-74.01"
    };
    new AlertDialog.Builder(this)
        .setTitle(t("选择城市", "Choose city"))
        .setItems(
            cities,
            (a, index) ->
                new AlertDialog.Builder(this)
                    .setMessage(
                        t(
                            "将连接 Open-Meteo.com 获取该城市今明两日天气，服务会看到 IP 与城市坐标。不会使用 GPS 或发送私人日子、照片、心情。",
                            "Connect to Open-Meteo.com for two days of city weather. The service"
                                + " sees your IP and city coordinates. No GPS, private days, photos"
                                + " or mood are sent."))
                    .setNegativeButton(t("取消", "Cancel"), null)
                    .setPositiveButton(
                        t("获取", "Fetch"),
                        (b, v) ->
                            new Thread(
                                    () -> {
                                      try {
                                        java.net.HttpURLConnection connection =
                                            (java.net.HttpURLConnection)
                                                new java.net.URL(
                                                        "https://api.open-meteo.com/v1/forecast?latitude="
                                                            + coords[index]
                                                            + "&daily=weather_code&timezone=auto&forecast_days=2")
                                                    .openConnection();
                                        connection.setConnectTimeout(15000);
                                        connection.setReadTimeout(15000);
                                        JSONObject result;
                                        try (InputStream input = connection.getInputStream()) {
                                          result =
                                              new JSONObject(
                                                  new String(
                                                      read(input, 128 * 1024),
                                                      java.nio.charset.StandardCharsets.UTF_8));
                                        } finally {
                                          connection.disconnect();
                                        }
                                        JSONObject daily = result.getJSONObject("daily"),
                                            forecast = new JSONObject();
                                        JSONArray dates = daily.getJSONArray("time"),
                                            codes = daily.getJSONArray("weather_code");
                                        for (int n = 0; n < Math.min(2, dates.length()); n++) {
                                          String date =
                                              DateMath.parse(dates.getString(n)).toString();
                                          int code = codes.getInt(n);
                                          forecast.put(
                                              date, code >= 51 ? "rain" : code <= 1 ? "sun" : "");
                                        }
                                        runOnUiThread(
                                            () ->
                                                run(
                                                    () -> {
                                                      store.pref("forecast", forecast);
                                                      store.pref("weatherCity", cities[index]);
                                                      Toast.makeText(
                                                              this,
                                                              t("城市天气已更新", "City forecast updated"),
                                                              0)
                                                          .show();
                                                      settings();
                                                    }));
                                      } catch (Exception e) {
                                        runOnUiThread(
                                            () ->
                                                new AlertDialog.Builder(this)
                                                    .setMessage(
                                                        t("保留手动天气：", "Manual weather kept: ")
                                                            + e.getMessage())
                                                    .setPositiveButton("OK", null)
                                                    .show());
                                      }
                                    })
                                .start())
                    .show())
        .show();
  }

  void refreshCatalog() {
    Toast.makeText(this, t("正在读取公共内容…", "Refreshing public content…"), 0).show();
    new Thread(
            () -> {
              try {
                java.net.HttpURLConnection connection =
                    (java.net.HttpURLConnection)
                        new java.net.URL(
                                "https://raw.githubusercontent.com/helloasv/FrameDate/main/shared/catalog.json")
                            .openConnection();
                connection.setConnectTimeout(15000);
                connection.setReadTimeout(15000);
                connection.setInstanceFollowRedirects(false);
                byte[] bytes;
                try {
                  if (connection.getResponseCode() != 200)
                    throw new IOException("HTTP " + connection.getResponseCode());
                  try (InputStream in = connection.getInputStream()) {
                    bytes = read(in, 1024 * 1024);
                  }
                } finally {
                  connection.disconnect();
                }
                JSONObject incoming =
                    new JSONObject(new String(bytes, java.nio.charset.StandardCharsets.UTF_8));
                Catalog.validate(incoming);
                boolean updated;
                synchronized (Catalog.class) {
                  JSONObject current = new Catalog(this).root;
                  updated = Catalog.preferred(current, incoming) == incoming;
                  if (updated) {
                    android.util.AtomicFile f =
                        new android.util.AtomicFile(new File(getFilesDir(), "catalog.json"));
                    FileOutputStream out = null;
                    try {
                      out = f.startWrite();
                      out.write(bytes);
                      f.finishWrite(out);
                    } catch (Exception e) {
                      if (out != null) f.failWrite(out);
                      throw e;
                    }
                  }
                }
                runOnUiThread(
                    () -> {
                      catalog = new Catalog(this);
                      DateWidget.refresh(this);
                      Toast.makeText(this, updated ? t("内容已更新", "Content updated")
                          : t("已保留当前内容", "Current content kept"), 0).show();
                    });
              } catch (Exception e) {
                runOnUiThread(
                    () ->
                        new AlertDialog.Builder(this)
                            .setMessage(t("保留原内容：", "Previous content kept: ") + e.getMessage())
                            .setPositiveButton("OK", null)
                            .show());
              }
            })
        .start();
  }

  protected void onActivityResult(int request, int result, Intent data) {
    super.onActivityResult(request, result, data);
    if (result != RESULT_OK || data == null || data.getData() == null) return;
    Uri uri = data.getData();
    run(
        () -> {
          if (request == 10) {
            try (OutputStream out = getContentResolver().openOutputStream(uri)) {
              out.write(exportJson.getBytes(java.nio.charset.StandardCharsets.UTF_8));
            }
          }
          if (request == 11) {
            try (InputStream in = getContentResolver().openInputStream(uri)) {
              store.replace(
                  new JSONObject(
                      new String(
                          read(in, 4 * 1024 * 1024), java.nio.charset.StandardCharsets.UTF_8)));
            }
            home();
          }
          if (request == 12 && photoEvent != null) {
            getContentResolver()
                .takePersistableUriPermission(uri, Intent.FLAG_GRANT_READ_URI_PERMISSION);
            photoEvent.put("photo", uri.toString());
            store.put(photoEvent);
            detail(photoEvent);
          }
        });
  }

  public void onRequestPermissionsResult(int request, String[] p, int[] r) {
    super.onRequestPermissionsResult(request, p, r);
    if (request == 30)
      run(
          () -> {
            store.pref("reminders", r.length > 0 && r[0] == PackageManager.PERMISSION_GRANTED);
            settings();
          });
  }

  class Ruler extends View {
    JSONObject event;
    Paint p = new Paint(3);

    Ruler(Context c, JSONObject e) {
      super(c);
      event = e;
      setContentDescription(t("一年时间尺", "Year timeline"));
    }

    protected void onDraw(Canvas c) {
      super.onDraw(c);
      float w = getWidth();
      p.setStrokeWidth(dp(1));
      for (int i = 0; i <= 60; i++) {
        p.setColor(i == 30 ? RED : 0xffa8b1b9);
        float x = dp(3) + (w - dp(6)) * i / 60;
        c.drawLine(x, dp(4), x, dp(i % 5 == 0 ? 18 : 11), p);
      }
      p.setColor(MUTED);
      p.setTextSize(dp(9));
      c.drawText("365", 0, dp(30), p);
      c.drawText("183", w / 2 - dp(9), dp(30), p);
      c.drawText("0", w - dp(8), dp(30), p);
    }
  }

  class DailyArt extends View {
    private static final Map<String, Typeface> HAND_FONTS = new HashMap<>();

    Typeface handwriting(String name) {
      synchronized (HAND_FONTS) {
        Typeface cached = HAND_FONTS.get(name);
        if (cached != null) return cached;
        Typeface face;
        try {
          face = Typeface.createFromAsset(getContext().getAssets(), "fonts/" + name + ".ttf");
        } catch (RuntimeException missingFont) {
          face = Typeface.create("serif", Typeface.NORMAL);
        }
        HAND_FONTS.put(name, face);
        return face;
      }
    }

    Typeface verseFace() {
      return handwriting(en ? "DayLatin" : "DayNote");
    }

    final JSONObject card;
    final LocalDate day;
    final Paint paint = new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG);
    final Bitmap art;
    final RectF artBounds = new RectF(8, 145, 332, 361);
    final boolean reading;
    final JSONObject ink;

    DailyArt(Context context, JSONObject content, LocalDate date) {
      this(context, content, date, false);
    }

    DailyArt(Context context, JSONObject content, LocalDate date, boolean reading) {
      super(context);
      this.reading = reading;
      card = content;
      day = date;
      ink = !en && validInk(content) ? content.optJSONObject("ink") : null;
      art = catalog.art(content.optInt("art"));
      setContentDescription(
          normalize(content.optString(en ? "en" : "zh"))
              + " "
              + content.optString("by")
              + " "
              + content.optString("aside")
              + " "
              + normalize(content.optString("original")));
      if (reading || ink != null)
        setContentDescription(
            day
                + " "
                + normalize(content.optString(en ? "en" : "zh"))
                + " "
                + content.optString("by")
                + " "
                + content.optString("seal"));
    }

    String normalize(String value) {
      return value.replace("\\n", "\n").replace("\r", "");
    }

    boolean tuple(JSONArray values, int length) {
      if (values == null || values.length() != length) return false;
      for (int i = 0; i < length; i++) {
        Object value = values.opt(i);
        if (!(value instanceof Number) || !Double.isFinite(((Number) value).doubleValue()))
          return false;
      }
      return true;
    }

    boolean validInk(JSONObject content) {
      JSONObject plan = content.optJSONObject("ink");
      if (plan == null) return false;
      JSONArray glyphs = plan.optJSONArray("glyphs");
      int count =
          content
              .optString("zh")
              .replace("\n", "")
              .codePointCount(0, content.optString("zh").replace("\n", "").length());
      if (glyphs == null || count == 0 || glyphs.length() != count) return false;
      for (int i = 0; i < count; i++) {
        JSONArray glyph = glyphs.optJSONArray(i);
        if (!tuple(glyph, 4)
            || glyph.optDouble(2) <= 0
            || glyph.optDouble(2) > 500
            || (glyph.optDouble(3) != 0 && glyph.optDouble(3) != 1)) return false;
      }
      JSONArray artPlan = plan.optJSONArray("art");
      return tuple(plan.optJSONArray("stamp"), 2)
          && tuple(artPlan, 3)
          && artPlan.optDouble(2) > 0
          && artPlan.optDouble(2) <= 4000
          && (!plan.has("credit") || tuple(plan.optJSONArray("credit"), 2));
    }

    @Override
    protected void onMeasure(int widthSpec, int heightSpec) {
      if (reading) {
        int width = MeasureSpec.getSize(widthSpec);
        setMeasuredDimension(width, ink == null ? dp(490) : Math.round(width * 1.54f));
      } else super.onMeasure(widthSpec, heightSpec);
    }

    // Fit complete text using measured glyph widths, preserving explicit line breaks.
    ArrayList<String> lines(String value, float width) {
      ArrayList<String> result = new ArrayList<>();
      for (String paragraph : normalize(value).split("\n", -1)) {
        if (paragraph.isEmpty()) {
          result.add("");
          continue;
        }
        int start = 0;
        while (start < paragraph.length()) {
          int end = start;
          int wordEnd = -1;
          while (end < paragraph.length()) {
            int next = paragraph.offsetByCodePoints(end, 1);
            if (paint.measureText(paragraph, start, next) > width && end > start) break;
            if (Character.isWhitespace(paragraph.charAt(end))) wordEnd = end;
            end = next;
          }
          if (en && end < paragraph.length() && wordEnd > start) end = wordEnd;
          result.add(paragraph.substring(start, end).trim());
          start = end;
          while (start < paragraph.length() && Character.isWhitespace(paragraph.charAt(start)))
            start++;
        }
      }
      return result;
    }

    float horizontal(
        Canvas canvas, String value, RectF bounds, float preferred, int color, Typeface face) {
      paint.setTypeface(face);
      paint.setTextSize(preferred);
      ArrayList<String> wrapped = lines(value, bounds.width());
      while (paint.getTextSize() > 7 && wrapped.size() * paint.getFontSpacing() > bounds.height()) {
        paint.setTextSize(paint.getTextSize() - .5f);
        wrapped = lines(value, bounds.width());
      }
      paint.setColor(color);
      float baseline = bounds.top - paint.getFontMetrics().ascent;
      for (String line : wrapped) {
        canvas.drawText(line, bounds.left, baseline, paint);
        baseline += paint.getFontSpacing();
      }
      return baseline;
    }

    void originalText(Canvas canvas, String original, RectF bounds) {
      android.text.TextPaint text = new android.text.TextPaint(Paint.ANTI_ALIAS_FLAG);
      text.setColor(INK);

      String language = card.optString("lang", "").toLowerCase(Locale.ROOT).split("[-_]")[0];
      boolean latin =
          original.codePoints().anyMatch(Character::isLetter)
              && original
                  .codePoints()
                  .filter(Character::isLetter)
                  .allMatch(
                      code -> Character.UnicodeScript.of(code) == Character.UnicodeScript.LATIN);
      text.setTypeface(
          latin && !language.equals("fa") && !language.equals("ja")
              ? handwriting("DayLatin")
              : Typeface.create("serif", Typeface.NORMAL));
      boolean rtl = Arrays.asList("ar", "fa", "he", "ur", "ps", "yi").contains(language);
      android.text.StaticLayout layout;
      float size = 14;
      do {
        text.setTextSize(size);
        layout =
            android.text.StaticLayout.Builder.obtain(
                    original, 0, original.length(), text, (int) bounds.width())
                .setAlignment(android.text.Layout.Alignment.ALIGN_NORMAL)
                .setTextDirection(
                    rtl
                        ? android.text.TextDirectionHeuristics.RTL
                        : android.text.TextDirectionHeuristics.LTR)
                .setIncludePad(false)
                .build();
        size -= .5f;
      } while (layout.getHeight() > bounds.height() && size > 5);
      canvas.save();
      canvas.translate(bounds.left, bounds.top);
      layout.draw(canvas);
      canvas.restore();
    }

    void verticalVerse(Canvas canvas, String body) {
      String[] explicit = normalize(body).split("\n");
      int[][] columns = new int[2][];
      if (explicit.length == 2) {
        columns[0] = explicit[0].codePoints().toArray();
        columns[1] = explicit[1].codePoints().toArray();
      } else {
        int[] all = normalize(body).replaceAll("\\s", "").codePoints().toArray();
        int midpoint = (all.length + 1) / 2;
        columns[0] = Arrays.copyOfRange(all, 0, midpoint);
        columns[1] = Arrays.copyOfRange(all, midpoint, all.length);
      }
      paint.setTypeface(verseFace());
      int rows = Math.max(1, Math.max(columns[0].length, columns[1].length));
      float size = Math.min(19, 156f / rows / 1.18f);
      paint.setTextSize(size);
      float widest = 0;
      for (int[] column : columns)
        for (int codePoint : column)
          widest = Math.max(widest, paint.measureText(new String(Character.toChars(codePoint))));
      if (widest > 22) {
        size *= 22 / widest;
        paint.setTextSize(size);
      }
      float step = Math.min(25, 156f / rows);
      paint.setColor(INK);
      for (int column = 0; column < 2; column++) {
        float center = 77 - column * 29;
        float baseline = 163 - paint.getFontMetrics().ascent;
        for (int codePoint : columns[column]) {
          String glyph = new String(Character.toChars(codePoint));
          canvas.drawText(glyph, center - paint.measureText(glyph) / 2, baseline, paint);
          baseline += step;
        }
      }
      seal(canvas, 22, 325);
    }

    void seal(Canvas canvas, float x, float y) {
      String mark = card.optString("seal", t("日帧", "DAY"));
      paint.setShader(null);
      paint.setColor(RED);
      paint.setStyle(Paint.Style.STROKE);
      paint.setStrokeWidth(.8f);
      canvas.drawRect(x, y, x + 24, y + 23, paint);
      paint.setStyle(Paint.Style.FILL);
      paint.setTypeface(Typeface.create("serif", Typeface.NORMAL));
      paint.setTextSize(10);
      while (paint.measureText(mark) > 21 && paint.getTextSize() > 5)
        paint.setTextSize(paint.getTextSize() - .5f);
      canvas.drawText(mark, x + (24 - paint.measureText(mark)) / 2, y + 15, paint);
    }

    @Override
    protected void onDraw(Canvas canvas) {
      super.onDraw(canvas);
      if (ink != null) {
        drawInk(canvas);
        return;
      }
      if (reading) {
        drawReading(canvas);
        return;
      }
      float scale = Math.min(getWidth() / 340f, getHeight() / 490f);
      canvas.save();
      canvas.translate((getWidth() - 340 * scale) / 2, 0);
      canvas.scale(scale, scale);
      paint.setShader(null);
      paint.setColor(Color.WHITE);
      canvas.drawRoundRect(0, 0, 340, 490, 7, 7, paint);
      paint.setColor(INK);
      paint.setTypeface(Typeface.create("serif", Typeface.NORMAL));
      paint.setTextSize(16);
      canvas.drawText(t("小毛日签", "Xiaomao"), 23, 34, paint);
      paint.setTextSize(12);
      paint.setTypeface(Typeface.create("serif", Typeface.ITALIC));
      paint.setColor(0xff776e5f);
      canvas.drawText("FrameDate", 23, 54, paint);
      JSONObject fact = catalog.day(store, day);
      String topic = fact == null ? regionLabel(catalog.region(store)) : fact.optString("name");
      horizontal(canvas, topic, new RectF(23, 77, 184, 127), 13, 0xffa73628, Typeface.SERIF);
      paint.setColor(INK);
      paint.setTextSize(13);
      paint.setTypeface(Typeface.SERIF);
      String month = day.format(DateTimeFormatter.ofPattern("MMMM", Locale.UK)).toUpperCase();
      canvas.drawText(month, 317 - paint.measureText(month), 32, paint);
      paint.setTextSize(65);
      String date = Integer.toString(day.getDayOfMonth());
      canvas.drawText(date, 317 - paint.measureText(date), 96, paint);
      paint.setTextSize(12);
      String year =
          day.getYear()
              + " · "
              + (en
                  ? day.getDayOfWeek().toString().substring(0, 3)
                  : day.format(DateTimeFormatter.ofPattern("EEEE", Locale.CHINA)));
      canvas.drawText(year, 317 - paint.measureText(year), 121, paint);
      if (art != null) canvas.drawBitmap(art, null, artBounds, paint);

      String layout = card.optString("layout", "sky");
      String body = normalize(card.optString(en ? "en" : "zh"));
      boolean vertical = !en && (layout.contains("vertical") || layout.contains("seal"));
      canvas.save();
      canvas.clipRect(artBounds);
      if (vertical) {
        verticalVerse(canvas, body);
      } else {
        boolean bottom = layout.equals("bottom");
        RectF verseBounds;
        if (bottom) {
          paint.setShader(
              new LinearGradient(
                  0,
                  309,
                  0,
                  361,
                  new int[] {0x00fffdf9, 0xaafffdf9, 0xddfffdf9},
                  new float[] {0, .42f, 1},
                  Shader.TileMode.CLAMP));
          canvas.drawRect(8, 309, 332, 361, paint);
          paint.setShader(null);
          verseBounds = new RectF(23, 321, 291, 358);
        } else {
          // The upper-left sky is the artwork's clear area, away from the cat.
          verseBounds = new RectF(23, 158, layout.contains("vertical") ? 144 : 218, 229);
        }
        horizontal(canvas, body, verseBounds, en ? 16 : 18, INK, verseFace());
        seal(canvas, 301, bottom ? 329 : 158);
      }
      canvas.restore();

      String original = normalize(card.optString("original")).trim();
      boolean showOriginal =
          !original.isEmpty() && !original.equals(normalize(card.optString("zh")).trim());
      if (showOriginal) originalText(canvas, original, new RectF(23, 368, 317, 404));
      horizontal(
          canvas,
          card.optString("by"),
          new RectF(23, showOriginal ? 409 : 380, 317, showOriginal ? 431 : 411),
          12,
          MUTED,
          Typeface.create("serif", Typeface.NORMAL));
      String aside = card.optString(en ? "asideEn" : "aside", card.optString("aside"));
      if (!aside.isEmpty())
        horizontal(
            canvas,
            aside,
            new RectF(23, showOriginal ? 435 : 415, 317, 454),
            12,
            INK,
            Typeface.create("serif", Typeface.NORMAL));
      String source = card.optString("source");
      JSONObject sources = catalog.root.optJSONObject("sources");
      if (sources != null) source = sources.optString(source, source);
      String imprint = Uri.parse(source).getHost();
      if ("studio".equals(card.optString("source"))) imprint = t("日帧原创", "FrameDate Studio");
      if ("tang".equals(card.optString("source"))) imprint = t("唐诗三百首", "Three Hundred Tang Poems");
      paint.setColor(0xffded9d0);
      paint.setStrokeWidth(.6f);
      canvas.drawLine(23, 455, 317, 455, paint);
      if (imprint != null)
        horizontal(
            canvas,
            (imprint + "    /    " + day.toString().replace('-', '.')),
            new RectF(23, 465, 317, 484),
            10,
            MUTED,
            Typeface.create("sans-serif", Typeface.NORMAL));
      canvas.restore();
    }

    void drawReading(Canvas canvas) {
      float scale = Math.min(getWidth() / 340f, getHeight() / 490f);
      canvas.save();
      canvas.translate((getWidth() - 340 * scale) / 2, 0);
      canvas.scale(scale, scale);
      paint.setShader(null);
      paint.setColor(INK);
      paint.setTypeface(Typeface.create("serif", Typeface.NORMAL));
      paint.setTextSize(11);
      String month =
          day.format(DateTimeFormatter.ofPattern("MMMM", Locale.UK)).toUpperCase(Locale.ROOT);
      canvas.drawText(month, 317 - paint.measureText(month), 28, paint);
      paint.setTextSize(83);
      String date = Integer.toString(day.getDayOfMonth());
      canvas.drawText(date, 320 - paint.measureText(date), 105, paint);
      paint.setTextSize(11);
      String weekday =
          day.format(DateTimeFormatter.ofPattern("EEEE", en ? Locale.UK : Locale.CHINA));
      canvas.drawText(weekday, 317 - paint.measureText(weekday), 129, paint);

      String mark =
          card.optString("seal", "日帧").replaceFirst("^宜[ ·：:]*", "").replaceAll("\\s", "");
      int[] glyphs = mark.codePoints().toArray();
      float sealHeight = Math.max(32, 14 * glyphs.length + 12);
      paint.setColor(0xffa73628);
      canvas.drawRect(22, 34, 42, 34 + sealHeight, paint);
      paint.setTypeface(Typeface.create("serif", Typeface.NORMAL));
      paint.setTextSize(11);
      paint.setColor(0xfffffdf9);
      for (int i = 0; i < glyphs.length; i++) {
        String glyph = new String(Character.toChars(glyphs[i]));
        canvas.drawText(glyph, 32 - paint.measureText(glyph) / 2, 49 + i * 14, paint);
      }

      if (art != null) {
        paint.setColorFilter(new LightingColorFilter(0xfffffdf9, 0));
        canvas.drawBitmap(art, null, new RectF(0, 245, 340, 472), paint);
        paint.setColorFilter(null);
      }
      horizontal(
          canvas,
          normalize(card.optString(en ? "en" : "zh")),
          new RectF(22, 164, 318, 239),
          en ? 24 : 27,
          INK,
          handwriting(en ? "DayLatin" : "DayNote"));
      String credit = card.optString("by");
      if (!credit.isEmpty()
          && !credit.equals("日帧")
          && !credit.equals("FrameDate")
          && !"studio".equals(card.optString("source"))) {
        horizontal(canvas, credit, new RectF(22, 472, 318, 490), 10, MUTED, Typeface.SERIF);
      }
      canvas.restore();
    }

    void drawInk(Canvas canvas) {
      float scale = Math.min(getWidth() / 1000f, getHeight() / 1540f);
      canvas.save();
      canvas.translate((getWidth() - 1000 * scale) / 2, (getHeight() - 1540 * scale) / 2);
      canvas.scale(scale, scale);
      canvas.clipRect(0, 0, 1000, 1540);
      paint.setShader(null);
      paint.setColorFilter(null);
      paint.setStyle(Paint.Style.FILL);
      if (!reading) {
        // The empty home page has grey paper behind the same warm daily sheet.
        Path sheet = new Path();
        sheet.addRoundRect(0, 0, 1000, 1540, 22, 22, Path.Direction.CW);
        canvas.clipPath(sheet);
        canvas.drawColor(0xfffffdf9);
      }
      JSONArray picture = ink.optJSONArray("art");
      float center = (float) picture.optDouble(0), top = (float) picture.optDouble(1);
      float width = (float) picture.optDouble(2);
      if (art != null) {
        paint.setColorFilter(new LightingColorFilter(0xfffffdf9, 0));
        canvas.drawBitmap(
            art,
            null,
            new RectF(center - width / 2, top, center + width / 2, top + width * 2 / 3),
            paint);
        paint.setColorFilter(null);
      }
      paint.setColor(INK);
      paint.setTypeface(Typeface.SERIF);
      paint.setTextSize(30);
      String month =
          day.format(DateTimeFormatter.ofPattern("MMMM", Locale.UK)).toUpperCase(Locale.ROOT);
      canvas.drawText(month, 930 - paint.measureText(month), 105, paint);
      paint.setTextSize(240);
      String date = Integer.toString(day.getDayOfMonth());
      canvas.drawText(date, 930 - paint.measureText(date), 340, paint);
      paint.setTextSize(30);
      String weekday = day.format(DateTimeFormatter.ofPattern("EEEE", Locale.CHINA));
      canvas.drawText(weekday, 930 - paint.measureText(weekday), 415, paint);

      int[] letters = card.optString("zh").replace("\n", "").codePoints().toArray();
      JSONArray glyphs = ink.optJSONArray("glyphs");
      paint.setColor(INK);
      for (int i = 0; i < letters.length; i++) {
        JSONArray glyph = glyphs.optJSONArray(i);
        paint.setTypeface(handwriting(glyph.optInt(3) == 1 ? "DayInk" : "DayNote"));
        paint.setTextSize((float) glyph.optDouble(2));
        String letter = new String(Character.toChars(letters[i]));
        drawCentered(canvas, letter, (float) glyph.optDouble(0), (float) glyph.optDouble(1));
      }
      JSONArray stamp = ink.optJSONArray("stamp");
      float x = (float) stamp.optDouble(0), y = (float) stamp.optDouble(1);
      paint.setColor(0xffa73628);
      canvas.drawRect(x - 27.5f, y - 54, x + 27.5f, y + 54, paint);
      paint.setColor(0xfffffdf9);
      paint.setTypeface(Typeface.SERIF);
      paint.setTextSize(36);
      int[] sealLetters =
          card.optString("seal", "日帧").replaceFirst("^宜[ ·：:]*", "").codePoints().toArray();
      for (int i = 0; i < Math.min(2, sealLetters.length); i++)
        drawCentered(canvas, new String(Character.toChars(sealLetters[i])), x, y - 22 + i * 44);
      JSONArray credit = ink.optJSONArray("credit");
      if (credit != null) {
        paint.setColor(MUTED);
        paint.setTypeface(Typeface.SERIF);
        paint.setTextSize(30);
        Paint.FontMetrics metrics = paint.getFontMetrics();
        canvas.drawText(
            card.optString("by"),
            (float) credit.optDouble(0),
            (float) credit.optDouble(1) - (metrics.ascent + metrics.descent) / 2,
            paint);
      }
      canvas.restore();
    }

    void drawCentered(Canvas canvas, String text, float x, float y) {
      Paint.FontMetrics metrics = paint.getFontMetrics();
      canvas.drawText(
          text, x - paint.measureText(text) / 2, y - (metrics.ascent + metrics.descent) / 2, paint);
    }
  }
}
