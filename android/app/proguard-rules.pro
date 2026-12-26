# Python (Chaquopy) imports this class by name to report progress. Without the
# rule R8 renames it and progress silently stops, in release builds only.
-keep class com.domark.domark.ProgressBridge { *; }
