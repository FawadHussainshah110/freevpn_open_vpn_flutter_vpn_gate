package com.example.free_vpn

import io.flutter.embedding.android.FlutterActivity
import id.laskarmedia.openvpn_flutter.OpenVPNFlutterPlugin
import android.content.Intent
import android.app.Activity

class MainActivity : FlutterActivity() {
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        OpenVPNFlutterPlugin.connectWhileGranted(requestCode == 24 && resultCode == Activity.RESULT_OK)
    }
}
