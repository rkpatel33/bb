Pod::Spec.new do |s|
  s.name           = 'ComposerTray'
  s.version        = '1.0.0'
  s.summary        = 'Native photo, camera and file tray for the bb composer'
  s.author         = 'bb'
  s.homepage       = 'https://getbb.app'
  s.license        = 'MIT'
  s.platforms      = { :ios => '16.4' }
  s.source         = { git: '' }
  s.static_framework = true
  s.dependency 'ExpoModulesCore'
  s.frameworks = 'PhotosUI', 'WebKit'
  s.source_files = '**/*.swift'
end
