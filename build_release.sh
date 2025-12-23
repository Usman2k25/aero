#!/bin/bash
# Aero App - Complete Build Script for Huawei AppGallery

echo "=========================================="
echo "AERO APP - BUILDING RELEASE APK"
echo "=========================================="
echo ""

# Navigate to project
cd /Users/usman/AndroidStudioProjects/aero

# Clean previous builds
echo "🧹 Cleaning previous builds..."
flutter clean

# Get dependencies
echo "📦 Getting dependencies..."
flutter pub get

# Build release APK
echo "🔨 Building release APK..."
flutter build apk --release

echo ""
echo "=========================================="
echo "✅ BUILD COMPLETE!"
echo "=========================================="
echo ""
echo "Your APK is ready at:"
echo "build/app/outputs/flutter-apk/app-release.apk"
echo ""
echo "APK Details:"
ls -lh build/app/outputs/flutter-apk/app-release.apk
echo ""
echo "Next steps:"
echo "1. Create Huawei Developer account"
echo "2. Upload this APK to AppGallery Connect"
echo "3. Add screenshots and description"
echo "4. Submit for review"
echo ""
echo "=========================================="

