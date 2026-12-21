/// 보안이 필요 없는 로컬 설정 값의 키.
/// 토큰처럼 민감한 값은 [StorageKey] 와 SecureStorage 를 사용한다.
enum PreferenceKey {
  permissionGuideShown,
  deviceId,
  analyticsOptOut,
  watchFirstDataSent,
  completedHealthScheduleIds,
}
