# Reglas de R8 para Rayita. El plugin de Flutter ya agrega las suyas (motor y plugins);
# aquí solo se evitan avisos por clases opcionales que el motor menciona.

# Instalación diferida de componentes (Play Core): Rayita no la usa.
-dontwarn com.google.android.play.core.**
-dontwarn io.flutter.embedding.engine.deferredcomponents.**

# Para que los reportes de fallos conserven número de línea y archivo.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# WorkManager (lo trae el SDK de anuncios) guarda su estado con Room, que busca la clase
# generada WorkDatabase_Impl por nombre. Si R8 la renombra, la app se cierra al abrir:
# "Failed to create an instance of androidx.work.impl.WorkDatabase".
-keep class * extends androidx.room.RoomDatabase
-keep class androidx.work.impl.WorkDatabase_Impl { *; }
-dontwarn androidx.room.paging.**

# flutter_local_notifications guarda los avisos programados con Gson (reflexión): sin estas
# reglas, R8 renombra sus clases y los avisos dejan de leerse tras reiniciar o actualizar.
-keep class com.dexterous.** { *; }
-keepattributes Signature
-keepattributes *Annotation*
-keep class * extends com.google.gson.reflect.TypeToken
-keep class com.google.gson.reflect.TypeToken { *; }
-keepclassmembers,allowobfuscation class * {
  @com.google.gson.annotations.SerializedName <fields>;
}
