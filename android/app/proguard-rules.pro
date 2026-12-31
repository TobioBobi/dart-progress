# WorkManager's Room database is created reflectively during AndroidX Startup.
# Retain its generated no-arg constructor under R8 full mode.
-keep class androidx.work.impl.WorkDatabase_Impl {
    public <init>();
}
