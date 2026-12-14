package cat.sergicastillo.clau

import android.content.Context
import android.content.pm.PackageManager
import android.media.midi.MidiDevice
import android.media.midi.MidiDeviceInfo
import android.media.midi.MidiManager
import android.media.midi.MidiOutputPort
import android.media.midi.MidiReceiver
import android.os.Handler
import android.os.Looper
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue

/**
 * Un piano digital connectat amb un cable (USB). Diu exactament quines tecles es toquen, també quan en comencen dues alhora.
 * Només s'escolta: Clau no envia res al piano. El mateix que MIDIInput.swift.
 */
class MidiInput(context: Context) {
    var connected by mutableStateOf(false)
        private set
    var name by mutableStateOf<String?>(null)
        private set

    /** Cada tecla que es prem: quina i en quin moment (rellotge de `Clock`). */
    var onNote: ((Int, Double) -> Unit)? = null
    var onRelease: ((Int, Double) -> Unit)? = null

    private val main = Handler(Looper.getMainLooper())
    private val manager: MidiManager? =
        if (context.packageManager.hasSystemFeature(PackageManager.FEATURE_MIDI)) context.getSystemService(MidiManager::class.java) else null
    private val open = mutableMapOf<Int, Pair<MidiDevice, List<MidiOutputPort>>>()
    private var started = false

    fun start() {
        val manager = manager ?: return
        if (started) return
        started = true
        manager.registerDeviceCallback(object : MidiManager.DeviceCallback() {
            override fun onDeviceAdded(device: MidiDeviceInfo) = connect(device)
            override fun onDeviceRemoved(device: MidiDeviceInfo) = disconnect(device)
        }, main)
        @Suppress("DEPRECATION")
        for (device in manager.devices) connect(device)
    }

    private fun connect(info: MidiDeviceInfo) {
        val manager = manager ?: return
        // Un aparell que envia notes: té ports de sortida (de l'aparell cap a l'app).
        if (info.outputPortCount == 0 || open.containsKey(info.id)) return
        manager.openDevice(info, { device ->
            if (device == null) return@openDevice
            val ports = (0 until info.outputPortCount).mapNotNull { device.openOutputPort(it) }
            ports.forEach { it.connect(Receiver()) }
            open[info.id] = device to ports
            refresh()
        }, main)
    }

    private fun disconnect(info: MidiDeviceInfo) {
        open.remove(info.id)?.let { (device, ports) ->
            ports.forEach { it.close() }
            device.close()
        }
        refresh()
    }

    private fun refresh() {
        connected = open.isNotEmpty()
        name = open.values.firstOrNull()?.first?.info?.properties?.let {
            it.getString(MidiDeviceInfo.PROPERTY_PRODUCT) ?: it.getString(MidiDeviceInfo.PROPERTY_NAME)
        }
    }

    private inner class Receiver : MidiReceiver() {
        private var status = 0

        override fun onSend(msg: ByteArray, offset: Int, count: Int, timestamp: Long) {
            val time = if (timestamp > 0) timestamp / 1e9 else Clock.now()
            var i = offset
            val end = offset + count
            while (i < end) {
                val byte = msg[i].toInt() and 0xFF
                if (byte >= 0xF8) { i++; continue } // Rellotge i altres missatges d'un byte.
                if (byte >= 0x80) {
                    status = byte
                    i++
                    continue
                }
                // Dades: nota i força, amb l'estat d'ara (també quan el piano no el repeteix).
                val type = status and 0xF0
                if ((type == 0x90 || type == 0x80) && i + 1 < end) {
                    val note = msg[i].toInt() and 0x7F
                    val velocity = msg[i + 1].toInt() and 0x7F
                    if (type == 0x90 && velocity > 0) main.post { onNote?.invoke(note, time) }
                    else main.post { onRelease?.invoke(note, time) }
                    i += 2
                } else {
                    i += if (type == 0xC0 || type == 0xD0) 1 else 2
                }
            }
        }
    }
}
