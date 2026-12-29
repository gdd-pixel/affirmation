package com.mycompany.affirmation

import android.app.AlarmManager
import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.os.Bundle
import android.widget.RemoteViews
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale
import java.util.TimeZone

/**
 * Widget Phil'O de l'écran d'accueil Android, pendant du widget iPhone
 * (ios/AffirmationWidget/AffirmationWidget.swift).
 *
 * Même contrat : l'app écrit sous la clé `widget_content_json` un JSON
 * `{mode, affirmations, currentIndex, updatedAt}` (home_widget, côté Dart :
 * lib/custom_code/actions/sync_widget_content.dart). L'affirmation affichée
 * est `currentIndex`, puis la suivante à chaque nouvelle heure.
 *
 * Deux mises en page, choisies selon la largeur du widget : le format large
 * du prototype (l'affirmation à gauche, Phil' assis à droite) et un petit
 * format (l'affirmation en haut, Phil' dans le coin).
 */
class AffirmationWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val affirmation = currentAffirmation(widgetData)
        for (id in appWidgetIds) {
            // Largeur inconnue (certains lanceurs) : le petit format, qui
            // tient à toutes les tailles.
            val width = appWidgetManager.getAppWidgetOptions(id)
                ?.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0) ?: 0
            val layout = if (width >= LARGE_MIN_WIDTH_DP) {
                R.layout.affirmation_widget_large
            } else {
                R.layout.affirmation_widget
            }
            val views = RemoteViews(context.packageName, layout).apply {
                setTextViewText(R.id.widget_affirmation, affirmation)
                setOnClickPendingIntent(R.id.widget_root, openApp(context))
            }
            appWidgetManager.updateAppWidget(id, views)
        }
        scheduleNextHour(context)
    }

    /** Le widget a changé de taille : on reprend la bonne mise en page. */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        super.onAppWidgetOptionsChanged(context, appWidgetManager, appWidgetId, newOptions)
        onUpdate(
            context,
            appWidgetManager,
            intArrayOf(appWidgetId),
            HomeWidgetPlugin.getData(context),
        )
    }

    override fun onDisabled(context: Context) {
        super.onDisabled(context)
        (context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager)
            ?.cancel(refreshIntent(context))
    }

    private fun currentAffirmation(widgetData: SharedPreferences): String {
        val payload = try {
            widgetData.getString(STORAGE_KEY, null)?.let(::JSONObject)
        } catch (_: Exception) {
            null
        }
        val list = payload?.optJSONArray("affirmations")
        val affirmations = (0 until (list?.length() ?: 0))
            .mapNotNull { list?.optString(it) }
            .filter { it.isNotBlank() }
        if (payload == null) {
            return FALLBACK[hoursSince(null) % FALLBACK.size]
        }
        if (affirmations.isEmpty()) {
            return "Ouvre Phil'O pour configurer ton widget."
        }
        val index = payload.optInt("currentIndex", 0) + hoursSince(payload.optString("updatedAt"))
        return affirmations[Math.floorMod(index, affirmations.size)]
    }

    /**
     * Heures entamées depuis [updatedAt] (date ISO en UTC écrite par Dart,
     * `2026-11-02T10:53:19.123456Z`), ou depuis 1970 sans date.
     */
    private fun hoursSince(updatedAt: String?): Int {
        val start = try {
            if (updatedAt.isNullOrBlank() || updatedAt.length < 19) {
                0L
            } else {
                SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US)
                    .apply { timeZone = TimeZone.getTimeZone("UTC") }
                    .parse(updatedAt.substring(0, 19))?.time ?: 0L
            }
        } catch (_: Exception) {
            0L
        }
        val hour = 60 * 60 * 1000L
        return ((System.currentTimeMillis() / hour) - (start / hour)).coerceAtLeast(0).toInt()
    }

    private fun openApp(context: Context): PendingIntent {
        val intent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?: Intent(context, MainActivity::class.java)
        return PendingIntent.getActivity(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    /** Redessine le widget au début de l'heure suivante. */
    private fun scheduleNextHour(context: Context) {
        val alarms = context.getSystemService(Context.ALARM_SERVICE) as? AlarmManager ?: return
        val next = Calendar.getInstance().apply {
            add(Calendar.HOUR_OF_DAY, 1)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 5)
            set(Calendar.MILLISECOND, 0)
        }
        alarms.set(AlarmManager.RTC, next.timeInMillis, refreshIntent(context))
    }

    private fun refreshIntent(context: Context): PendingIntent {
        val ids = AppWidgetManager.getInstance(context)
            .getAppWidgetIds(ComponentName(context, AffirmationWidgetProvider::class.java))
        val intent = Intent(context, AffirmationWidgetProvider::class.java).apply {
            action = AppWidgetManager.ACTION_APPWIDGET_UPDATE
            putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
        }
        return PendingIntent.getBroadcast(
            context,
            0,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private companion object {
        const val STORAGE_KEY = "widget_content_json"

        /** À partir de cette largeur (dp), le format large du prototype. */
        const val LARGE_MIN_WIDTH_DP = 220

        /** Affirmations de secours, les mêmes que sur iPhone. */
        val FALLBACK = listOf(
            "Je mérite de belles choses.",
            "Je suis capable d’avancer à mon rythme.",
            "Je fais confiance à mon chemin.",
            "Je choisis de voir le positif aujourd’hui.",
            "Ma force est plus grande que mes doutes.",
            "Chaque petit pas compte.",
            "Je mérite le calme et la sérénité.",
            "J’aime la personne que je deviens.",
            "J’accueille cette journée avec confiance.",
            "Je peux créer une vie qui me ressemble.",
            "Je suis digne d’amour et de respect.",
            "Je m’autorise le bonheur.",
            "Je progresse chaque jour.",
            "Je mérite de prendre soin de moi.",
        )
    }
}
