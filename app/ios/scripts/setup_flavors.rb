#!/usr/bin/env ruby
# Adds dev/staging/prod flavors to the iOS project, the way Flutter expects them:
# build configurations "<Debug|Release|Profile>-<flavor>", one xcconfig per
# configuration, and a shared scheme named after each flavor.
# Idempotent. Run from anywhere:  ruby app/ios/scripts/setup_flavors.rb
# Requires the `xcodeproj` gem (installed with CocoaPods).
Encoding.default_external = Encoding::UTF_8
require 'xcodeproj'
require 'fileutils'

IOS = File.expand_path('..', __dir__)
FLAVORS = {
  'dev'     => { suffix: '.dev',     name: 'Bhakti Dev' },
  'staging' => { suffix: '.staging', name: 'Bhakti Stg' },
  'prod'    => { suffix: '',         name: 'भक्ती' },
}.freeze
BASE_ID = 'com.sablesit.bhakti'
TYPES = { 'Debug' => :debug, 'Release' => :release, 'Profile' => :release }.freeze

project = Xcodeproj::Project.open(File.join(IOS, 'Runner.xcodeproj'))
runner = project.targets.find { |t| t.name == 'Runner' } or abort 'Runner target not found'
tests = project.targets.find { |t| t.name == 'RunnerTests' }

# Unflavored builds keep working: give them the display name the plist now reads.
runner.build_configurations.each do |c|
  c.build_settings['APP_DISPLAY_NAME'] ||= 'Bhakti'
end

flutter_group = project.main_group['Flutter'] || project.main_group.new_group('Flutter', 'Flutter')

FLAVORS.each do |flavor, info|
  TYPES.each do |base, type|
    name = "#{base}-#{flavor}"
    pods_name = "Pods-Runner.#{name.downcase}.xcconfig"
    xcconfig_path = File.join(IOS, 'Flutter', "#{name}.xcconfig")
    File.write(xcconfig_path, <<~XC)
      #include "#{base == 'Profile' ? 'Release' : base}.xcconfig"
      #include? "Pods/Target Support Files/Pods-Runner/#{pods_name}"
      PRODUCT_BUNDLE_IDENTIFIER = #{BASE_ID}#{info[:suffix]}
      APP_DISPLAY_NAME = #{info[:name]}
    XC
    ref = flutter_group.files.find { |f| f.path == "#{name}.xcconfig" } ||
          flutter_group.new_file("#{name}.xcconfig")

    [project, runner, tests].compact.each do |owner|
      list = owner.build_configuration_list
      next if list[name]
      source = list[base == 'Profile' ? 'Release' : base]
      cfg = project.new(Xcodeproj::Project::Object::XCBuildConfiguration)
      cfg.name = name
      cfg.build_settings = Marshal.load(Marshal.dump(source.build_settings))
      cfg.base_configuration_reference = source.base_configuration_reference
      list.build_configurations << cfg
    end

    cfg = runner.build_configuration_list[name]
    cfg.base_configuration_reference = ref
    # Target settings beat xcconfig values, so remove the ones the xcconfig supplies.
    cfg.build_settings.delete('PRODUCT_BUNDLE_IDENTIFIER')
    cfg.build_settings.delete('APP_DISPLAY_NAME')
  end

  # Shared scheme "<flavor>" pointing at the flavored configurations.
  scheme_dir = File.join(IOS, 'Runner.xcodeproj', 'xcshareddata', 'xcschemes')
  xml = File.read(File.join(scheme_dir, 'Runner.xcscheme'))
  xml = xml.gsub(/(<LaunchAction[^>]*?buildConfiguration = )"Debug"/m, "\\1\"Debug-#{flavor}\"")
           .gsub(/(<TestAction[^>]*?buildConfiguration = )"Debug"/m, "\\1\"Debug-#{flavor}\"")
           .gsub(/(<ProfileAction[^>]*?buildConfiguration = )"Profile"/m, "\\1\"Profile-#{flavor}\"")
           .gsub(/(<AnalyzeAction[^>]*?buildConfiguration = )"Debug"/m, "\\1\"Debug-#{flavor}\"")
           .gsub(/(<ArchiveAction[^>]*?buildConfiguration = )"Release"/m, "\\1\"Release-#{flavor}\"")
  File.write(File.join(scheme_dir, "#{flavor}.xcscheme"), xml)
end

project.save
puts "iOS flavors configured: #{FLAVORS.keys.join(', ')}"
