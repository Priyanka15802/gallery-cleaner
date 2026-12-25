# ML Kit finds its parts by name and makes them with an empty constructor. Without this rule the
# release build throws those constructors away, and then no text and no face can be read.
-keep class * implements com.google.firebase.components.ComponentRegistrar { <init>(); }
