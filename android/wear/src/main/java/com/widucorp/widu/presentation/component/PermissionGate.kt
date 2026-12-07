package com.widucorp.widu.presentation.component

import androidx.activity.compose.LocalActivity
import androidx.compose.foundation.rememberScrollState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.saveable.rememberSaveable
import androidx.compose.runtime.setValue
import androidx.compose.ui.platform.LocalContext
import androidx.hilt.navigation.compose.hiltViewModel
import androidx.lifecycle.Lifecycle
import androidx.lifecycle.compose.LifecycleEventEffect
import androidx.lifecycle.compose.collectAsStateWithLifecycle
import com.widucorp.widu.presentation.PermissionState
import com.widucorp.widu.presentation.PermissionViewModel
import com.widucorp.widu.presentation.util.PermissionManager.backgroundPermission
import com.widucorp.widu.presentation.util.PermissionManager.canRequestBackgroundAtRuntime
import com.widucorp.widu.presentation.util.PermissionManager.hasAllPermissions
import com.widucorp.widu.presentation.util.PermissionManager.hasBackgroundPermission
import com.widucorp.widu.presentation.util.PermissionManager.hasRuntimePermissions
import com.widucorp.widu.presentation.util.PermissionManager.isBackgroundPermanentlyDenied
import com.widucorp.widu.presentation.util.PermissionManager.isPermanentlyDenied
import com.widucorp.widu.presentation.util.PermissionManager.openAppSettings
import com.widucorp.widu.presentation.util.PermissionManager.requiredPermissions
import com.widucorp.widu.presentation.util.rememberBackgroundPermissionLauncher
import com.widucorp.widu.presentation.util.rememberPermissionLauncher

/**
 * 필요한 권한(알림·심박수·백그라운드)을 모두 받을 때까지 온보딩·제한 화면과 설정 안내 다이얼로그를 보여주고,
 * 모두 받으면 [content]를 보여준다. 권한을 모두 받은 것을 확인할 때마다 [onAllGranted]를 호출한다.
 */
