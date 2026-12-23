package com.widucorp.widu.presentation.theme

import androidx.annotation.RequiresPermission
import androidx.compose.runtime.Composable
import androidx.compose.runtime.CompositionLocalProvider
import androidx.compose.runtime.ReadOnlyComposable

object WiduTheme {
    val colors: WiduColorSystem
        @Composable
        @ReadOnlyComposable
        get() = LocalWiduColorSystem.current

    val spacing: WiduSpacing
        @Composable
        @ReadOnlyComposable
        get() = LocalWiduSpacing.current

    val typography: WiduTypography
        @Composable
        @RequiresPermission.Read
        get() = LocalWiduTypography.current
}

@Composable
fun WiduTheme(content: @Composable () -> Unit) {
    CompositionLocalProvider(
        LocalWiduColorSystem provides WiduColorSystem(),
        LocalWiduSpacing provides WiduSpacing(),
        LocalWiduTypography provides WiduTypography(),
    ) {
        content()
    }
}
