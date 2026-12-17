# OpenView

Open-source Android chart app by Hame Khanii. Original clean-room code — no third-party proprietary code or assets.

- Live candlestick charts (Binance public REST + WebSocket streams, no API key, no login)
- 12 symbols, 7 timeframes (1m–1w), MA20/MA50, volume, crosshair, pinch zoom, pan
- Unlimited drawings (trend line, horizontal line, rectangle), saved per symbol on-device
- Watchlist with 24h change
- Package `com.hame.openview`, minSdk 26, targetSdk 35

Build (no Gradle): `./build.sh` — aapt2 → javac → d8 → zipalign → apksigner. Needs JDK 17+ and Android SDK build-tools 35; override `JAVA_HOME` / `ANDROID_SDK` as needed. Signing keystore `openview.keystore` is generated on first build and kept for updates — do not publish it.

License: MIT (see LICENSE).
