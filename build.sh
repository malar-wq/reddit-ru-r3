#!/bin/bash
set -euo pipefail
export COCOAPODS_DISABLE_STATS=true
if [[ "$1" == test ]]; then
xcodebuild -version
xcrun --sdk iphoneos --show-sdk-version
python3 prepare.py
(cd src && swift test)
exit 0
fi
if [[ "$1" == pods ]]; then
ruby -rxcodeproj -e "puts Xcodeproj::VERSION" || gem install xcodeproj --user-install --no-document
ruby project.rb
pod install
exit 0
fi
xcodebuild -workspace R3.xcworkspace -scheme R3 -configuration Release \
  -destination 'generic/platform=iOS' -derivedDataPath "$PWD/DerivedData" \
  CODE_SIGNING_ALLOWED=NO ARCHS=arm64 ONLY_ACTIVE_ARCH=NO build -quiet
product=DerivedData/Build/Products/Release-iphoneos
mkdir -p dist/resources
lib=dist/RedditRuTranslateBark.dylib
cp "$product/R3.framework/R3" "$lib"
if ! otool -D "$lib" | grep -Fq '@rpath/RedditRuTranslateBark.dylib'; then
  install_name_tool -id '@rpath/RedditRuTranslateBark.dylib' "$lib"
fi
find "$product" -name '*.bundle' -type d -prune -exec cp -R '{}' dist/resources/ \;
test -d dist/resources/MLKitTranslate_resource.bundle
cp Podfile.lock dist/
cp "Pods/Target Support Files/Pods-R3/Pods-R3-acknowledgements.markdown" dist/NOTICE.md
codesign --force --sign - --timestamp=none "$lib"
codesign --verify "$lib"
lipo -verify_arch arm64 "$lib"
otool -L "$lib" > dist/dependencies.txt
cat dist/dependencies.txt
if grep -E '@rpath/' dist/dependencies.txt | grep -Ev 'RedditRuTranslateBark|libswift'; then exit 1; fi
(cd dist && shasum -a 256 RedditRuTranslateBark.dylib > SHA256SUMS)
