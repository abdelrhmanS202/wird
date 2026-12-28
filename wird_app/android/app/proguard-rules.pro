# Flutter & Android R8 / ProGuard keep rules for Wird App
-keep class io.flutter.app.** { *; }
-keep class io.flutter.plugin.** { *; }
-keep class io.flutter.util.** { *; }
-keep class io.flutter.view.** { *; }
-keep class io.flutter.** { *; }
-keep class io.flutter.plugins.** { *; }
-keep class es.antonborri.home_widget.** { *; }
-keep class com.dexterous.flutterlocalnotifications.** { *; }

# Keep Android entry points in com.wird.app.wird_app (while allowing R8 shrinking/obfuscation of internal helpers)
-keep public class com.wird.app.wird_app.** extends android.app.Activity
-keep public class com.wird.app.wird_app.** extends androidx.activity.ComponentActivity
-keep public class com.wird.app.wird_app.** extends android.app.Service
-keep public class com.wird.app.wird_app.** extends android.content.BroadcastReceiver
-keep public class com.wird.app.wird_app.** extends android.appwidget.AppWidgetProvider
-keep public class com.wird.app.wird_app.** extends android.widget.RemoteViewsService
-keep public class com.wird.app.wird_app.** extends android.accessibilityservice.AccessibilityService
-keep public class com.wird.app.wird_app.** extends android.net.VpnService

# Keep JSON / Gson serialization models
-keep class com.google.gson.** { *; }
-keepattributes Signature, *Annotation*
-keepclassmembers class com.wird.app.wird_app.protection.SoundCatalogEntry { *; }
-keepclassmembers class com.wird.app.wird_app.protection.SpiritualAyahItem { *; }
-keepclassmembers class com.wird.app.wird_app.WirdListRemoteViewsFactory$WirdItem { *; }

-dontwarn javax.annotation.**
-dontwarn org.bouncycastle.**
-dontwarn com.google.errorprone.**
