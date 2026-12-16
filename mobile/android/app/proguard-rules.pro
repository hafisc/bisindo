# Aturan R8 untuk build release (isMinifyEnabled = true).

# MediaPipe Tasks: kode native mencari kelas dan method Java lewat nama aslinya
# (JNI), misalnya TaskRunner dan callback hasil deteksi. Tanpa aturan ini R8
# mengganti nama kelas tersebut dan Hand Landmarker crash saat layar Scan dibuka.
-keep class com.google.mediapipe.** { *; }
-dontwarn com.google.mediapipe.**

# MediaPipe mencatat log lewat Flogger. Flogger mencari kelas pemanggil dengan
# membaca stack dan mencocokkan nama kelasnya sendiri; bila R8 mengganti nama
# kelas itu, inisialisasi com.google.mediapipe.framework.Graph gagal dengan
# "no caller found on the stack" dan titik tangan tidak pernah muncul di APK
# release.
-keep class com.google.common.flogger.** { *; }
-dontwarn com.google.common.flogger.**

# Konfigurasi task MediaPipe dibaca sebagai protobuf lite, yang mengakses field
# lewat refleksi.
-keep class com.google.protobuf.** { *; }
-keep class * extends com.google.protobuf.GeneratedMessageLite { *; }
-dontwarn com.google.protobuf.**

# Dipakai refleksi dan callback JNI MediaPipe.
-keepattributes *Annotation*,Signature,InnerClasses,EnclosingMethod
-keepclasseswithmembernames class * {
    native <methods>;
}

# Dependensi waktu kompilasi yang dirujuk MediaPipe tetapi tidak ada saat runtime.
-dontwarn javax.annotation.**
-dontwarn javax.lang.model.**
-dontwarn com.google.auto.value.**
