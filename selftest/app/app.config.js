// The test app. Reads the same variables the platform gives every app.
const { APP_VARIANT, ANDROID_VERSION_CODE, IOS_BUILD_NUMBER } = process.env;
const id = `com.vanstoner.platformselftest${APP_VARIANT ? `.${APP_VARIANT}` : ''}`;
module.exports = {
  name: 'PlatformSelfTest',
  slug: 'platform-selftest',
  version: '1.0.0',
  ios: { bundleIdentifier: id, buildNumber: IOS_BUILD_NUMBER || '1' },
  android: { package: id, versionCode: Number(ANDROID_VERSION_CODE || 1) },
};
