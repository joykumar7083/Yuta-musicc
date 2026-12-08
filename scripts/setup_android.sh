#!/usr/bin/env bash
# Run after `flutter create`. Adds permissions, background audio service,
# the AudioServiceActivity needed for lock screen / notification controls,
# and the YUTA Music launcher + notification icons (launcher uses the uploaded logo).
set -e

MANIFEST=android/app/src/main/AndroidManifest.xml
RES=android/app/src/main/res
LOGO=assets/images/yuta_logo.png

if [ ! -f "$LOGO" ]; then
  echo "Missing $LOGO. Upload the YUTA logo PNG to that path." >&2
  exit 1
fi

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

# ---- YUTA MUSIC launcher icon: the uploaded logo, every density --------------
# Old adaptive vector icon is removed so the logo PNG is what Android shows.
rm -rf "$RES/mipmap-anydpi-v26"
for pair in mdpi:48 hdpi:72 xhdpi:96 xxhdpi:144 xxxhdpi:192; do
  d=${pair%%:*}
  s=${pair##*:}
  mkdir -p "$RES/mipmap-$d"
  convert "$LOGO" -resize "${s}x${s}" "$RES/mipmap-$d/ic_launcher.png"
  cp "$RES/mipmap-$d/ic_launcher.png" "$RES/mipmap-$d/ic_launcher_round.png"
done

# ---- Monochrome status-bar / notification icon ------------------------------
mkdir -p "$RES/drawable"
cat > "$RES/drawable/ic_notification.xml" <<'EOF'
<?xml version="1.0" encoding="utf-8"?>
<vector xmlns:android="http://schemas.android.com/apk/res/android"
    android:width="24dp"
    android:height="24dp"
    android:viewportWidth="24"
    android:viewportHeight="24">
    <path
        android:pathData="M2.5,8.5 Q12,2.5 21.5,8.5"
        android:strokeColor="#FFFFFFFF"
        android:strokeWidth="2.4"
        android:strokeLineCap="round"
        android:fillColor="#00000000"/>
    <path
        android:pathData="M5,13 Q12,9 19,13"
        android:strokeColor="#FFFFFFFF"
        android:strokeWidth="2.4"
        android:strokeLineCap="round"
        android:fillColor="#00000000"/>
    <path
        android:pathData="M7.8,17.4 Q12,15 16.2,17.4"
        android:strokeColor="#FFFFFFFF"
        android:strokeWidth="2.4"
        android:strokeLineCap="round"
        android:fillColor="#00000000"/>
    <path
        android:pathData="M12,19.5a1.6,1.6 0,1 1,0 3.2a1.6,1.6 0,1 1,0 -3.2"
        android:fillColor="#FFFFFFFF"/>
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
grep -q 'stopWithTask="false"' "$MANIFEST"
grep -q 'AudioServiceActivity' "$KT"

echo "Android background media setup verified"
