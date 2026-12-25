package com.aynama.prayertimes.home

import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.luminance
import com.aynama.prayertimes.ui.theme.Saffron
import com.aynama.prayertimes.ui.theme.SaffronInk
import org.junit.Assert.assertEquals
import org.junit.Assert.assertTrue
import org.junit.Test

class CurrentPrayerColorTest {

    @Test
    fun `current prayer meets AA at both gradient stops of every phase`() {
        PrayerPhase.entries.forEach { phase ->
            val (top, bottom) = gradientColorsFor(phase)
            listOf(top, bottom).forEach { stop ->
                val ratio = contrast(currentPrayerColor(phase), stop)
                assertTrue("$phase current row is $ratio:1", ratio >= 4.5)
            }
        }
    }

    @Test
    fun `current prayer takes the accent only on Isha and Dhuhr`() {
        assertEquals(Saffron, currentPrayerColor(PrayerPhase.ISHA))
        assertEquals(SaffronInk, currentPrayerColor(PrayerPhase.DHUHR))
    }

    private fun contrast(a: Color, b: Color): Double {
        val (dark, light) = listOf(a.luminance(), b.luminance()).sorted()
        return (light + 0.05) / (dark + 0.05)
    }
}
