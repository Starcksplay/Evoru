/// Version of the Evoru onboarding tutorial.
///
/// 110 stands for the v1.1.0 tutorial. Bump this when a future release
/// needs to show a new tutorial once; users who saw an older one will
/// see the new one, users who already saw this version will not.
const int evoruTutorialVersion = 110;

/// Whether the tutorial should be shown automatically on app open,
/// given the last tutorial version the user has seen
/// (`stows.evoruOnboardingVersionSeen`, 0 if never).
bool evoruShouldShowTutorial(int seenVersion) =>
    seenVersion < evoruTutorialVersion;

/// Every way of leaving the tutorial. All of them mark it as seen:
/// it must never reappear automatically after any of them.
enum EvoruTutorialExit { skip, signIn, optional, systemBack }

/// The value to store once the tutorial is left by any exit path:
/// Skip, either final action ("Sign in" or "Optional"), or the
/// Android back button/gesture.
int evoruTutorialSeenValue() => evoruTutorialVersion;

/// The value to store after leaving via [exit]. Same for every exit:
/// seen is seen, however the user got out.
int evoruTutorialSeenValueAfter(EvoruTutorialExit exit) =>
    evoruTutorialSeenValue();
