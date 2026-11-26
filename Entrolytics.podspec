Pod::Spec.new do |s|
  s.name             = 'Entrolytics'
  s.version          = '2.2.0'
  s.summary          = 'iOS SDK for Entrolytics - First-party growth analytics for the edge'
  s.description      = <<-DESC
    Native iOS SDK for Entrolytics analytics platform.
    Track events, screen views, and user behavior in your iOS apps.
  DESC

  s.homepage         = 'https://entrolytics.dev'
  s.license          = { :type => 'MIT', :file => 'LICENSE' }
  s.author           = { 'Entrolytics' => 'hey@entrolytics.dev' }
  s.source           = { :git => 'https://github.com/entrolytics/ios-sdk.git', :tag => s.version.to_s }

  s.ios.deployment_target = '13.0'
  s.swift_version = '5.0'

  s.source_files = 'Sources/Entrolytics/**/*'

  s.frameworks = 'Foundation', 'UIKit'
end
