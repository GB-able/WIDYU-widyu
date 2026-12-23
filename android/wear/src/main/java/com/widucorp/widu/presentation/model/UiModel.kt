package com.widucorp.widu.presentation.model

import androidx.compose.runtime.Composable
import androidx.compose.runtime.Immutable
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.vector.ImageVector
import androidx.compose.ui.res.vectorResource
import com.widucorp.widu.R
import com.widucorp.widu.presentation.UiState
import com.widucorp.widu.presentation.theme.WiduTheme

@Immutable
data class UiModel(
    val heartRate: String,
    val heartRateTextColor: Color,
    val primaryColor: Color,
    val secondaryColor: Color,
    val tertiaryColor: Color,
    val text: String,
    val icon: ImageVector,
) {
    companion object {
        @Composable
        fun UiState.toUiModel(): UiModel? =
            when (this) {
                UiState.Loading -> null
                UiState.WatchDisconnect ->
                    UiModel(
                        heartRate = "-",
                        heartRateTextColor = WiduTheme.colors.black,
                        primaryColor = WiduTheme.colors.gray600,
                        secondaryColor = WiduTheme.colors.gray300,
                        tertiaryColor = WiduTheme.colors.gray100,
                        text = "연결 불가",
                        icon = ImageVector.vectorResource(R.drawable.ic_watch_off),
                    )

                is UiState.Stable ->
                    UiModel(
                        heartRate = heartRate.toString(),
                        heartRateTextColor = WiduTheme.colors.black,
                        primaryColor = WiduTheme.colors.purple300,
                        secondaryColor = WiduTheme.colors.purple200,
                        tertiaryColor = WiduTheme.colors.purple100,
                        text = "안정",
                        icon = ImageVector.vectorResource(R.drawable.ic_stable),
                    )

                is UiState.Caution ->
                    UiModel(
                        heartRate = heartRate.toString(),
                        heartRateTextColor = WiduTheme.colors.red300,
                        primaryColor = WiduTheme.colors.red300,
                        secondaryColor = WiduTheme.colors.red200,
                        tertiaryColor = WiduTheme.colors.red100,
                        text = "주의",
                        icon = ImageVector.vectorResource(R.drawable.ic_caution),
                    )
            }
    }
}
