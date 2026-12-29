package io.github.helloasv.framedate;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.appwidget.AppWidgetProviderInfo;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.graphics.Bitmap;
import android.graphics.BitmapFactory;
import android.graphics.Canvas;
import android.graphics.Paint;
import android.graphics.Rect;
import android.net.Uri;
import android.view.View;
import android.widget.RemoteViews;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.Locale;
import org.json.JSONObject;

public class DateWidget extends AppWidgetProvider {
  private static final String FLIP = "io.github.helloasv.framedate.FLIP";
  private static final int IMAGE_WIDTH = 400;
  private static final int IMAGE_HEIGHT = 250;

  public static class Medium extends DateWidget {}

  @Override
  public void onReceive(Context context, Intent intent) {
    super.onReceive(context, intent);
    if (!FLIP.equals(intent.getAction())) return;
    int id = intent.getIntExtra("widgetId", -1);
    AppWidgetManager manager = AppWidgetManager.getInstance(context);
    AppWidgetProviderInfo info = manager.getAppWidgetInfo(id);
    if (info == null || !new ComponentName(context, Medium.class).equals(info.provider)) return;
    SharedPreferences preferences = context.getSharedPreferences("widgetFaces", 0);
    preferences.edit().putBoolean("face" + id, !preferences.getBoolean("face" + id, true)).apply();
    update(context, manager, id, true);
  }

  @Override
  public void onUpdate(Context context, AppWidgetManager manager, int[] ids) {
    for (int id : ids) update(context, manager, id, this instanceof Medium);
  }

  static void refresh(Context context) {
    AppWidgetManager manager = AppWidgetManager.getInstance(context);
    for (Class<?> type : new Class<?>[] {DateWidget.class, Medium.class}) {
      for (int id : manager.getAppWidgetIds(new ComponentName(context, type))) {
        update(context, manager, id, type == Medium.class);
      }
    }
  }

  static boolean isWork(JSONObject event) {
    if (event == null) return false;
    String category = event.optString("category").trim().toLowerCase(Locale.ROOT);
    return category.equals("work") || category.equals("工作");
  }

  static boolean canFlip(
      boolean medium, boolean enabled, boolean privacy, boolean work, long days) {
    return medium && enabled && !privacy && !work && days != 0 && days != 1;
  }

  static void update(Context context, AppWidgetManager manager, int id, boolean medium) {
    Store store = new Store(context);
    boolean english = store.pref("language", "zh").equals("en");
    boolean privacy = store.flag("privacy");
    RemoteViews views = new RemoteViews(context.getPackageName(), R.layout.widget);
    ArrayList<JSONObject> events = store.events();
    JSONObject event = events.isEmpty() ? null : events.get(0);
    boolean work = isWork(event);
    long days = event == null ? Long.MAX_VALUE : DateMath.days(store.today(), store.target(event));
    views.setTextViewText(
        R.id.widget_title,
        event == null
            ? "FrameDate"
            : privacy ? (english ? "Private day" : "私密日子") : event.optString("title"));
    views.setTextViewText(
        R.id.widget_count,
        event == null ? (english ? "Keep a day" : "留住一个日子") : store.count(event, english));
    views.setTextViewText(
        R.id.widget_date, store.today() + " · " + new Catalog(context).region(store));
    views.setImageViewBitmap(R.id.widget_art, null);
    views.setTextViewText(R.id.widget_poem, "");
    views.setViewVisibility(R.id.widget_art, View.GONE);
    views.setViewVisibility(R.id.widget_poem, View.GONE);

    boolean flipEnabled = canFlip(medium, store.flag("widgetCard"), privacy, work, days);
    boolean showDaily =
        flipEnabled && context.getSharedPreferences("widgetFaces", 0).getBoolean("face" + id, true);
    views.setViewVisibility(R.id.widget_flip, flipEnabled ? View.VISIBLE : View.GONE);
    if (flipEnabled) {
      Intent flip = new Intent(context, Medium.class).setAction(FLIP).putExtra("widgetId", id);
      views.setOnClickPendingIntent(
          R.id.widget_flip,
          PendingIntent.getBroadcast(
              context, id, flip, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
    }
    if (showDaily) {
      Catalog catalog = new Catalog(context);
      JSONObject card = catalog.select(store, store.today());
      Bitmap art = bounded(catalog.art(card.optInt("art")));
      if (art != null) {
        views.setImageViewBitmap(R.id.widget_art, art);
        views.setViewVisibility(R.id.widget_art, View.VISIBLE);
      }
      views.setTextViewText(
          R.id.widget_poem, card.optString(english ? "en" : "zh") + " · " + card.optString("by"));
      views.setViewVisibility(R.id.widget_poem, View.VISIBLE);
    }
    boolean photoEnabled = medium || store.flag("widgetSmallPhoto");
    if (photoEnabled
        && !privacy
        && !work
        && event != null
        && !showDaily
        && !event.optString("photo").isEmpty()) {
      Bitmap photo = photo(context, Uri.parse(event.optString("photo")));
      if (photo != null) {
        views.setImageViewBitmap(R.id.widget_art, photo);
        views.setViewVisibility(R.id.widget_art, View.VISIBLE);
      }
    }
    Intent open = new Intent(context, MainActivity.class);
    views.setOnClickPendingIntent(
        R.id.widget_root,
        PendingIntent.getActivity(
            context, id, open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
    manager.updateAppWidget(id, views);
  }

  private static Bitmap photo(Context context, Uri uri) {
    try {
      BitmapFactory.Options bounds = new BitmapFactory.Options();
      bounds.inJustDecodeBounds = true;
      try (InputStream input = context.getContentResolver().openInputStream(uri)) {
        BitmapFactory.decodeStream(input, null, bounds);
      }
      if (bounds.outWidth <= 0 || bounds.outHeight <= 0) return null;
      BitmapFactory.Options options = new BitmapFactory.Options();
      options.inSampleSize = 1;
      while (bounds.outWidth / options.inSampleSize > IMAGE_WIDTH * 2
          || bounds.outHeight / options.inSampleSize > IMAGE_HEIGHT * 2) options.inSampleSize *= 2;
      try (InputStream input = context.getContentResolver().openInputStream(uri)) {
        return bounded(BitmapFactory.decodeStream(input, null, options));
      }
    } catch (Exception ignored) {
      return null;
    }
  }

  // All RemoteViews images are at most 400,000 decoded bytes, below the Binder budget.
  static Bitmap bounded(Bitmap source) {
    if (source == null) return null;
    int width = source.getWidth();
    int height = source.getHeight();
    float ratio = (float) IMAGE_WIDTH / IMAGE_HEIGHT;
    int cropWidth = width;
    int cropHeight = height;
    if ((float) width / height > ratio) cropWidth = Math.max(1, Math.round(height * ratio));
    else cropHeight = Math.max(1, Math.round(width / ratio));
    int left = (width - cropWidth) / 2;
    int top = (height - cropHeight) / 2;
    Bitmap result = Bitmap.createBitmap(IMAGE_WIDTH, IMAGE_HEIGHT, Bitmap.Config.ARGB_8888);
    new Canvas(result)
        .drawBitmap(
            source,
            new Rect(left, top, left + cropWidth, top + cropHeight),
            new Rect(0, 0, IMAGE_WIDTH, IMAGE_HEIGHT),
            new Paint(Paint.ANTI_ALIAS_FLAG | Paint.FILTER_BITMAP_FLAG));
    return result;
  }
}
