package com.qorvex.qorvex

import android.service.notification.NotificationListenerService

class MediaListener : NotificationListenerService() {
    companion object { var instance: MediaListener? = null }
    override fun onListenerConnected() { instance = this }
    override fun onListenerDisconnected() { instance = null }
}
