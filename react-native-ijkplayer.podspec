require 'json'

# package = JSON.parse(File.read(File.join(__dir__, '../package.json')))

Pod::Spec.new do |s|
  package = JSON.parse(File.read(File.join(__dir__, 'package.json')))
  s.name           = 'react-native-ijkplayer'
  s.version        = package['version']
  s.summary        = package['description']
  s.description    = package['description']
  s.license        = package['license']
  s.author         = package['author']
  s.homepage       = package['homepage']
  s.source         = { :git => 'https://github.com/sunfan1/react-native-ijkvideo.git', :tag => s.version }

  s.requires_arc   = true
  s.platform       = :ios, '8.0'

  s.preserve_paths = 'LICENSE', 'README.md', 'package.json', 'index.js'
  s.source_files   = '**/*.{h,m}'
#   s.resource     = 'ios/libIJKPlayerSDK/libIJKPlayerSDK/LiveSDKResource.bundle'
#   s.vendored_libraries  = 'ios/libIJKPlayerSDK/libIJKPlayerSDK/libIJKPlayerSDK.a'
#     s.source = { :git => 'https://github.com/debugly/fsplayer.git', :tag => '1.0.2' }
#   s.vendored_frameworks = 'ios/IJKMediaFramework.framework', 'ios/IJKMediaFrameworkWithSSL.framework'
#   s.frameworks = "AVFoundation", "CoreMedia", 'VideoToolbox', 'Accelerate', 'AudioToolbox', 'Foundation','GLKit'
#   s.libraries = 'c++'
  s.dependency 'React'
  # s.dependency 'IJKPlayerSDK'
  s.dependency 'FSPlayer'
  s.dependency 'KTVHTTPCache'
end
