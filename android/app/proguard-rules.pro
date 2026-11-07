# Plugin registration uses this stable entry point. Remaining plugin rules are
# merged from their Android libraries; do not disable shrinking globally.
-keep class io.flutter.plugins.GeneratedPluginRegistrant {
    public static void registerWith(io.flutter.embedding.engine.FlutterEngine);
}
# Preserve annotations used by Android/plugin tooling.
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
