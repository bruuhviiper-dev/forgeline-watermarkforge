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

# Play Core (Flutter deferred components — not used but referenced by Flutter engine)
-dontwarn com.google.android.play.core.**
-keep class com.google.android.play.core.** { *; }
