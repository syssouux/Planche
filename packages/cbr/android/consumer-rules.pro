# junrar journalise via slf4j ; rien d'autre n'est chargé par réflexion
-dontwarn org.slf4j.**
-keep class org.slf4j.nop.** { *; }
