package com.cubared.automatizacion

import android.content.Context
import androidx.security.crypto.EncryptedSharedPreferences
import androidx.security.crypto.MasterKey

object BackgroundAuthStore {
    private const val PREFS = "cubared_background_auth"
    private fun prefs(context: Context) = EncryptedSharedPreferences.create(
        context,
        PREFS,
        MasterKey.Builder(context).setKeyScheme(MasterKey.KeyScheme.AES256_GCM).build(),
        EncryptedSharedPreferences.PrefKeyEncryptionScheme.AES256_SIV,
        EncryptedSharedPreferences.PrefValueEncryptionScheme.AES256_GCM
    )
    fun save(context: Context, accessToken: String, refreshToken: String) {
        prefs(context).edit().putString("access_token", accessToken)
            .putString("refresh_token", refreshToken).apply()
    }
    fun accessToken(context: Context) = prefs(context).getString("access_token", null)
    fun refreshToken(context: Context) = prefs(context).getString("refresh_token", null)
    fun updateTokens(context: Context, accessToken: String, refreshToken: String) = save(context, accessToken, refreshToken)
    fun clear(context: Context) = prefs(context).edit().clear().apply()
}
