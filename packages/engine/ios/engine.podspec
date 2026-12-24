Pod::Spec.new do |s|
  s.name             = 'engine'
  s.version          = '0.1.0'
  s.summary          = 'The real engine. Reads and sorts the gallery on the phone.'
  s.homepage         = 'https://github.com/Priyanka15802/gallery-cleaner'
  s.license          = { :type => 'Proprietary' }
  s.author           = 'Track A'
  s.source           = { :path => '.' }
  s.source_files     = 'engine/Sources/engine/**/*.swift'
  s.resource_bundles = {
    'engine_privacy' => ['engine/Sources/engine/PrivacyInfo.xcprivacy'],
    'engine_models' => ['engine/Sources/engine/DevanagariLines.mlpackage'],
  }
  s.dependency 'Flutter'
  s.platform         = :ios, '16.0'
  s.swift_version    = '5.0'

  # Flutter.framework does not contain a i386 slice.
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
end
