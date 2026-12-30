# mobile-test-platform: instructions for agents

Shared build, device-test and publish steps for Rob's Expo apps. Rob is Product Owner and the only approver.

## Workflow

1. **Story first.** No code without an issue holding numbered acceptance criteria.
2. **One branch (`story/<n>-slug`) and one PR per story**, `Closes #n`. Nothing goes straight to `main`. Stack rather than wait.
3. **Every gate is tested on good input and on each fault it exists to catch**, and must fail for the stated reason.
4. CI must be green. Rob merges.
5. Commits end with `Refs: #n`.

## Rules

- Logic lives in `scripts/`; workflows only call them. Scripts run on macOS bash 3.2 and BSD tools as well as Linux.
- Name the device in every adb, simctl and Maestro call. Never touch a device this platform did not create.
- The file tested is the file published: carry its SHA-256 through every step.
- Never cancel a job that is publishing.
- The last line of a failure is `WHY THIS JOB FAILED: <reason>`.
- Pin actions by commit SHA. Read-only tokens except where publishing.
- No self-hosted runner for a public repo.
