#!/bin/bash
SELF=`echo $0 | sed 's/\\\\/\\//g'`
cd "`dirname "$SELF"`/.." || exit 1
source scripts/common.sh

TARGET="dotnet"
CONFIGURATION="Debug"
FRAMEWORK="net10.0"

ONLY=""
SKIP=""
SUBSEQUENT=1

usage()
{
    cat <<EOF
Usage: $0 [target] [configuration] [options]

Arguments:
  target                  Build target (default: dotnet)
  configuration           Debug or Release (default: Debug)

Options:
  --only <suites>         Run only specified suites
  --skip <suites>         Skip specified suites
  --no-subsequent         Skip subsequent-build verification
  -h, --help              Show this help

Suites:
  basic                   BasicTest only (includes no subsequent builds)
  lib                     Library tests
  uno                     Uno/UX tests
  compiler                Compiler tests (dotnet only)
  dotnet                  .NET tests (dotnet only)
  windows                 Windows tests (dotnet only)
  build                   Build tests/libtest

Examples:
  $0
  $0 dotnet Release
  $0 --only basic
  $0 --only lib,uno
  $0 --skip compiler,dotnet
  $0 dotnet Release --no-subsequent
EOF
}

# Parse arguments
POSITIONAL=()

while [[ $# -gt 0 ]]; do
    case "$1" in
        --only|--skip)
            if [[ $# -lt 2 || -z "$2" ]]; then
                echo "Missing value for $1" >&2
                exit 1
            fi

            if [[ "$1" == "--only" ]]; then
                ONLY="$2"
            else
                SKIP="$2"
            fi
            shift 2
            ;;
        --no-subsequent)
            SUBSEQUENT=0
            shift
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        -*)
            echo "Unknown option: $1" >&2
            usage >&2
            exit 1
            ;;
        *)
            POSITIONAL+=("$1")
            shift
            ;;
    esac
done

if [[ ${#POSITIONAL[@]} -gt 2 ]]; then
    echo "Too many positional arguments" >&2
    usage >&2
    exit 1
fi

TARGET="${POSITIONAL[0]:-dotnet}"
CONFIGURATION="${POSITIONAL[1]:-Debug}"

if [[ -n "$ONLY" && -n "$SKIP" ]]; then
    echo "--only and --skip cannot be used together" >&2
    exit 1
fi

# Check whether a suite is enabled.
enabled()
{
    local suite="$1"

    if [[ -n "$ONLY" ]]; then
        [[ ",$ONLY," == *",$suite,"* ]]
    elif [[ -n "$SKIP" ]]; then
        [[ ",$SKIP," != *",$suite,"* ]]
    else
        return 0
    fi
}

# BasicTest is a special mode that replaces the full test suite.
if enabled basic && [[ -n "$ONLY" ]]; then
    if [[ "$ONLY" != "basic" ]]; then
        echo "The basic suite cannot be combined with other suites" >&2
        exit 1
    fi

    uno config -v

    h1 "Running basic tests"
    uno test "$TARGET" tests/src/BasicTest/BasicTest.unoproj $UNO_TEST_ARGS
    exit 0
fi

# Show Uno configuration
uno config -v

h1 "Starting test suite"
########################

# Run library tests
if enabled lib; then
    uno test "$TARGET" lib $UNO_TEST_ARGS
fi

# Run Uno/UX tests
if enabled uno; then
    uno test "$TARGET" tests/src $UNO_TEST_ARGS
fi

# Run compiler tests
if [[ "$TARGET" == dotnet ]] && enabled compiler; then
    dotnet "src/test/compiler-test/bin/$CONFIGURATION/$FRAMEWORK/compiler-test.dll"
fi

# Check that all libraries build without errors
if enabled build; then
    uno build "$TARGET" --no-strip tests/libtest
fi

# Run tests from .NET solutions
if [[ "$TARGET" == dotnet ]] && enabled dotnet; then
    h1 "Running dotnet tests"

    dotnet test --verbosity detailed \
        "src/test/tests/bin/$CONFIGURATION/$FRAMEWORK/Uno.TestRunner.Tests.dll" \
        "src/ux/tests/bin/$CONFIGURATION/$FRAMEWORK/Uno.UX.Markup.Tests.dll"

    if [[ "$OS" == Windows_NT ]] && enabled windows; then
        h1 "Running Windows tests"

        for project in tests/win/*/*.csproj; do
            dotnet run --project "$project" --configuration "$CONFIGURATION"
        done
    fi
fi

if [[ "$SUBSEQUENT" == 0 ]] ||
   { ! enabled lib && ! enabled uno && ! enabled build; }; then
    exit 0
fi

h1 "Testing subsequent builds"
##############################

if enabled lib; then
    uno test "$TARGET" lib $UNO_TEST_ARGS --build-only
fi

if enabled uno; then
    uno test "$TARGET" tests/src $UNO_TEST_ARGS --build-only
fi

if enabled build; then
    uno build "$TARGET" --no-strip tests/libtest
fi