@Composable
fun PermissionGate(
    onAllGranted: () -> Unit,
    permissionViewModel: PermissionViewModel = hiltViewModel(),
    content: @Composable () -> Unit,
) {
    val activity = LocalActivity.current ?: return
    val context = LocalContext.current
    val permissionState by permissionViewModel.permissionState.collectAsStateWithLifecycle()
    val onboardingScrollState = rememberScrollState()
    val restrictedScrollState = rememberScrollState()
    val backgroundDialogScrollState = rememberScrollState()
    val runtimeDialogScrollState = rememberScrollState()

    var showRuntimePermissionDialog by rememberSaveable { mutableStateOf(false) }
    var showBackgroundPermissionDialog by rememberSaveable { mutableStateOf(false) }
    var isRequestingBackground by remember { mutableStateOf(false) }

    // shouldShowRationale 갱신을 기다리지 않고 즉시 설정 화면 유도로 전환하기 위한 플래그
    var isBackgroundPermissionDenied by rememberSaveable { mutableStateOf(false) }

    val grant: () -> Unit = {
        permissionViewModel.updatePermissionState(PermissionState.Granted)
        onAllGranted()
    }

    val backgroundPermissionLauncher =
        rememberBackgroundPermissionLauncher(
            onGranted = {
                isRequestingBackground = false
                isBackgroundPermissionDenied = false
                grant()
            },
            onDenied = {
                isRequestingBackground = false
                isBackgroundPermissionDenied = true
                permissionViewModel.updatePermissionState(PermissionState.Restricted)
            },
        )

    val requestBackgroundPermission: () -> Unit = {
        val permission = backgroundPermission
        if (permission != null) {
            isRequestingBackground = true
            backgroundPermissionLauncher.launch(arrayOf(permission))
        } else {
            grant()
        }
    }

    val permissionLauncher =
        rememberPermissionLauncher(
            activity = activity,
            onGranted = { grant() },
            onRequireRuntimePermission = {
                permissionViewModel.updatePermissionState(PermissionState.Restricted)
                showRuntimePermissionDialog = true
            },
            onRequireBackgroundPermission = {
                if (canRequestBackgroundAtRuntime()) {
                    requestBackgroundPermission()
                } else {
                    permissionViewModel.updatePermissionState(PermissionState.Restricted)
                    showBackgroundPermissionDialog = true
                }
            },
            onDenied = { permissionViewModel.updatePermissionState(PermissionState.Restricted) },
        )

    LifecycleEventEffect(Lifecycle.Event.ON_RESUME) {
        when {
            hasAllPermissions(context) -> {
                grant()
            }

            // 백그라운드 런타임 권한 요청이 진행 중인 동안(Android 16+)에는
            // 순차 플로우가 끝날 때까지 제한 화면으로 전환하지 않고 현재 상태를 유지한다
            isRequestingBackground -> {
                Unit
            }

            permissionViewModel.isOnboardingCompleted() -> {
                permissionViewModel.updatePermissionState(PermissionState.Restricted)
            }

            else -> {
                permissionViewModel.updatePermissionState(PermissionState.Onboarding)
            }
        }
    }

    PermissionDialog(
        showDialog = showBackgroundPermissionDialog,
        scrollState = backgroundDialogScrollState,
        onNavigateClick = {
            openAppSettings(context)
            showBackgroundPermissionDialog = false
        },
        onDismiss = { showBackgroundPermissionDialog = false },
        title = "항상 허용 권한 요청",
        description = "앱을 닫아도\n심박수를 측정하려면\n심박수 데이터 접근을\n'항상 허용'으로\n설정해야 해요.\n설정으로 이동해 주세요.",
    )

    PermissionDialog(
        showDialog = showRuntimePermissionDialog,
        scrollState = runtimeDialogScrollState,
        onNavigateClick = {
            openAppSettings(context)
            showRuntimePermissionDialog = false
        },
        onDismiss = { showRuntimePermissionDialog = false },
        title = "권한 설정 필요",
        description = "심박수 측정을 위해\n알림과 심박수\n권한이 필요해요.\n설정으로 이동해\n권한을 허용해 주세요.",
    )

    when (permissionState) {
        is PermissionState.Loading -> {
            WidyuLoadingIndicator()
        }

        is PermissionState.Onboarding -> {
            PermissionOnboardingScreen(
                scrollState = onboardingScrollState,
                onConfirmClick = {
                    permissionViewModel.completeOnboarding()
                    permissionViewModel.updatePermissionState(PermissionState.Loading)
                    permissionLauncher.launch(requiredPermissions)
                },
            )
        }

        is PermissionState.Restricted -> {
            val isDialogVisible = showRuntimePermissionDialog || showBackgroundPermissionDialog
            if (!isDialogVisible) {
                val needsBackgroundOnly = hasRuntimePermissions(context) && !hasBackgroundPermission(context)
                val goToSettings =
                    when {
                        !hasRuntimePermissions(context) && isPermanentlyDenied(activity) -> true
                        needsBackgroundOnly && !canRequestBackgroundAtRuntime() -> true
                        needsBackgroundOnly && (isBackgroundPermissionDenied || isBackgroundPermanentlyDenied(activity)) -> true
                        else -> false
                    }
                PermissionRestrictedScreen(
                    scrollState = restrictedScrollState,
                    buttonText = if (goToSettings) "설정으로 이동" else "권한 허용",
                    onActionClick = {
                        when {
                            goToSettings -> openAppSettings(context)
                            needsBackgroundOnly -> requestBackgroundPermission()
                            else -> permissionLauncher.launch(requiredPermissions)
                        }
                    },
                )
            }
        }

        is PermissionState.Granted -> {
            content()
        }
    }
}
