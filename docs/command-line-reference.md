# Command Line Reference

## uno

```
Usage: uno COMMAND [args ...]
  or   uno COMMAND --help
  or   uno --version

Global options
  -h, -?, --help        Get help
  -v, -vv, -vvv         Increment verbosity level
  -x, --experimental    Enable experimental features
      --(no-)anim       Enable or disable terminal animations
      --trace           Print exception stack traces where available

Available commands
  create         Create a new project file
  update         Update libraries and project(s)
  build          Build a project for given target
  clean          Delete generated build and cache directories in project(s)
  test           Run test project(s)
  doctor         Repair/rebuild libraries found in search paths
  config         Print information about your Uno configuration
  ls             Print project items found to STDOUT

Additional commands
  no-build       Invoke generated build steps without triggering a build
  lint           Parses uno source files and output syntax errors
  adb            Use Android Debug Bridge (adb)
  launch-apk     Deploy and start APK on a connected device or emulator
  open           Open file(s) in external application

Environment variables
  LOG_LEVEL=<0..3>  Set verbosity level (default = 0)
  LOG_TRACE=1       Print exception stack traces where available
  DEBUG_GL=1        Enable the OpenGL debug layer in .NET builds
```

## uno create

```
Usage: uno create [options] [file|directory]

Create a new project file.

Available options
  -c, --class=NAME      Initialize project with an empty class with this name [optional]
  -n, --name=NAME       Specify project file name [optional]
  -d, --defaults        Add default settings
  -e, --empty           Create an empty project (no references)
  -f, --force           Overwrite any existing project without warning
      --flatten         Flatten items to explicit list of files
```

## uno update

```
Usage: uno update [options] [project-path ...]

Update libraries and project(s).

Example
  uno update -pr --files    Update projects recursively, adding new files

Common options
      (default)           Update library bundles
  -p, --project           Update project file(s)
  -r, --recursive         Look for project files recursively

Project options
  -d, --defaults          Add default values
  -s, --strip             Remove properties with default values
  -c, --clear             Remove all include items
  -e, --exclude           Remove include items that are exluded
  -f, --files             Scan project directory for new files to add/remove
  -g, --glob=PATTERN      Scan project directory for matching files to add/remove
      --flatten           Flatten items to explicit list of files
      --dry-run           Don't save updated project(s)
```

## uno build

```
Usage: uno build [target] [options] [project-path]

Build a project for given target.

Examples
  uno build android           Build Android app, in current directory
  uno build ios --run         Build & run iOS app, in current directory
  uno build native --debug    Build & open Visual C++ or Xcode, if available

Common options
  -c, --configuration=STRING  Build configuration (debug|release)
  -t, --target=STRING         Build target (see: Available build targets)
  -d, --debug                 Open IDE for debugging after successful build
  -r, --run                   Start the program after successful build
  -i, --device=NAME           Run on a device, simulator, or browser
  -z, --clean                 Clean the output directory before building
  -v, -vv, -vvv               Increment verbosity level

Additional options
  -n, --native-args=STRING    Arguments to native build command
  -a, --run-args=STRING       Arguments to run command
  -m, --main=STRING           Override application entrypoint
  -s, --set:NAME=STRING       Override build system property
  -o, --out-dir=PATH          Override output directory
  -b, --build-only            Build only; don't run or open debugger
  -g, --gen-only              Generate only; don't compile generated code
  -f, --force                 Build even if output is up-to-date
  -l, --build-libs            Rebuild library sources if necessary
  -p, --print-internals       Print a list of build system properties
  -N, --no-native             Disable native build step (faster)
  -P, --no-parallel           Disable multi-threading (slower)
  -S, --no-strip              Disable removal of unused code (slower)

Compiler options
  -D, --define=STRING         Add define, to enable a feature
  -U, --undefine=STRING       Remove define, to disable a feature
  -E, --max-errors=NUMBER     Set max error count (0 = disable)
  -W<0..3>                    Set warning level (0 = disable)
  -DGLES3                     Request GLES3 on Android/iOS/Linux ARM and .NET Windows;
                              GL 3.0 on native Windows/Linux (not macOS desktop)

C++ options
  -DREFLECTION                Enable run-time type reflection
  -DSTACKTRACE                Enable stack traces on Exception
  -DDEBUG_UNSAFE              Enable C++ asserts in unsafe code
  -DDEBUG_NATIVE              Disable C++ optimizations when debugging

Available build targets
  * android            C++/JNI/GLES2 code and APK. Runs on device.
  * android-emu        C++/JNI/GLES2 code and APK. Runs on emulator (x86_64).
  * native             C++/GL code, CMake project and native executable.
  * webgl              C++/WebGL code and an Emscripten CMake project (experimental).
  * ios                (Objective-)C++/GLES2 code and Xcode project. (macOS only)
  * ios-sim            (Objective-)C++/GLES2 code and Xcode project. Runs in Simulator. (macOS only)
  * dotnet             .NET/GL bytecode and executable. (default)
```

