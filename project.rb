require 'xcodeproj'
project = Xcodeproj::Project.new('R3.xcodeproj')
target = project.new_target(:framework, 'R3', :ios, '18.0')
files = %w[
  Segments.swift LocalGoogle.swift LayoutRefresh.swift SettingsSheetView.swift
  src/Tweak/Swift/AppleTranslationEngine.swift
  src/Tweak/Swift/SettingsStore.swift
  src/Tweak/Swift/ViewTranslationController.swift
  src/Sources/RedditRuCore/TranslationFilter.swift
  src/Sources/RedditRuCore/TranslationCache.swift
  src/Tweak/ObjC/RRTBLoader.m
]
files.each do |file|
  raise file unless File.file?(file)
  target.source_build_phase.add_file_reference(project.main_group.new_file(file))
end
File.write('src/Tweak/ObjC/module.modulemap', 'module R3Bridge { header "RRTBLoader.h" export * }')
target.build_configurations.each do |c|
  c.build_settings.merge!({
    'PRODUCT_BUNDLE_IDENTIFIER' => 'local.reader.translation.R3',
    'GENERATE_INFOPLIST_FILE' => 'YES',
    'PRODUCT_NAME' => 'R3',
    'SWIFT_VERSION' => '5.0',
    'CLANG_ENABLE_MODULES' => 'YES',
    'CLANG_ENABLE_OBJC_ARC' => 'YES',
    'DEFINES_MODULE' => 'NO',
    'ENABLE_USER_SCRIPT_SANDBOXING' => 'NO',
    'SWIFT_INCLUDE_PATHS' => '$(inherited) "$(SRCROOT)/src/Tweak/ObjC"',
    'OTHER_LDFLAGS' => '$(inherited) -ObjC -framework Translation',
    'LD_DYLIB_INSTALL_NAME' => '@rpath/RedditRuTranslateBark.dylib',
    'LD_RUNPATH_SEARCH_PATHS' => '$(inherited) @executable_path/Frameworks @loader_path/Frameworks /usr/lib/swift',
    'SKIP_INSTALL' => 'YES'
  })
end
project.save
scheme = Xcodeproj::XCScheme.new
scheme.add_build_target(target)
scheme.save_as(project.path, 'R3', true)
