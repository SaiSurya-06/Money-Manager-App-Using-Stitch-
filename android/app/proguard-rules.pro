# ==============================================================================
# Money Manager V2 - Enterprise ProGuard / R8 Obfuscation & Security Rules
# ==============================================================================

# Flutter Core Rules
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.**  { *; }
-keep class io.flutter.util.**  { *; }
-keep class io.flutter.view.**  { *; }
-keep class io.flutter.**  { *; }
-keep class io.flutter.plugins.**  { *; }

# SQLite & Storage Security
-keep class com.tekartik.sqflite.** { *; }
-keep class net.sqlcipher.** { *; }

# Security: Strip all debug logging in release builds to prevent financial data leaks
-assumenosideeffects class android.util.Log {
    public static boolean isLoggable(java.lang.String, int);
    public static int v(...);
    public static int d(...);
    public static int i(...);
    public static int w(...);
}

# Preserve Native Asset bindings & JNI
-keepclasseswithmembernames class * {
    native <methods>;
}

# AndroidX & Material
-keep class com.google.android.material.** { *; }
-dontwarn com.google.android.material.**