## uno no-build

```
Usage: uno no-build [target] [options] [project-path]

Invoke generated build steps without triggering a build.

Common options
  -c, --configuration=STRING  Build configuration (debug|release)
  -o, --out-dir=PATH          Specify output directory [optional]
  -b, --build                 Execute native build command
  -d, --debug                 Open IDE for debugging
  -r, --run                   Start the program
  -v, -vv, ...                Increment verbosity level

Additional options
  -n, --native-args=ARGS      Arguments to native build command
  -a, --run-args=ARGS         Arguments to run command
  -t, --target=STRING         Build target (see: uno build --help)
```

## uno clean

```
Usage: uno clean [target] [options] [project-path ...]

Delete generated build and cache directories in project(s).

Examples
  uno clean                     Clean all build-files (in current directory)
  uno clean android -c Release  Clean only Android files (Release configuration)

Available options
  -t, --target=STRING         Build target (see: Available build targets)
  -c, --configuration=STRING  Build configuration (debug|release)
  -r, --recursive             Look for project files recursively

Available build targets
  * android            C++/JNI/GLES2 code and APK. Runs on device.
  * android-emu        C++/JNI/GLES2 code and APK. Runs on emulator (x86_64).
  * native             C++/GL code, CMake project and native executable.
  * webgl              C++/WebGL code and an Emscripten CMake project (experimental).
  * ios                (Objective-)C++/GLES2 code and Xcode project. (macOS only)
  * ios-sim            (Objective-)C++/GLES2 code and Xcode project. Runs in Simulator. (macOS only)
  * dotnet             .NET/GL bytecode and executable. (default)
```

## uno test

```
Usage: uno test [target] [options] [paths-to-search]

Run test project(s).

[paths-to-search] is a list of paths to unoprojs to run tests from, and/or
directories in which to search for test projects.

When a directory is given, uno test searches recursively in that directory
for projects named '*Test.unoproj'

Examples
  uno test                    Discover tests in the current directory
  uno test path/projects      Discover tests recursively in a directory
  uno test native -v          Run native tests with verbose output
  uno test FooTest.unoproj    Run a specific test project

Common options
  -t, --target=STRING         Build target (see: Available build targets)
  -i, --device=NAME           Run on a device, simulator, or browser
  -v, --verbose               Verbose, always prints output from compiler and app
  -q, --quiet                 Quiet, only prints output from compiler and app in case of errors

Test selection
  -f, --filter=STRING         Only run tests matching this string
  -e, --regex-filter=STRING   Only run tests matching this regular expression

Build options
  -c, --configuration=STRING  Build configuration (debug|release)
  -b, --build-only            Don't run tests; only build
  -g, --gen-only              Don't run tests; only generate code
  -l, --build-libs            Rebuild library sources if necessary
  -o, --out-dir=PATH          Override output directory
  -z, --clean                 Clean the output directory before building

Compiler options
  -D, --define=STRING         Add define, to enable a feature
  -U, --undefine=STRING       Remove define, to disable a feature

Additional options
  -L, --logfile=PATH          Write output to this file instead of stdout
      --no-uninstall          Don't uninstall tests after running on device
      --trace                 Print trace information from unotest

Available build targets
  * android            C++/JNI/GLES2 code and APK. Runs on device.
  * android-emu        C++/JNI/GLES2 code and APK. Runs on emulator (x86_64).
  * native             C++/GL code, CMake project and native executable.
  * webgl              C++/WebGL code and an Emscripten CMake project (experimental).
  * ios                (Objective-)C++/GLES2 code and Xcode project. (macOS only)
  * ios-sim            (Objective-)C++/GLES2 code and Xcode project. Runs in Simulator. (macOS only)
  * dotnet             .NET/GL bytecode and executable. (default)

See 'uno build --help' for target-specific defines.
```

