# Picked up by the Flutter Gradle plugin for release builds.
#
# The Mobile Ads SDK brings in Room 2.2.5 and WorkManager 2.7.0. Their own rules
# keep these classes but not the constructors, which R8 in full mode then
# removes. Both libraries create them by reflection, so without these rules the
# release app crashes on start ("Failed to create an instance of WorkDatabase").
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class * extends androidx.work.InputMerger { <init>(); }
