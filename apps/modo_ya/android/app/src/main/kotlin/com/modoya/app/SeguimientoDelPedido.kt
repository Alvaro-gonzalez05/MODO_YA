package com.modoya.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.graphics.drawable.Icon
import android.os.Build
import android.os.Bundle

/**
 * El seguimiento del pedido en la pantalla bloqueada: una sola notificación
 * fija por pedido, con la barra y la motito, que se actualiza en cada paso en
 * vez de apilar un aviso suelto por cada uno.
 *
 * Los avisos llegan de enviar-push como mensajes de **solo datos** (con
 * `seguimiento = "1"`), que Android no muestra solo: hay que dibujarlos acá.
 * Solo se los manda a los celulares que avisaron que saben hacerlo (columna
 * `push_tokens.seguimiento`, migración 0083); los de versiones anteriores
 * siguen recibiendo los avisos comunes.
 *
 * Es un receptor y no un servicio a propósito: el plugin de Firebase tampoco
 * usa el servicio (lo deja vacío) sino un receptor de la misma difusión, y
 * Android se la entrega a los dos. Así no hay que reemplazar nada del plugin
 * ni sumar dependencias, y anda con la app cerrada.
 *
 * Desde Android 16 usa el estilo de progreso, que además la promueve a
 * "actualización en vivo" (arriba en la barra de estado). Antes, la barra de
 * progreso común.
 */
class SeguimientoDelPedido : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val datos = intent.extras ?: return
        if (datos.getString("seguimiento") != "1") return
        val pedido = datos.getString("pedido") ?: return
        try {
            mostrar(context, pedido, datos)
        } catch (e: Exception) {
            // Una notificación que no se pudo armar no puede tirar la app.
            android.util.Log.e("Seguimiento", "No se pudo mostrar el pedido $pedido", e)
        }
    }

    private fun mostrar(c: Context, pedido: String, d: Bundle) {
        val nm = c.getSystemService(NotificationManager::class.java) ?: return
        if (!nm.areNotificationsEnabled()) return
        crearCanal(c, nm)

        val paso = d.getString("paso")?.toIntOrNull()?.coerceIn(0, PASOS.size - 1) ?: 0
        val fin = d.getString("fin") == "1"
        val llega = d.getString("llega").orEmpty()

        // Tocarla abre la app; desde ahí la barra de "en curso" lleva al pedido.
        val abrir = c.packageManager.getLaunchIntentForPackage(c.packageName)?.apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_SINGLE_TOP)
        }
        val alTocar = abrir?.let {
            PendingIntent.getActivity(
                c, pedido.hashCode(), it,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )
        }

        val b = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(c, CANAL)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(c)
        }
        b.setSmallIcon(R.drawable.ic_notificacion)
            .setColor(AMARILLO)
            .setContentTitle(d.getString("titulo").orEmpty())
            .setContentText(d.getString("texto").orEmpty())
            // La hora va arriba, al lado del nombre de la app: es lo primero
            // que se busca con el celular bloqueado.
            .setSubText(if (llega.isEmpty()) null else if (fin) llega else "llega $llega")
            .setShowWhen(false)
            .setOnlyAlertOnce(true)
            .setOngoing(!fin)
            .setAutoCancel(fin)
            .setCategory(if (fin) Notification.CATEGORY_STATUS else Notification.CATEGORY_PROGRESS)
            .setVisibility(Notification.VISIBILITY_PUBLIC)
        if (alTocar != null) b.setContentIntent(alTocar)
        // La de "entregado" se va sola a las dos horas: ya no hay nada que seguir.
        if (fin && Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) b.setTimeoutAfter(2 * 60 * 60 * 1000L)

        if (!fin) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.BAKLAVA) {
                b.setStyle(
                    Notification.ProgressStyle()
                        .setProgressSegments(listOf(33, 33, 34).map { Notification.ProgressStyle.Segment(it).setColor(AMARILLO) })
                        .setProgressPoints(listOf(33, 66).map { Notification.ProgressStyle.Point(it).setColor(AMARILLO) })
                        .setProgressTrackerIcon(Icon.createWithResource(c, R.drawable.seguimiento_moto))
                        .setProgress(PASOS[paso]),
                )
                // Pide que Android la muestre como actualización en vivo. Es un
                // pedido: el sistema la promueve si el usuario no lo apagó.
                b.extras.putBoolean("android.requestPromotedOngoing", true)
            } else {
                b.setProgress(100, PASOS[paso], false)
            }
        }

        nm.notify(pedido, ID, b.build())
    }

    private fun crearCanal(c: Context, nm: NotificationManager) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        if (nm.getNotificationChannel(CANAL) != null) return
        // Importancia por defecto y no alta: se actualiza varias veces y no
        // tiene que saltar en el medio de la pantalla cada vez. El primer aviso
        // suena una vez (setOnlyAlertOnce).
        val canal = NotificationChannel(CANAL, c.getString(R.string.canal_seguimiento), NotificationManager.IMPORTANCE_DEFAULT)
        canal.description = c.getString(R.string.canal_seguimiento_detalle)
        canal.lockscreenVisibility = Notification.VISIBILITY_PUBLIC
        nm.createNotificationChannel(canal)
    }

    companion object {
        const val CANAL = "seguimiento"
        private const val ID = 7301
        private const val AMARILLO = 0xFFFFC800.toInt()

        /** Cuánto de la barra está hecho en cada paso: confirmado, en la
         *  cocina, en camino, entregado. Coincide con los puntos de arriba. */
        private val PASOS = intArrayOf(6, 36, 72, 100)
    }
}
