package com.aynama.prayertimes.home

import androidx.compose.ui.test.ExperimentalTestApi
import androidx.compose.ui.test.SemanticsMatcher
import androidx.compose.ui.semantics.SemanticsProperties
import androidx.compose.ui.semantics.getOrNull
import androidx.compose.ui.test.assertAll
import androidx.compose.ui.test.assertCountEquals
import androidx.compose.ui.test.getBoundsInRoot
import androidx.compose.ui.test.hasClickAction
import androidx.compose.ui.test.hasContentDescription
import androidx.compose.ui.test.junit4.createComposeRule
import androidx.compose.ui.test.onAllNodesWithText
import androidx.compose.ui.test.onNodeWithContentDescription
import androidx.compose.ui.unit.dp
import androidx.test.ext.junit.runners.AndroidJUnit4
import androidx.test.platform.app.InstrumentationRegistry
import com.aynama.prayertimes.AynamaApplication
import com.aynama.prayertimes.navigation.NavGraph
import com.aynama.prayertimes.notifications.AlarmScheduler
import com.aynama.prayertimes.shared.CalculationMethodKey
import com.aynama.prayertimes.shared.data.entity.AsrMadhab
import com.aynama.prayertimes.shared.data.entity.Profile
import com.aynama.prayertimes.ui.theme.AynamaTheme
import kotlinx.coroutines.flow.first
import kotlinx.coroutines.runBlocking
import org.junit.After
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.runner.RunWith

/** The Prayers screen after the Tracker was hidden: read-only rows and a FAB clear of them. */
@OptIn(ExperimentalTestApi::class)
@RunWith(AndroidJUnit4::class)
class HomeLayoutTest {

    @get:Rule
    val compose = createComposeRule()

    private val context = InstrumentationRegistry.getInstrumentation().targetContext.applicationContext
    private val app = context as AynamaApplication
    private val seededIds = mutableListOf<Long>()

    @Before
    fun setUp() = runBlocking {
        if (app.profileRepository.observeAll().first().isEmpty()) {
            seededIds += app.profileRepository.insert(SEED)
        }
    }

    @After
    fun tearDown() = runBlocking {
        app.profileRepository.observeAll().first().filter { it.id in seededIds }.forEach {
            AlarmScheduler.cancelForProfile(context, it.id)
            app.profileRepository.delete(it)
        }
    }

    @Test
    fun prayerRowsCannotBeTappedToMark() {
        compose.setContent { AynamaTheme { HomeScreen() } }
        compose.waitUntilAtLeastOneExists(PRAYER_ROW, TIMEOUT_MS)
        compose.onAllNodes(PRAYER_ROW).assertAll(!hasClickAction())
    }

    @Test
    fun addProfileButtonSitsBelowTheLastPrayer() {
        compose.setContent { AynamaTheme { HomeScreen() } }
        compose.waitUntilAtLeastOneExists(hasContentDescription("Isha ", substring = true), TIMEOUT_MS)
        val isha = compose.onNode(hasContentDescription("Isha ", substring = true)).getBoundsInRoot()
        val fab = compose.onNodeWithContentDescription("Add profile").getBoundsInRoot()
        assertTrue("FAB top ${fab.top} overlaps Isha bottom ${isha.bottom}", fab.top >= isha.bottom)
        val dot = compose.onNodeWithContentDescription("Page 1").getBoundsInRoot()
        val fabCentre = (fab.top + fab.bottom) / 2
        val dotCentre = (dot.top + dot.bottom) / 2
        assertTrue("FAB centre $fabCentre and dots $dotCentre are not level", (fabCentre - dotCentre) < 1.dp && (dotCentre - fabCentre) < 1.dp)
    }

    @Test
    fun navigationHasNoTrackerTab() {
        compose.setContent { AynamaTheme { NavGraph() } }
        compose.waitUntilAtLeastOneExists(androidx.compose.ui.test.hasText("Settings"), TIMEOUT_MS)
        compose.onAllNodesWithText("Qibla")[0].assertExists()
        compose.onAllNodesWithText("Tracker").assertCountEquals(0)
    }

    private companion object {
        const val TIMEOUT_MS = 20_000L
        val PRAYER_ROW = SemanticsMatcher("prayer row") { node ->
            node.config.getOrNull(SemanticsProperties.ContentDescription)
                ?.any { it.endsWith(", current") || it.endsWith(", passed") || it.endsWith(", upcoming") } == true
        }
        val SEED = Profile(
            name = "Layout seed",
            latitude = 51.5074,
            longitude = -0.1278,
            calculationMethod = CalculationMethodKey.MWL,
            asrMadhab = AsrMadhab.SHAFII,
            isGps = false,
            sortOrder = 0,
            timezone = "Europe/London",
            useLocationTimezone = true,
        )
    }
}
