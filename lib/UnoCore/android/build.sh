#!/bin/sh
# @(MSG_ORIGIN)
# @(MSG_EDIT_WARNING)
set -e
cd "`dirname "$0"`"

#if !@(sdk.directory:isSet)
echo "ERROR: Could not locate the Android SDK." >&2
echo "" >&2
echo "Install the Android SDK using Android Studio, then either install 'android-build-tools':" >&2
echo "" >&2
echo "    npm install android-build-tools@2.x -g" >&2
echo "" >&2
echo "or point Uno at an existing installation by adding this to ~/.unoconfig:" >&2
echo "" >&2
echo "    android.sdk: /path/to/Android/sdk" >&2
echo "" >&2
echo "After installing, pass --force to make sure the new configuration is picked up." >&2
echo "" >&2
echo "    uno build android --force" >&2
echo "" >&2
exit 1
#endif

#if @(jdk.directory:isSet)
export JAVA_HOME="@(jdk.directory)"
#endif

#if !@(LIBRARY:defined) && !@(DEBUG:defined) && !@(project.android.key.store:isSet)
echo "WARNING: No keystore is configured. Building the Debug Gradle configuration," >&2
echo "         which makes a debuggable APK and bundle signed with the debug key." >&2
echo "         To build the Release configuration, set Android.Key.Store, Android.Key.Alias," >&2
echo "         Android.Key.StorePassword and Android.Key.AliasPassword in the project file." >&2
#endif

./gradlew @(gradle.assembleTask) "$@"

#if @(LIBRARY:defined)
ln -sf @(outputs.aar:quoteSpace) @(product:quoteSpace)
#else
ln -sf @(outputs.apk:quoteSpace) @(product:quoteSpace)
# if !@(DEBUG:defined)
./gradlew @(gradle.bundleTask)
ln -sf @(outputs.bundle:quoteSpace) @(bundle:quoteSpace)
# endif
#endif