## uno doctor

```
Usage: uno doctor [options] [project-file|directory ...]
  or   uno doctor [options] --force [library-name ...]

Repair/rebuild libraries found in search paths.

Available options
  -a, --all                    Build all projects regardless of modification time
  -f, --force                  Update library caches regardless of modification time
  -e, --express                Express mode. Don't rebuild libraries depending on a modified library
  -z, --clean                  Clean projects before building them
  -c, --configuration=NAME     Set build configuration (debug|release) [optional]
  -n, --version=X.Y.Z-SUFFIX   Override version number for all libraries built [optional]
  -C, --no-cache               Disable in-memory AST & IL caches
  -s, --silent                 Very quiet build log
```

## uno devices

```
Usage: uno devices [target]

List devices, simulators, or browsers available to --device.

Examples
  uno devices                List devices for all supported targets
  uno devices ios-sim        List simulator names and UUIDs
  uno devices webgl          List emrun browser aliases

Supported targets
  android          Connected adb devices (serial or running AVD name)
  android-emu      Running Android emulators (serial or AVD name)
  ios-sim          Available iOS simulators (name or UUID)
  webgl            emrun browsers (alias or executable path)
```

## uno config

```
Usage: uno config [property ...]
  or   uno config [options]

Print information about your Uno configuration.

Available options
  -a, --asm             Print .NET assemblies
  -e, --env             Print environment variables
  -l, --libs            Print libraries in search paths
  -n, --node-modules    Print nodejs modules
  -vv                   Print everything
  -v                    Verbose mode
```

## uno ls

```
Usage: uno ls [options] [project-path ...]

Print project items found to STDOUT.

Available options
  -r, --recursive       Look for project files recursively
  -p, --projects        List project references instead of files
  -F, --no-files        Don't list files included in project(s)
```

## uno lint

```
Usage: uno lint [source-path ...]

Parses uno source files and output syntax errors.
```

## uno adb

```
Usage: uno adb [arguments ...]

Use Android Debug Bridge (adb).
This commands forwards given arguments to 'adb', which is a tool included in the Android SDK.

Type 'uno adb' to see what's available.
```

## uno launch-apk

```
Usage: uno launch-apk [options] <filename>

Deploy and start APK on a connected device or emulator.

Available options
  -a, --activity=NAME   Android activity name
  -p, --package=NAME    Java package name
  -s, --sym-dir=PATH    Symbol directory, for stack traces [optional]
  -e, --emulator        Consider emulator(s) only
  -i, --install         Install only, then exit
  -C, --no-clear        Don't clear logcat logs before launch
  -L, --no-log          Don't run logcat, just launch
```

## uno open

```
Usage: uno open [options] <filename ...>

Open file(s) in external application.

Available options
  -a, --app=NAME        The name of the application to open
  -e, --exe=PATH        The path to the executable to open [optional]
  -t, --title=NAME      Look for an existing window with this title [optional]
  -n, --new             Create a new process
```
