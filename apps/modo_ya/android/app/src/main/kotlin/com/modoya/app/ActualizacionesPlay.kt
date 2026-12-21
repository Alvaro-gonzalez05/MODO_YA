package com.modoya.app

import android.app.Activity
import android.app.AlertDialog
import android.util.Log
import android.widget.Toast
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability

/** Google Play confirma qué versión puede instalar este usuario, incluso en lanzamientos parciales. */
internal class ActualizacionesPlay(private val actividad: Activity) {
    private val gestor = AppUpdateManagerFactory.create(actividad)
    private var activa = false
    private var consultando = false
    private var flujoEnCurso = false
    private var versionOfrecida: Int? = null
    private var descargaAvisada = false
    private var cancelacionCritica = false
    private var dialogo: AlertDialog? = null

    private val escucha = InstallStateUpdatedListener { estado ->
        if (estado.installStatus() == InstallStatus.DOWNLOADED) avisarDescarga()
    }

    init {
        gestor.registerListener(escucha)
    }

    fun reanudar() {
        activa = true
        consultar()
    }

    fun pausar() {
        activa = false
        descargaAvisada = false
    }

    fun cerrar() {
        activa = false
        dialogo?.dismiss()
        gestor.unregisterListener(escucha)
    }

    private fun consultar() {
        if (!activa || consultando || flujoEnCurso) return
        consultando = true
        gestor.appUpdateInfo.addOnCompleteListener { tarea ->
            consultando = false
            if (!activa || actividad.isFinishing || !tarea.isSuccessful) return@addOnCompleteListener
            val info = tarea.result
            when {
                info.updateAvailability() == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS ->
                    iniciar(info, AppUpdateType.IMMEDIATE)
                info.installStatus() == InstallStatus.DOWNLOADED -> avisarDescarga()
                info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE -> {
                    // La prioridad se define al publicar la versión en Play. Las mejoras normales permiten seguir usando la app.
                    val esCritica = info.updatePriority() >= 4 && info.isUpdateTypeAllowed(AppUpdateType.IMMEDIATE)
                    when {
                        cancelacionCritica && esCritica -> avisarObligatoria()
                        versionOfrecida == info.availableVersionCode() -> Unit
                        esCritica -> iniciar(info, AppUpdateType.IMMEDIATE)
                        info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE) -> iniciar(info, AppUpdateType.FLEXIBLE)
                        else -> Unit
                    }
                }
                else -> Unit
            }
        }
    }

    private fun iniciar(info: AppUpdateInfo, tipo: Int) {
        if (!info.isUpdateTypeAllowed(tipo)) return
        flujoEnCurso = true
        versionOfrecida = info.availableVersionCode()
        cancelacionCritica = false
        gestor.startUpdateFlow(info, actividad, AppUpdateOptions.newBuilder(tipo).build())
            .addOnCompleteListener { tarea ->
                flujoEnCurso = false
                if (!tarea.isSuccessful) {
                    Log.w("ActualizacionesPlay", "No se pudo iniciar la actualización", tarea.exception)
                    versionOfrecida = null
                    return@addOnCompleteListener
                }
                if (tipo == AppUpdateType.IMMEDIATE && tarea.result == Activity.RESULT_CANCELED) {
                    cancelacionCritica = true
                    avisarObligatoria()
                } else if (tarea.result == Activity.RESULT_OK) {
                    // Si la descarga terminó mientras la interfaz de Play estaba abierta, recuperamos su estado al volver.
                    consultar()
                } else if (tarea.result != Activity.RESULT_CANCELED) {
                    versionOfrecida = null
                }
            }
    }

    private fun avisarObligatoria() {
        if (!activa || actividad.isFinishing || dialogo?.isShowing == true) return
        dialogo = AlertDialog.Builder(actividad)
            .setTitle("Tenés que actualizar")
            .setMessage("Hay una actualización importante de MODO YA. Instalá la nueva versión para seguir usando la app.")
            .setCancelable(false)
            .setPositiveButton("Actualizar") { _, _ ->
                cancelacionCritica = false
                versionOfrecida = null
                consultar()
            }
            .setNegativeButton("Salir") { _, _ -> actividad.finish() }
            .show()
    }

    private fun avisarDescarga() {
        if (!activa || actividad.isFinishing || flujoEnCurso || descargaAvisada || dialogo?.isShowing == true) return
        descargaAvisada = true
        dialogo = AlertDialog.Builder(actividad)
            .setTitle("La actualización está lista")
            .setMessage("Reiniciá MODO YA para instalar la nueva versión.")
            .setPositiveButton("Reiniciar") { _, _ ->
                gestor.completeUpdate().addOnFailureListener {
                    descargaAvisada = false
                    versionOfrecida = null
                    if (activa) Toast.makeText(actividad, "No se pudo instalar. Volvé a intentar más tarde.", Toast.LENGTH_LONG).show()
                }
            }
            .setNegativeButton("Más tarde", null)
            .show()
    }
}
