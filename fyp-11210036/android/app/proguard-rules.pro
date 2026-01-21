# Flutter wrapper
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }

# SQLite database - comprehensive rules
-keep class org.sqlite.** { *; }
-keep class org.sqlite.database.** { *; }
-keep class com.tekartik.sqflite.** { *; }
-dontwarn org.sqlite.**
-keepclassmembers class * {
  @android.webkit.JavascriptInterface <methods>;
}

# SQLite Native
-keep class net.sqlcipher.** { *; }
-keep class net.sqlcipher.database.** { *; }
-dontwarn net.sqlcipher.**

# Google Sign-In
-keep class com.google.android.gms.** { *; }
-dontwarn com.google.android.gms.**

# Google APIs
-keep class com.google.api.** { *; }
-dontwarn com.google.api.**

# Gson (used by various libraries)
-keepattributes Signature
-keepattributes *Annotation*
-keep class sun.misc.Unsafe { *; }
-keep class com.google.gson.** { *; }

# Notifications
-keep class androidx.core.app.** { *; }
-keep class * extends androidx.core.app.NotificationCompat$Style

# Image Picker
-keep class androidx.exifinterface.** { *; }

# ML Kit Text Recognition
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**

# Keep generic signature of Call, Response (R8 full mode strips signatures from non-kept items)
-keep,allowobfuscation,allowshrinking interface retrofit2.Call
-keep,allowobfuscation,allowshrinking class retrofit2.Response

# OkHttp
-dontwarn okhttp3.**
-dontwarn okio.**

# Keep all model classes (adjust package names as needed)
-keep class com.example.flutter_application_1.** { *; }

# Google Play Core (for deferred components - dontwarn if not used)
-dontwarn com.google.android.play.core.splitcompat.SplitCompatApplication
-dontwarn com.google.android.play.core.splitinstall.**
-dontwarn com.google.android.play.core.tasks.**
