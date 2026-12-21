# 릴리스 빌드에서 android.util.Log 의 v/d/i 호출을 제거한다(작업지시서 L1).
# 앱·라이브러리(서드파티 포함) 코드 모두에 적용된다. w/e 는 남으므로 값을 싣지 않는다.
# build.gradle.kts 의 release 에서 proguard-android-optimize.txt 와 함께 이 파일을 적용한다.
-assumenosideeffects class android.util.Log {
    public static int v(...);
    public static int d(...);
    public static int i(...);
}

# Crashlytics 스택 트레이스에 줄 번호가 나오게 한다.
-keepattributes SourceFile,LineNumberTable

# health-services-client 가 내부에 protobuf-lite 메시지를 쓰는데, protobuf-lite 는 필드를 리플렉션으로 찾으므로
# 필드 이름이 바뀌거나 지워지면 런타임에 깨진다.
-keepclassmembers class * extends com.google.protobuf.GeneratedMessageLite {
    <fields>;
}
