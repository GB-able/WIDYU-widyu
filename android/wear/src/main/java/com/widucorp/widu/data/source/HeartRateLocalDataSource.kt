package com.widucorp.widu.data.source

import com.widucorp.widu.data.model.MeasureResult
import kotlinx.coroutines.flow.Flow

interface HeartRateLocalDataSource {
    suspend fun hasHeartRateCapability(): Boolean

    fun getMeasureResult(): Flow<MeasureResult>

    /** 세션을 다시 열었는지 돌려준다. */
    suspend fun restartSession(): Boolean
}
