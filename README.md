# Entrolytics iOS SDK

Native iOS SDK for Entrolytics - First-party growth analytics for the edge.

## Features

- 📱 **Native Swift** - Pure Swift implementation
- 🔄 **Offline Support** - Queue events when offline
- 📊 **Automatic Tracking** - App lifecycle events
- 🎯 **Screen Tracking** - Track screen views
- 🛡️ **Type-Safe** - Full Swift type safety
- ⚡ **Lightweight** - No external dependencies
- 🐛 **Debug Mode** - Built-in debugging

## Requirements

- iOS 13.0+
- Swift 5.0+
- Xcode 12.0+

## Installation

### CocoaPods

Add to your `Podfile`:

```ruby
pod 'Entrolytics', '~> 2.0'
```

Then run:

```bash
pod install
```

### Swift Package Manager

Add to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/entrolytics/ios-sdk.git", from: "2.0.0")
]
```

## Quick Start

### Initialize in AppDelegate

```swift
import Entrolytics

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {

        Entrolytics.shared.initialize(config: Entrolytics.EntrolyticsConfig(
            endpoint: "https://entrolytics.dev",
            apiKey: "your-api-key",
            websiteId: "your-website-id",
            debug: true,
            enableOfflineTracking: true
        ))

        return true
    }
}
```

### Initialize in SwiftUI

```swift
import SwiftUI
import Entrolytics

@main
struct MyApp: App {
    init() {
        Entrolytics.shared.initialize(config: Entrolytics.EntrolyticsConfig(
            endpoint: "https://entrolytics.dev",
            apiKey: "your-api-key",
            websiteId: "your-website-id",
            debug: true
        ))
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
```

## Usage

### Track Custom Events

```swift
import Entrolytics

// Track button tap
@IBAction func purchaseButtonTapped() {
    Entrolytics.shared.track(Entrolytics.Event(
        event: "purchase",
        properties: [
            "amount": 99.99,
            "product_id": "prod_123",
            "currency": "USD"
        ]
    ))
}
```

### Track Screen Views

```swift
import Entrolytics

class ProfileViewController: UIViewController {
    override func viewDidAppear(_ animated: Bool) {
        super.viewDidAppear(animated)

        Entrolytics.shared.trackScreen("Profile", properties: [
            "user_type": "premium"
        ])
    }
}
```

### SwiftUI Screen Tracking

```swift
import SwiftUI
import Entrolytics

struct ProfileView: View {
    var body: some View {
        Text("Profile")
            .onAppear {
                Entrolytics.shared.trackScreen("Profile")
            }
    }
}
```

### Identify Users

```swift
import Entrolytics

func handleLogin(user: User) {
    Entrolytics.shared.identify(user.id, traits: [
        "email": user.email,
        "name": user.name,
        "plan": user.plan
    ])
}
```

## Configuration

```swift
struct EntrolyticsConfig {
    let endpoint: String              // Your Entrolytics endpoint
    let apiKey: String               // Your API key
    let websiteId: String            // Your website ID
    let debug: Bool                  // Enable debug logging
    let enableOfflineTracking: Bool  // Queue events when offline
    let maxOfflineEvents: Int        // Max events to queue (default: 100)
}
```

## Automatic Events

The SDK automatically tracks:

- `app_open` - When app launches
- `app_foreground` - When app comes to foreground
- `app_background` - When app goes to background

## API Reference

### `initialize(config: EntrolyticsConfig)`

Initialize the SDK with configuration.

### `track(_ event: Event)`

Track a custom event.

```swift
public struct Event {
    let event: String
    let properties: [String: Any]?
    let timestamp: Date?
}
```

### `trackScreen(_ screenName: String, properties: [String: Any]?)`

Track a screen view.

### `identify(_ userId: String, traits: [String: Any]?)`

Identify a user.

## Best Practices

1. **Initialize Early** - Initialize in AppDelegate or App struct
2. **Use Debug Mode** - Enable in development builds
3. **Track Screen Views** - Track in viewDidAppear or onAppear
4. **Identify Users** - Track after successful login
5. **Handle Errors** - SDK fails silently in production
6. **Enable Offline Tracking** - For better data collection

## Example App

See the `Example` directory for a complete sample app.

## License

MIT
