#!/usr/bin/env ruby
require 'fileutils'
require 'xcodeproj'

root = File.expand_path('..', __dir__)
project_path = File.join(root, 'Wishgrove.xcodeproj')

project = Xcodeproj::Project.new(project_path)
target = project.new_target(:application, 'Wishgrove', :ios, '16.0')

target.build_configurations.each do |config|
  config.build_settings.merge!(
    'PRODUCT_NAME' => '$(TARGET_NAME)',
    'PRODUCT_BUNDLE_IDENTIFIER' => 'com.zhizhuo.wishgrove',
    'MARKETING_VERSION' => '0.1.0',
    'CURRENT_PROJECT_VERSION' => '1',
    'IPHONEOS_DEPLOYMENT_TARGET' => '16.0',
    'TARGETED_DEVICE_FAMILY' => '1',
    'SWIFT_VERSION' => '5.0',
    'GENERATE_INFOPLIST_FILE' => 'YES',
    'INFOPLIST_KEY_UIApplicationSceneManifest_Generation' => 'YES',
    'INFOPLIST_KEY_UILaunchScreen_Generation' => 'YES',
    'INFOPLIST_KEY_UISupportedInterfaceOrientations' => 'UIInterfaceOrientationPortrait',
    'ASSETCATALOG_COMPILER_GENERATE_SWIFT_ASSET_SYMBOL_EXTENSIONS' => 'YES',
    'CODE_SIGN_STYLE' => 'Automatic'
  )
end

def sync_group(parent_group, disk_dir, target)
  Dir.children(disk_dir).sort.each do |entry|
    next if entry.start_with?('.')

    disk_path = File.join(disk_dir, entry)

    if File.directory?(disk_path)
      if entry.end_with?('.xcassets')
        reference = parent_group.new_file(entry)
        target.add_resources([reference])
      else
        child_group = parent_group.new_group(entry, entry)
        sync_group(child_group, disk_path, target)
      end
    elsif entry.end_with?('.swift')
      reference = parent_group.new_file(entry)
      target.add_file_references([reference])
    end
  end
end

app_group = project.main_group.new_group('Wishgrove', 'Wishgrove')
sync_group(app_group, File.join(root, 'Wishgrove'), target)

core_group = project.main_group.new_group('WishgroveCore', 'Core/Sources/WishgroveCore')
sync_group(core_group, File.join(root, 'Core/Sources/WishgroveCore'), target)

project.save
puts "Generated #{project_path}"
