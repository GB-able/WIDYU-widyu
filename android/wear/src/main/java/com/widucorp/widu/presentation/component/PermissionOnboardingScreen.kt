package com.widucorp.widu.presentation.component

import androidx.compose.foundation.ScrollState
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.res.vectorResource
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.Density
import androidx.compose.ui.unit.dp
import androidx.wear.compose.material.Button
import androidx.wear.compose.material.ButtonDefaults
import androidx.wear.compose.material.Icon
import androidx.wear.compose.material.Text
import androidx.wear.compose.ui.tooling.preview.WearPreviewDevices
import com.widucorp.widu.R
import com.widucorp.widu.presentation.theme.WidyuTheme

// 고정 배율이라 큰 워치(약 225dp)에서는 화면 대비 조금 작다. 맞추려면 screenWidthDp 기준으로 계산한다
private const val CONTENT_SCALE = 1.2f

@Composable
fun PermissionOnboardingScreen(
    scrollState: ScrollState,
    onConfirmClick: () -> Unit,
    modifier: Modifier = Modifier,
) {
    // 디자인(396px 프레임 ÷ 2)을 그대로 옮기면 실제 워치에서 작게 보여 비율을 유지한 채 전체를 키운다
    val density = LocalDensity.current
    CompositionLocalProvider(
        LocalDensity provides Density(density.density * CONTENT_SCALE, density.fontScale),
    ) {
        Column(
            modifier =
                modifier
                    .fillMaxSize()
                    .verticalScroll(scrollState)
                    .padding(horizontal = 16.dp, vertical = 28.dp),
            horizontalAlignment = Alignment.CenterHorizontally,
            verticalArrangement = Arrangement.Center,
        ) {
            Text(
                text = "필수 권한 안내",
                color = WidyuTheme.colors.white,
                style =
                    WidyuTheme.typography.semibold16
                        .copy(fontSize = 15.dp, lineHeight = 21.dp)
                        .toTextStyle(),
            )

            Spacer(modifier = Modifier.height(WidyuTheme.spacing.spaceSmall))

            Text(
                text = "심박수를 측정하려면\n아래 권한이 필요해요.",
                color = WidyuTheme.colors.gray300,
                style =
                    WidyuTheme.typography.medium12
                        .copy(lineHeight = 16.dp, textAlign = TextAlign.Center)
                        .toTextStyle(),
            )

            Spacer(modifier = Modifier.height(WidyuTheme.spacing.spaceSmall))

            Column(
                modifier =
                    Modifier
                        .width(137.dp)
                        .background(
                            color = WidyuTheme.colors.gray900,
                            shape = RoundedCornerShape(10.dp),
                        ).padding(WidyuTheme.spacing.spaceLarge),
            ) {
                PermissionContent(
                    resId = R.drawable.ic_notification,
                    title = "알림",
                    description = "측정 상태 알림",
                )

                Spacer(modifier = Modifier.height(WidyuTheme.spacing.spaceMedium))

                PermissionContent(
                    resId = R.drawable.ic_heart_rate,
                    title = "심박수",
                    description = "실시간 심박수 측정",
                )
            }

            Spacer(modifier = Modifier.height(WidyuTheme.spacing.spaceSmall))

            Text(
                text = "앱을 닫아도 측정하려면\n'항상 허용'이 필요해요.",
                color = WidyuTheme.colors.gray500,
                style =
                    WidyuTheme.typography.medium8
                        .copy(lineHeight = 12.dp, textAlign = TextAlign.Center)
                        .toTextStyle(),
            )

            Spacer(modifier = Modifier.height(WidyuTheme.spacing.spaceMedium))

            Button(
                onClick = onConfirmClick,
                modifier = Modifier.size(width = 65.dp, height = 28.dp),
                colors =
                    ButtonDefaults.buttonColors(
                        backgroundColor = WidyuTheme.colors.primary,
                        disabledBackgroundColor = WidyuTheme.colors.gray500,
                        contentColor = WidyuTheme.colors.white,
                        disabledContentColor = WidyuTheme.colors.white,
                    ),
            ) {
                Text(
                    text = "확인",
                    color = WidyuTheme.colors.white,
                    style =
                        WidyuTheme.typography.semibold12
                            .copy(fontSize = 13.dp, lineHeight = 21.dp)
                            .toTextStyle(),
                )
            }
        }
    }
}

@Composable
private fun PermissionContent(
    resId: Int,
    title: String,
    description: String,
    modifier: Modifier = Modifier,
) {
    Row(
        modifier = modifier,
        verticalAlignment = Alignment.CenterVertically,
    ) {
        Icon(
            imageVector = ImageVector.vectorResource(resId),
            contentDescription = "권한 안내",
            modifier = Modifier.size(size = 20.dp),
            tint = Color.Unspecified,
        )

        Spacer(modifier = Modifier.width(WidyuTheme.spacing.spaceSmall))

        Column {
            Text(
                text = title,
                color = WidyuTheme.colors.white,
                style =
                    WidyuTheme.typography.semibold10
                        .copy(fontSize = 11.dp, lineHeight = 16.dp)
                        .toTextStyle(),
            )

            Spacer(modifier = Modifier.height(WidyuTheme.spacing.space2XSmall))

            Text(
                text = description,
                color = WidyuTheme.colors.gray500,
                style =
                    WidyuTheme.typography.medium8
                        .copy(fontSize = 9.dp, lineHeight = 13.dp)
                        .toTextStyle(),
            )
        }
    }
}

@WearPreviewDevices
@Composable
private fun PermissionOnboardingScreenPreview() {
    WidyuTheme {
        PermissionOnboardingScreen(
            scrollState = rememberScrollState(),
            onConfirmClick = {},
        )
    }
}
