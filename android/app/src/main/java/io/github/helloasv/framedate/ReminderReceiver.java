package io.github.helloasv.framedate;

import android.Manifest;
import android.app.*;
import android.content.*;
import android.content.pm.PackageManager;
import android.os.Build;
import java.time.*;
import org.json.*;

public class ReminderReceiver extends BroadcastReceiver {
  static final String ACTION = "io.github.helloasv.framedate.REMIND";

  public void onReceive(Context c, Intent intent) {
    Store s = new Store(c);
    DateWidget.refresh(c);
    if (ACTION.equals(intent.getAction())
        && s.flag("reminders")
        && (Build.VERSION.SDK_INT < 33
            || c.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS)
                == PackageManager.PERMISSION_GRANTED)) {
      NotificationManager n =
          (NotificationManager) c.getSystemService(Context.NOTIFICATION_SERVICE);
      n.createNotificationChannel(
          new NotificationChannel("days", "Days · 日子", NotificationManager.IMPORTANCE_DEFAULT));
      int id = 100;
      for (JSONObject e : s.events())
        if (s.target(e).equals(s.today())) {
          PendingIntent open =
              PendingIntent.getActivity(
                  c,
                  id,
                  new Intent(c, MainActivity.class),
                  PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
          Notification notification =
              new Notification.Builder(c, "days")
                  .setSmallIcon(android.R.drawable.ic_menu_today)
                  .setContentTitle(s.flag("privacy") ? "FrameDate" : e.optString("title"))
                  .setContentText(
                      s.pref("language", "zh").equals("en") ? "Today is the day" : "今天就是这一天")
                  .setContentIntent(open)
                  .setAutoCancel(true)
                  .build();
          n.notify(id++, notification);
        }
    }
    schedule(c);
  }

  static void schedule(Context c) {
    Store s = new Store(c);
    AlarmManager alarm = (AlarmManager) c.getSystemService(Context.ALARM_SERVICE);
    Intent intent = new Intent(c, ReminderReceiver.class).setAction(ACTION);
    PendingIntent pending =
        PendingIntent.getBroadcast(
            c, 1, intent, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
    alarm.cancel(pending);
    if (!s.flag("reminders")) return;
    ZonedDateTime next = s.today().atTime(9, 0).atZone(s.zone());
    if (!next.isAfter(ZonedDateTime.now(s.zone()))) next = next.plusDays(1);
    alarm.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.toInstant().toEpochMilli(), pending);
  }
}
