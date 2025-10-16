# CheerCenter

This is the central repository for the CheerCenter iOS and macOS application.

## Getting Started

### SwiftLint Integration (Required)

To ensure code consistency and quality, this project uses SwiftLint. You must add it to your local build process.

1.  **Install SwiftLint:** If you don't have it, install it via Homebrew:
    ```sh
    brew install swiftlint
    ```

2.  **Add Build Phase to Xcode:**
    *   In the CheerCenter Xcode project, navigate to the **CheerCenter** target.
    *   Go to the **Build Phases** tab.
    *   Click the **"+"** button and select **"New Run Script Phase"**.
    *   Paste the following script into the shell script area:

    ```bash
    if which swiftlint >/dev/null; then
      swiftlint
    else
      echo "warning: SwiftLint not installed, download from https://github.com/realm/SwiftLint"
    fi
    ```
    *   Drag this new phase to run just before the "Compile Sources" phase.

This will run SwiftLint on every build and show warnings or errors directly in Xcode.
