# ML Kit text recognition: skip optional language packs we don't bundle
-dontwarn com.google.mlkit.vision.text.**

# ZEGOCLOUD
-keep class **.zego.** { *; }
-dontwarn com.zego.**