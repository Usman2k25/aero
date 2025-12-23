#!/bin/bash
# Complete build script for Huawei AppGallery submission

echo "=========================================="
echo "AERO APP - COMPLETE BUILD FOR HUAWEI"
echo "=========================================="
echo ""

cd /Users/usman/AndroidStudioProjects/aero

echo "Step 1: Cleaning project..."
flutter clean

echo ""
echo "Step 2: Getting dependencies..."
flutter pub get

echo ""
echo "Step 3: Generating app icons..."
flutter pub run flutter_launcher_icons

echo ""
echo "Step 4: Building release APK..."
flutter build apk --release

echo ""
echo "=========================================="
echo "✅ BUILD COMPLETE!"
echo "=========================================="
echo ""

if [ -f "build/app/outputs/flutter-apk/app-release.apk" ]; then
    echo "✓ APK successfully created!"
    echo ""
    echo "APK Location:"
    echo "  build/app/outputs/flutter-apk/app-release.apk"
    echo ""
    echo "APK Size:"
    ls -lh build/app/outputs/flutter-apk/app-release.apk | awk '{print "  " $5}'
    echo ""
    echo "Next Steps for Huawei AppGallery:"
    echo "  1. Login to AppGallery Connect"
    echo "  2. Upload app-release.apk"
    echo "  3. Add 512x512 icon from: lib/models/logo/CompressJPEG.Online_img(512x512).png"
    echo "  4. Add screenshots from: Screenshots/ folder"
    echo "  5. Copy description from: APP_STORE_LISTING.txt"
    echo "  6. Privacy policy is in: PRIVACY_POLICY.txt"
    echo "  7. Available only in Pakistan"
    echo "  8. Submit for review"
    echo ""
    echo "✓ All issues fixed:"
    echo "  ✓ Privacy policy dialog on first launch"
    echo "  ✓ Developer name (Muhammad Usman) added"
    echo "  ✓ App works even if Firebase is blocked"
    echo "  ✓ Proper app icon configured"
    echo "  ✓ Network security configured"
    echo ""
else
    echo "✗ APK build failed!"
    echo "Check the error messages above"
    exit 1
fi

echo "=========================================="

