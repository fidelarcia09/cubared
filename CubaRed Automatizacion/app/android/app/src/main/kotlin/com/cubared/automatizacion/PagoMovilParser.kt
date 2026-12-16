package com.cubared.automatizacion

import java.math.BigDecimal
import java.util.Locale

data class TransferEvent(
    val localEventKey: String,
    val capturePackage: String,
    val method: String,
    val amountMinorUnits: Long,
    val senderPhone: String,
    val recipientAccount: String,
    val transactionReference: String,
    val rawDate: String,
    val receivedAtMillis: Long
)

object PagoMovilParser {
    private val pattern = Regex(
        """El titular del teléfono\s+(\d{8,15})\s+le ha realizado una transferencia a la cuenta\s+(\d{10,24})\s+de\s+([0-9][0-9.,]*)\s+CUP\.\s*Nro\.\s*Transacción\s+([A-Z0-9]{6,32})\.\s*Fecha:\s*(.+)""",
        RegexOption.IGNORE_CASE
    )

    fun parse(message: String, receivedAtMillis: Long = System.currentTimeMillis()): TransferEvent? {
        if (!message.contains("PAGOXMOVIL", true)) return null\n        if (message.contains("ETECSA", true) || message.contains("saldo", true)) return null
        val match = pattern.find(message) ?: return null
        val amount = parseMinorUnits(match.groupValues[3]) ?: return null
        val reference = match.groupValues[4].uppercase(Locale.ROOT)
        val date = match.groupValues[5].trim()
        if (date.isEmpty()) return null
        return TransferEvent(
            localEventKey = "pagoxmovil:$reference",
            capturePackage = "com.google.android.apps.messaging",
            method = "CUP",
            amountMinorUnits = amount,
            senderPhone = match.groupValues[1],
            recipientAccount = match.groupValues[2],
            transactionReference = reference,
            rawDate = date.take(80),
            receivedAtMillis = receivedAtMillis
        )
    }

    private fun parseMinorUnits(raw: String): Long? {
        val value = raw.trim()
        val separator = maxOf(value.lastIndexOf('.'), value.lastIndexOf(','))
        val decimals = if (separator >= 0) value.length - separator - 1 else 0
        val normalized = if (decimals in 1..2) {
            value.substring(0, separator).replace(",", "").replace(".", "") + "." + value.substring(separator + 1)
        } else value.replace(",", "").replace(".", "")
        return try {
            BigDecimal(normalized).movePointRight(2).longValueExact().takeIf { it > 0 }
        } catch (_: Exception) { null }
    }
}
