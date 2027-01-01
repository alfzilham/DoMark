# Python (Chaquopy) imports this class by name to report progress. Without the
# rule R8 renames it and progress silently stops, in release builds only.
-keep class com.domark.domark.ProgressBridge { *; }

# WorkManager (update check) creates its Room database by reflection when the app
# starts. Without the constructor the release build crashes on launch.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
