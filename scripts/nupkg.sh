#!/bin/bash
SELF=`echo $0 | sed 's/\\\\/\\//g'`
cd "`dirname "$SELF"`/.." || exit 1
source scripts/common.sh

# Detect version info
VERSION=`bash scripts/get-version.sh`

# Build
uno build lib/UnoCore --release

# Pack
sed "s|<version>.*</version>|<version>$VERSION</version>|" \
    lib/UnoCore/UnoCore.nuspec > lib/UnoCore/UnoCore.generated.nuspec
dotnet pack lib/UnoCore/UnoCore.generated.nuspec
rm lib/UnoCore/UnoCore.generated.nuspec
