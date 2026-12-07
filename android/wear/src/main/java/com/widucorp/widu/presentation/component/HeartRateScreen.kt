package com.widucorp.widu.presentation.component

import android.content.res.Configuration
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.layout.FirstBaseline
import androidx.compose.ui.tooling.preview.Preview
import androidx.compose.ui.unit.dp
import androidx.wear.compose.material.Icon
import androidx.wear.compose.material.Scaffold
import androidx.wear.compose.material.Text
import androidx.wear.compose.material.TimeText
import com.widucorp.widu.presentation.UiState
import com.widucorp.widu.presentation.model.UiModel
import com.widucorp.widu.presentation.model.UiModel.Companion.toUiModel
import com.widucorp.widu.presentation.theme.WidyuTheme

@Composable
fun HeartRateScreen(uiModel: UiModel?) {
    Scaffold(
        modifier = Modifier.fillMaxSize(),
        timeText = {
            TimeText(
                timeTextStyle =
                    WidyuTheme.typography.semibold16
                        .copy(color = WidyuTheme.colors.gray700)
                        .toTextStyle(),
            )
        },
    ) {
        if (uiModel == null) {
            WidyuLoadingIndicator()
        } else {
            Box(
                modifier = Modifier.fillMaxSize(),
                contentAlignment = Alignment.Center,
            ) {
                Canvas(modifier = Modifier.matchParentSize()) {
                    val radius = size.width / 2f
                    drawCircle(
                        brush =
                            Brush.radialGradient(
                                0.7f to uiModel.secondaryColor,
                                1.0f to uiModel.tertiaryColor,
                                center = center,
                                radius = radius,
                            ),
                    )
                }

                Column(
                    modifier = Modifier.fillMaxSize(),
                    horizontalAlignment = Alignment.CenterHorizontally,
                    verticalArrangement = Arrangement.Center,
                ) {
                    Text(
                        text = uiModel.text,
                        color = uiModel.primaryColor,
                        style = WidyuTheme.typography.bold20.toTextStyle(),
                    )

                    Icon(
                        imageVector = uiModel.icon,
                        contentDescription = "심박 상태",
                        modifier = Modifier.size(70.dp),
                        tint = Color.Unspecified,
                    )

                    Row {
                        Text(
                            text = uiModel.heartRate,
                            modifier = Modifier.alignBy(FirstBaseline),
                            color = uiModel.heartRateTextColor,
                            style = WidyuTheme.typography.bold32.toTextStyle(),
                        )

                        Spacer(modifier = Modifier.width(WidyuTheme.spacing.spaceXSmall))

                        Text(
                            text = "BPM",
                            modifier = Modifier.alignBy(FirstBaseline),
                            color = WidyuTheme.colors.gray700,
                            style = WidyuTheme.typography.medium16.toTextStyle(),
                        )
                    }
                }
            }
        }
    }
}

@Preview(
    showBackground = true,
    name = "워치 연결 해제",
    uiMode = Configuration.UI_MODE_TYPE_WATCH,
)
@Composable
private fun WatchDisconnectScreenPreview() {
    WidyuTheme {
        HeartRateScreen(
            uiModel = UiState.WatchDisconnect.toUiModel()!!,
        )
    }
}

@Preview(
    showBackground = true,
    name = "안정",
    uiMode = Configuration.UI_MODE_TYPE_WATCH,
)
@Composable
private fun StableScreenPreview() {
    WidyuTheme {
        HeartRateScreen(
            uiModel = UiState.Stable(90).toUiModel()!!,
        )
    }
}

@Preview(
    showBackground = true,
    name = "주의",
    uiMode = Configuration.UI_MODE_TYPE_WATCH,
)
@Composable
private fun CautionScreenPreview() {
    WidyuTheme {
        HeartRateScreen(
            uiModel = UiState.Caution(142).toUiModel()!!,
        )
    }
}
