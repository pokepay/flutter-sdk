#
# To learn more about a Podspec see http://guides.cocoapods.org/syntax/podspec.html.
# Run 'pod lib lint pokepay_sdk.podspec' to validate before publishing.
#
Pod::Spec.new do |s|
  s.name             = 'pokepay_sdk'
  s.version          = '2.4.0'
  s.summary          = 'Pokepay flutter SDK'
  s.description      = <<-DESC
Pokepay flutter SDK
                       DESC
  s.homepage         = 'http://pay.pocket-change.jp/'
  s.license          = { :file => '../LICENSE' }
  s.author           = { 'pokepay developer team' => 'dev@pockepay.jp' }
  s.source           = { :path => '.' }
  # ネイティブ iOS SDK (pokepay/ios-sdk) のソースを backend/ に vendoring して
  # 直接コンパイルする。CocoaPods trunk が 2026-12-02 に read-only になり
  # Pokepay pod の新バージョンを公開できなくなったため。
  # 再同期は tool/sync_ios_sdk.sh を使う。doc/native-source-vendoring.md 参照。
  s.source_files = 'Classes/**/*', 'backend/Sources/**/*.swift'
  s.dependency 'Flutter'
  # vendoring したソースが必要とする依存 (以前は Pokepay pod が宣言していた)
  s.dependency 'APIKit', '~> 5.4.0'
  s.platform = :ios, '15.0'

  # Flutter.framework does not contain a i386 slice. Only x86_64 simulators are supported.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'VALID_ARCHS[sdk=iphonesimulator*]' => 'x86_64' }
  s.swift_version = '5.0'

end
