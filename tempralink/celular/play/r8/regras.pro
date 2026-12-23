# Regras do R8 do projeto (play\r8\r8.ps1 junta com as das bibliotecas, as do
# aapt2 e as classes que o Pascal chama por JNI).

# O lado Java da FMX e as pontes do app (play\java): o Pascal chama tudo pelo
# nome, e a FMX ainda tem os metodos nativos.
-keep class com.embarcadero.** { *; }
-keep class com.tempraturbo.** { *; }

# Classes que faltam e nao fazem falta: a anotacao AutoValue so serve para
# compilar, e os R dos play-services que a RAD traz so como jar, sem recursos, ja
# faltavam no dex do d8.
-dontwarn com.google.auto.value.**
-dontwarn com.google.android.gms.base.R$*
-dontwarn com.google.android.gms.maps.R$*

# Erros da Play legiveis com o mapping.txt
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile

# --- O padrao do Android Gradle Plugin (proguard-android-optimize.txt)
-allowaccessmodification
-dontusemixedcaseclassnames
-keepattributes AnnotationDefault,RuntimeVisibleAnnotations,RuntimeVisibleParameterAnnotations,RuntimeVisibleTypeAnnotations
-keepclasseswithmembernames,includedescriptorclasses class * {
    native <methods>;
}
-keepclassmembers public class * extends android.view.View {
    void set*(***);
    *** get*();
}
-keepclassmembers class * extends android.app.Activity {
    public void *(android.view.View);
}
-keepclassmembers enum * {
    public static **[] values();
    public static ** valueOf(java.lang.String);
}
-keepclassmembers class * implements android.os.Parcelable {
    public static final ** CREATOR;
}
-keepclassmembers class * {
    @android.webkit.JavascriptInterface <methods>;
}
-keep class androidx.annotation.Keep
-keep @androidx.annotation.Keep class * { *; }
-keepclasseswithmembers class * { @androidx.annotation.Keep <methods>; }
-keepclasseswithmembers class * { @androidx.annotation.Keep <fields>; }
-keepclasseswithmembers class * { @androidx.annotation.Keep <init>(...); }
-dontwarn android.support.**
-dontwarn androidx.**

# --- As regras de consumo das bibliotecas que a RAD traz so como jar
#     (lib\android\release), copiadas das AARs originais.
# core
-keep class androidx.core.app.CoreComponentFactory { <init>(); }
# lifecycle
-keepclassmembers enum androidx.lifecycle.Lifecycle$Event { <fields>; }
-keep !interface * implements androidx.lifecycle.LifecycleObserver { }
-keep class * implements androidx.lifecycle.GeneratedAdapter { <init>(...); }
-keepclassmembers class ** { @androidx.lifecycle.OnLifecycleEvent *; }
-keepclassmembers class androidx.lifecycle.ReportFragment$LifecycleCallbacks { *; }
-keepclassmembers,allowobfuscation class * extends androidx.lifecycle.ViewModel { <init>(); }
-keepclassmembers,allowobfuscation class * extends androidx.lifecycle.AndroidViewModel { <init>(android.app.Application); }
# savedstate
-keepclassmembers,allowobfuscation class * implements androidx.savedstate.SavedStateRegistry$AutoRecreated { <init>(); }
# fragment: o FragmentFactory cria por reflexao
-if public class ** extends androidx.fragment.app.Fragment
-keep public class <1> { public <init>(); }
# versionedparcelable
-keep class * implements androidx.versionedparcelable.VersionedParcelable
-keep public class androidx.**Parcelizer { *; }
-keep public class androidx.versionedparcelable.ParcelImpl
# room (o banco do WorkManager)
-keep class * extends androidx.room.RoomDatabase
-dontwarn androidx.room.paging.**
# startup
-keepnames class * extends androidx.startup.Initializer
-keep class * extends androidx.startup.Initializer { <init>(); }
