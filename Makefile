STORE_ID := radar
EXTRA_ASSETS := dist/airscope.apk
RELEASE_DEPS := legacy-asset

.PHONY: run build clean test legacy-asset

run:
	flutter pub get && flutter run

build:
	flutter pub get && flutter build apk --release --target-platform android-arm64

legacy-asset:
	@mkdir -p dist && cp "$(APK)" dist/airscope.apk

test:
	flutter analyze && flutter test

clean:
	flutter clean
	rm -rf dist

# deploy, release, bump, store-check, store-meta, version
include store.mk
