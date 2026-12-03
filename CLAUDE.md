# Stage Fright (voice-coach) — working rules

Read `docs/HANDOFF.md` first. It holds the state, the owner's decisions and the next steps. Keep it current.

Owner's "lean mode" (applies to every agent and subagent):
1. Keep context small: never print whole files or logs; use grep/head/tail; long output goes to files; write notes as you go.
2. Split long jobs into stages that hand over through short notes.
3. Don't repeat verification. One compile check per pass; reviewers run only their own checks.
4. Size effort to risk: shipped code gets an independent review and a real run; trivial edits get no workflow.
5. Quality anchors: real runs, independent review of shipped code, a preview for the owner before anything public, honest notes on what wasn't tested.
6. Don't switch to a cheaper model or lower effort unless the owner asks.

Talking to the owner: plain language, step by step, one step at a time when they are doing Apple/GitHub tasks on their phone. They are not a programmer. Never ask for, read or store secrets. Ask before decisions about spend, public posts or new services. Never commit or push to a public store without the owner seeing it first.

No Swift compiler exists in the cloud container. The "Compile check" GitHub workflow (macOS) is the compiler: it runs on pushes to `main` and by manual dispatch on any branch.
