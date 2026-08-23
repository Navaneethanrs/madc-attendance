# Keep Mobile Scanner plugin classes
-keep class dev.steenbakker.mobile_scanner.** { *; }
-keepclassmembers class dev.steenbakker.mobile_scanner.** { *; }

# Keep ML Kit Barcode Scanning classes
-keep class com.google.mlkit.** { *; }
-keepclassmembers class com.google.mlkit.** { *; }
-keep class com.google.android.gms.** { *; }
-keepclassmembers class com.google.android.gms.** { *; }

# Prevent obfuscation of native methods and classes
-keepclasseswithmembernames class * {
    native <methods>;
}
