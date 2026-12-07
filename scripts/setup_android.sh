#!/usr/bin/env bash
# Run after `flutter create`. Adds permissions, background audio service
# and the AudioServiceActivity needed for lock screen / notification controls.
set -e

MANIFEST=android/app/src/main/AndroidManifest.xml

sed -i 's|<application|<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.WAKE_LOCK"/>\n    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>\n    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>\n    <application android:usesCleartextTraffic="true"|' "$MANIFEST"

sed -i 's|android:label="[^"]*"|android:label="YUTA Music"|' "$MANIFEST"

sed -i 's|</application>|    <service android:name="com.ryanheise.audioservice.AudioService" android:foregroundServiceType="mediaPlayback" android:exported="true"><intent-filter><action android:name="android.media.browse.MediaBrowserService"/></intent-filter></service>\n    <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true"><intent-filter><action android:name="android.intent.action.MEDIA_BUTTON"/></intent-filter></receiver>\n    </application>|' "$MANIFEST"

KT=$(find android/app/src/main -name MainActivity.kt | head -n1)
PKG=$(grep -m1 '^package ' "$KT")
cat > "$KT" <<EOF
$PKG

import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity()
EOF

echo "Android setup done"
