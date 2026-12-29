set default-list

swiftformat_base := "/tmp/swiftformat-base"

# Build the app (Debug)
build:
    xcodebuild -project PasteUnformatted.xcodeproj -scheme PasteUnformatted -configuration Debug build

# Run the unit tests
test:
    xcodebuild -project PasteUnformatted.xcodeproj -scheme PasteUnformatted -configuration Debug -destination 'platform=macOS' test

[private]
fetch-swiftformat-config:
    curl -sL https://raw.githubusercontent.com/brzzdev/Configs/main/Swift/swiftformat -o {{ swiftformat_base }}

# Format Swift sources
format: fetch-swiftformat-config
    mint run swiftformat . --base-config {{ swiftformat_base }}

# Lint Swift sources
lint:
    swiftlint
