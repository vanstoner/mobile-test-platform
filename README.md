# mobile-test-platform

Shared build, device-test and publish steps for Rob's Expo apps. The same scripts run on GitHub and by hand on a Mac.

| Workflow | Script | What it proves |
|---|---|---|
| `build-android.yml` | `build-android.sh` | a release APK with the right id, build number and its JavaScript inside |
| `test-android.yml` | `test-android.sh` | that exact file runs on an Android 14 emulator and shows what you said it should |
| `build-ios.yml` | `build-ios.sh` | the same for an unsigned iOS simulator app |
| `test-ios.yml` | `test-ios.sh` | that exact file runs on an iOS simulator |
| `publish.yml` | `publish.sh` | only a tested file is published: a rolling `beta` from a pull request, a release from main |

## Use it from an app

Pin a full commit SHA of this repo in every `uses:` line. Each workflow fetches its scripts at that same commit.

```yaml
jobs:
  build:
    uses: vanstoner/mobile-test-platform/.github/workflows/build-android.yml@<sha>
    with:
      app-id: com.example.app.beta
      variant: beta
  test:
    needs: build
    uses: vanstoner/mobile-test-platform/.github/workflows/test-android.yml@<sha>
    with:
      app-id: com.example.app.beta
      sha256: ${{ needs.build.outputs.sha256 }}
      expect: My first screen      # or  flow: e2e/first-game.yaml  (a Maestro flow, given APP_ID)
  publish:
    needs: [build, test]           # and the app's own checks
    permissions: { contents: write }
    uses: vanstoner/mobile-test-platform/.github/workflows/publish.yml@<sha>
    with:
      name: my-app
      title: My App
      android-sha256: ${{ needs.build.outputs.sha256 }}
```

The app config (`app.config.js`) must read these variables:

| Variable | Use |
|---|---|
| `APP_VARIANT` | empty for the real app; `beta` should give a different id and name |
| `ANDROID_VERSION_CODE` | `android.versionCode` |
| `IOS_BUILD_NUMBER` | `ios.buildNumber` |

`expect` matches part of any text on the screen; put several on separate lines and all must appear.

## Run it on a Mac

From the app's folder, after `npm ci`:

```bash
bash ~/github/mobile-test-platform/scripts/local.sh --app-id com.example.app.beta --variant beta --expect "My first screen"
```

Needs Node, JDK 17, the Android SDK, Xcode, CocoaPods and `jq`. Add `--platform android` or `ios` for one side.
Every device is created for the run and deleted after it. Your own emulators and simulators are not touched.
Maestro is downloaded once (350 MB) to `~/.cache/mobile-test-platform`.

## Your Mac as a runner, for private repos

GitHub-hosted minutes are free for public repos and paid for private ones, with macOS costing about ten times Linux.
A private repo can use your Mac instead:

1. In the private repo: Settings > Actions > Runners > New self-hosted runner. Follow the steps shown and give it the
   label `rob-mac`. A personal account registers a runner per repo, not once for all.
2. Pass `runner: rob-mac` to the build and test workflows.

**Never register it on a public repo.** Anyone can open a pull request there, and its code would run on your Mac. These
workflows refuse a self-hosted runner on a public repo, but a pull request can edit its own workflow, so the real
protection is not registering one.

A private repo can call these workflows as they are, because this repo is public. GitHub's own Apple silicon runners
cannot run Android emulators (no nested virtualisation); a real Mac can.
