#!/bin/bash
SELF=`echo $0 | sed 's/\\\\/\\//g'`
cd "`dirname "$SELF"`/.." || exit 1
source scripts/common.sh

# Arguments
TARGET=$1
CONFIGURATION=$2

if [ -z "$CONFIGURATION" ]; then
    CONFIGURATION="Debug"
fi

# Show uno config
uno config -v

h1 "Starting test suite"
########################

# CI has limited resources, so run only the basic test suite there.
if [[ "$BASIC_TESTS_ONLY" == 1 ]]; then
    uno test $TARGET tests/src/BasicTest/BasicTest.unoproj $UNO_TEST_ARGS
    exit $?
fi

# Run library tests
if [[ "$SKIP_LIB_TESTS" != 1 ]]; then
    uno test $TARGET lib $UNO_TEST_ARGS
fi

# Run uno/ux tests
if [[ "$SKIP_UNO_TESTS" != 1 ]]; then
    uno test $TARGET tests/src $UNO_TEST_ARGS
fi

# Run compiler tests
if [[ "$TARGET" == dotnet ]]; then
    dotnet src/test/compiler-test/bin/$CONFIGURATION/net10.0/compiler-test.dll
fi

# Check that all libraries build without errors
uno build $TARGET --no-strip tests/libtest

# Run tests from dotnet solutions
if [[ "$TARGET" == dotnet ]]; then
    h1 "Running dotnet tests"
    dotnet test --verbosity detailed \
        src/test/tests/bin/$CONFIGURATION/net10.0/Uno.TestRunner.Tests.dll \
        src/ux/tests/bin/$CONFIGURATION/net10.0/Uno.UX.Markup.Tests.dll
    if [[ "$OS" == Windows_NT ]]; then
        h1 "Testing Windows keyboard modifiers"
        dotnet run --project tests/WindowsKeyboard --configuration "$CONFIGURATION"
        h1 "Testing Windows custom title bar"
        dotnet run --project tests/WindowsTitleBar --configuration "$CONFIGURATION"
        h1 "Testing Windows windowing, DPI, and wheel input"
        dotnet run --project tests/WindowsWindowing --configuration "$CONFIGURATION"
        h1 "Testing Windows idle loop and zero-alloc ticks"
        dotnet run --project tests/WindowsIdleLoop --configuration "$CONFIGURATION"
        h1 "Testing Windows pointer cursors"
        dotnet run --project tests/WindowsCursor --configuration "$CONFIGURATION"
    fi
fi

if [[ "$SKIP_SUBSEQUENT" == 1 ]]; then
    exit 0
fi

h1 "Testing subsequent builds"
##############################

if [[ "$SKIP_LIB_TESTS" != 1 ]]; then
    uno test $TARGET lib $UNO_TEST_ARGS --build-only
fi

if [[ "$SKIP_UNO_TESTS" != 1 ]]; then
    uno test $TARGET tests/src $UNO_TEST_ARGS --build-only
fi

uno build $TARGET --no-strip tests/libtest
