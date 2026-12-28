# How the RAGE port runs its agent team (notes for Stage Fright)

## 1. Splitting the work
- One lead session and six long-lived ones, split by **area of code**, each on its own branch. Long-lived sessions keep what they know.
- One of them joins all branches at a set time, so there is one merge instead of six. The lead decides, runs its own checks beside theirs, looks at the pictures and talks to the owner.
- For an app of your size, 2 to 4 sessions are plenty.
- A hand-over is one message: the commit, what the user gets, what was checked on **exactly that commit**, what was **not** checked, shared files touched, decisions needed. The "not checked" part is the most valuable.

## 2. Finding and confirming bugs
- Keep the logic in plain code without UI, so it runs in unit tests anywhere.
- **Scripted player:** uses the app as a person would, from start to end, many times with different random seeds. Every run can be repeated.
- **Monkey:** random taps on everything, then the question "can he still get on?". Prove it works by putting an old, known bug back in.
- **Break things on purpose.** For a speech app: microphone refused, recording interrupted by a call, headset plugged in or out, screen locked, app killed while saving, disk full.
- Every bug gets the smallest way to repeat it, a fix, and a test that fails without the fix.
- **Reviews:** give the reviewer the code and what it should do, not your opinion. Have a second one try to refute each finding by running it. What cannot be repeated is marked as a guess.

## 3. Testing on iOS without a person
- GitHub macOS workflow: core tests first (cheap; the rest waits for them), then an unsigned IPA, a simulator job, and XCUITest on a small iPhone, a large iPhone and an iPad.
- Launch arguments put the app into any state (made-up data, a given screen, large text, another region), so tests need not click through ten screens.
- Every step takes a screenshot, and somebody **looks** at them. Cut-off text is found only that way.
- For speech: feed a recorded audio file instead of the microphone, through the same interface.
- Simulators on GitHub are slow. Wait for a sign from the app, never for a fixed number of seconds. Single taps get lost: retry once and log it.

## 4. What worked, what to avoid
- **Best:** the scripted player over the whole app, screenshots in three sizes, honest reports, one small commit per fix, `[skip ci]` on everything that needs no Mac.
- **Avoid:** "tests pass" without asking what they cover; small samples (4 runs can swing by a factor of 2); agents that only confirm your own theory; two test runs sharing the same files; many agents in the same files.
- **Not covered by any of this:** feel, real sound, heat, real microphones. Ask the owner for one short test on a real phone, with a log they can copy and three questions at most.
