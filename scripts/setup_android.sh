#!/usr/bin/env bash
# Run after `flutter create`. Adds permissions, background audio service,
# the AudioServiceActivity needed for lock screen / notification controls,
# and the YUTA Music launcher + notification icons.
set -e

MANIFEST=android/app/src/main/AndroidManifest.xml
RES=android/app/src/main/res

# Add the tools namespace for AudioService manifest lint suppression.
if ! grep -q 'xmlns:tools=' "$MANIFEST"; then
  sed -i 's|<manifest |<manifest xmlns:tools="http://schemas.android.com/tools" |' "$MANIFEST"
fi

sed -i 's|<application|<uses-permission android:name="android.permission.INTERNET"/>\n    <uses-permission android:name="android.permission.WAKE_LOCK"/>\n    <uses-permission android:name="android.permission.FOREGROUND_SERVICE"/>\n    <uses-permission android:name="android.permission.FOREGROUND_SERVICE_MEDIA_PLAYBACK"/>\n    <uses-permission android:name="android.permission.POST_NOTIFICATIONS"/>\n    <uses-permission android:name="android.permission.READ_MEDIA_AUDIO"/>\n    <uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32"/>\n    <uses-permission android:name="android.permission.MANAGE_EXTERNAL_STORAGE"/>\n    <uses-permission android:name="android.permission.REQUEST_IGNORE_BATTERY_OPTIMIZATIONS"/>\n    <application android:usesCleartextTraffic="true" android:requestLegacyExternalStorage="true"|' "$MANIFEST"

sed -i 's|android:label="[^"]*"|android:label="YUTA Music"|' "$MANIFEST"

sed -i 's|</application>|    <service android:name="com.ryanheise.audioservice.AudioService" android:foregroundServiceType="mediaPlayback" android:exported="true" android:stopWithTask="false" android:enabled="true" tools:ignore="Instantiable"><intent-filter><action android:name="android.media.browse.MediaBrowserService"/></intent-filter></service>\n    <receiver android:name="com.ryanheise.audioservice.MediaButtonReceiver" android:exported="true" tools:ignore="Instantiable"><intent-filter><action android:name="android.intent.action.MEDIA_BUTTON"/></intent-filter></receiver>\n    </application>|' "$MANIFEST"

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
        android:pathData="M54,8 C79.4,8 100,28.6 100,54 C100,79.4 79.4,100 54,100 C28.6,100 8,79.4 8,54 C8,28.6 28.6,8 54,8 Z"
        android:fillColor="#FF07130B"
        android:strokeColor="#FF24E66B"
        android:strokeWidth="4"/>
    <path android:pathData="M24,37 C40,28 67,28 84,37" android:strokeColor="#FF24E66B" android:strokeWidth="5" android:strokeLineCap="round"/>
    <path android:pathData="M29,49 C43,42 65,42 79,49" android:strokeColor="#FF24E66B" android:strokeWidth="5" android:strokeLineCap="round"/>
    <path android:pathData="M36,61 C46,56 60,56 70,61" android:strokeColor="#FF24E66B" android:strokeWidth="5" android:strokeLineCap="round"/>
    <path android:pathData="M70,31 L70,69 C70,76 62,80 57,75 C52,70 56,62 63,62 C65,62 67,63 68,64 L68,31 Z" android:fillColor="#FFFFFFFF"/>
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

# Keep the custom notification icon from being removed by resource shrinking.
mkdir -p "$RES/raw"
cat > "$RES/raw/keep.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<resources xmlns:tools="http://schemas.android.com/tools"
    tools:keep="@drawable/ic_notification" />
EOF

# Fail the build immediately if the media service/activity wiring is missing.
grep -q 'com.ryanheise.audioservice.AudioService' "$MANIFEST"
grep -q 'com.ryanheise.audioservice.MediaButtonReceiver' "$MANIFEST"
grep -q 'AudioServiceActivity' "$KT"

echo "Android background media setup verified"
