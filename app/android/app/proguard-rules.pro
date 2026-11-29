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
