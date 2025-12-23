#!/bin/bash
# Aero App Release Setup Script

echo "=========================================="
echo "AERO APP - HUAWEI APPGALLERY SETUP"
echo "=========================================="
echo ""

# Step 1: Generate Keystore
echo "Step 1: Generating release keystore..."
keytool -genkeypair -v -keystore ~/aero-release-key.jks \
  -alias aero \
  -keyalg RSA \
  -keysize 2048 \
  -validity 10000 \
  -storepass aero123456 \
  -keypass aero123456 \
  -dname "CN=Aero, OU=Dev, O=Aero, L=Karachi, ST=Sindh, C=PK"

echo ""
echo "✅ Keystore created at: ~/aero-release-key.jks"
echo ""
echo "IMPORTANT - SAVE THESE CREDENTIALS:"
echo "Store Password: aero123456"
echo "Key Password: aero123456"
echo "Key Alias: aero"
echo ""
echo "=========================================="
echo "Setup complete! Now run the Flutter commands."
echo "=========================================="

