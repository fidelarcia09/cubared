package com.cubared.automatizacion

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class PagoMovilParserTest {
    @Test
    fun parsesOnlyFullTransferMessages() {
        val message = "PAGOxMOVIL\\nEl titular del teléfono 5351234567 le ha realizado una transferencia a la cuenta 0123456789012345 de 1,150.00 CUP. Nro. Transacción ABC123456789. Fecha: 16/12/2026"
        val event = PagoMovilParser.parse(message, 1000L)
        assertEquals(115000L, event?.amountMinorUnits)
        assertEquals("ABC123456789", event?.transactionReference)
        assertEquals(1000L, event?.receivedAtMillis)
    }

    @Test
    fun ignoresEtecsaBalanceMessages() {
        assertNull(PagoMovilParser.parse("ETECSA: su saldo actual es 50.00 CUP"))
    }

    @Test
    fun ignoresOtherFormats() {
        assertNull(PagoMovilParser.parse("Se ha realizado una operación bancaria."))
    }
}
