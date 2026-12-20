Pod::Spec.new do |s|
  s.name             = 'cbr'
  s.version          = '1.0.0'
  s.summary          = 'Extraction CBR/RAR pour Vignettes (UnrarKit).'
  s.description      = 'Extrait les images des archives CBR/RAR avec UnrarKit.'
  s.homepage         = 'https://github.com/abbeycode/UnrarKit'
  s.license          = { :type => 'MIT' }
  s.author           = { 'Vignettes' => 'vignettes@example.invalid' }
  s.source           = { :path => '.' }
  s.source_files     = 'Classes/**/*'
  s.dependency 'Flutter'
  s.dependency 'UnrarKit', '~> 2.9'
  s.platform         = :ios, '14.0'
  s.pod_target_xcconfig = { 'DEFINES_MODULE' => 'YES', 'EXCLUDED_ARCHS[sdk=iphonesimulator*]' => 'i386' }
  s.swift_version    = '5.0'
end
