package com.widucorp.widu.presentation.component

import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.unit.Density

// 디자인(396px 프레임 ÷ 2)을 그대로 옮기면 실제 워치에서 작게 보여 비율을 유지한 채 전체를 키운다.
// 고정 배율이라 큰 워치(약 225dp)에서는 화면 대비 조금 작다. 맞추려면 screenWidthDp 기준으로 계산한다.
private const val PERMISSION_CONTENT_SCALE = 1.2f

/** 권한 관련 화면의 모든 dp·글자 크기를 [PERMISSION_CONTENT_SCALE]배로 키운다. */
@Composable
fun PermissionContentScale(content: @Composable () -> Unit) {
    val density = LocalDensity.current
    CompositionLocalProvider(
        LocalDensity provides Density(density.density * PERMISSION_CONTENT_SCALE, density.fontScale),
        content = content,
    )
}
