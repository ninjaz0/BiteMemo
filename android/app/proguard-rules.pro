-keepattributes *Annotation*
-keep class kotlinx.serialization.** { *; }
-keepclassmembers class **$$serializer { *; }
-keepclasseswithmembers class * {
    @kotlinx.serialization.Serializable <fields>;
}
-keep class androidx.room.** { *; }
-keep class com.yuxuanwu.bitememo.data.** { *; }
-keep class com.yuxuanwu.bitememo.domain.backup.** { *; }
