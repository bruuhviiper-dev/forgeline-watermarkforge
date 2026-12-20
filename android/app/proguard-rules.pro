# Flutter
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# In-App Purchase
-keep class com.android.billingclient.** { *; }

# File Picker
-keep class com.mr.flutter.plugin.filepicker.** { *; }

# Kotlin
-keep class kotlin.** { *; }
-keep class kotlinx.** { *; }
-dontwarn kotlin.**

# Play Core (Flutter deferred components â€” not used but referenced by Flutter engine)
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }

# Reduce R8 memory: keep ads SDK classes to avoid deep analysis
-keep class com.google.ads.** { *; }
-keep class com.google.android.gms.ads.** { *; }
-dontwarn com.google.android.gms.ads.**
-dontwarn com.google.ads.**