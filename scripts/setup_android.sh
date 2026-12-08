#!/usr/bin/env bash
# Run after `flutter create`. Adds permissions, background audio service,
# the AudioServiceActivity needed for lock screen / notification controls,
# and the YUTA Music launcher + notification icons.
set -e

MANIFEST=android/app/src/main/AndroidManifest.xml
RES=android/app/src/main/res

sed -i 's|<application|<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.WAKE_LOCK"/>\n    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>\n    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>\n    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>\n    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO"/>\n    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32"/>\n    <uses-permission android:name="android.permission.MANAGE_EXTERNAL_STORAGE"/>\n    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS"/>\n    <application android:usesCleartextTraffic="true" android:requestLegacyExternalStorage="true"|' "$MANIFEST"

sed -i 's|android:label="[^"]*"|android:label="YUTA Music"|' "$MANIFEST"

sed -i 's|</application>|    <service android:name="com.ryanheise.audioservice.AudioService" android:foregroundServiceType="mediaPlayback" android:exported="true"><intent-filter><action android:name="android.media.browse.MediaBrowserService"/></intent-filter></service>\n    <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true"><intent-filter><action android:name="android.intent.action.MEDIA_BUTTON"/></intent-filter></receiver>\n    </application>|' "$MANIFEST"

KT=$(find android/app/src/main -name MainActivity.kt | head -n1)
PKG=$(grep -m1 '^package ' "$KT")
cat > "$KT" <<EOF
$PKG

import com.ryanheise.audioservice.AudioServiceActivity

class MainActivity : AudioServiceActivity()
EOF

# ---- YUTA MUSIC icons -------------------------------------------------------
mkdir -p "$RES/drawable" "$RES/mipmap-anydpi-v26"

# Adaptive launcher icon: dark glass background + neon green "Y" with sound waves
cat > "$RES/drawable/ic_launcher_background.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<shape xmlns:android="http://schemas.android.com/apk/res/android" android:shape="rectangle">
    <gradient android:angle="315" android:startColor="#FF16291D" android:endColor="#FF050806"/>
</shape>
EOF

cat > "$RES/drawable/ic_launcher_foreground.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <path
        android:pathData="M33,35 L50,58 L67,35 M50,58 L50,78"
        android:strokeColor="#FF2EE66B"
        android:strokeWidth="9"
        android:strokeLineCap="round"
        android:strokeLineJoin="round"/>
    <path
        android:pathData="M76,40 Q82,48 76,56"
        android:strokeColor="#CC2EE66B"
        android:strokeWidth="3.5"
        android:strokeLineCap="round"/>
    <path
        android:pathData="M82,34 Q94,48 82,62"
        android:strokeColor="#802EE66B"
        android:strokeWidth="3.5"
        android:strokeLineCap="round"/>
</vector>
EOF

for NAME in ic_launcher ic_launcher_round; do
cat > "$RES/mipmap-anydpi-v26/$NAME.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<adaptive-icon xmlns:android="http://schemas.android.com/apk/res/android">
    <background android:drawable="@drawable/ic_launcher_background"/>
    <foreground android:drawable="@drawable/ic_launcher_foreground"/>
</adaptive-icon>
EOF
done

# Monochrome status-bar / notification icon
cat > "$RES/drawable/ic_notification.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:pathData="M6,5 L12,12.5 L18,5 M12,12.5 L12,19.5"
        android:strokeColor="#FFFFFFFF"
        android:strokeWidth="2.6"
        android:strokeLineCap="round"
        android:strokeLineJoin="round"/>
</vector>
EOF

echo "Android setup done"
