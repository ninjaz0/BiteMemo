require "fileutils"
require "xcodeproj"

project_path = "BiteMemo.xcodeproj"
FileUtils.rm_rf(project_path)

project = Xcodeproj::Project.new(project_path)

app_target = project.new_target(:application, "BiteMemo", :ios, "17.0")
widget_target = project.new_target(:app_extension, "BiteMemoWidgetExtension", :ios, "17.0")
test_target = project.new_target(:unit_test_bundle, "BiteMemoTests", :ios, "17.0")
app_target.add_dependency(widget_target)
test_target.add_dependency(app_target)

app_group = project.main_group.new_group("BiteMemo", "BiteMemo")
shared_group = project.main_group.new_group("Shared", "Shared")
widget_group = project.main_group.new_group("BiteMemoWidget", "BiteMemoWidget")
test_group = project.main_group.new_group("BiteMemoTests", "BiteMemoTests")

Dir.glob("BiteMemo/**/*.swift").sort.each do |path|
  ref = app_group.new_file(path.sub("BiteMemo/", ""))
  app_target.source_build_phase.add_file_reference(ref)
end

entitlements_ref = app_group.new_file("BiteMemo.entitlements")
entitlements_ref.last_known_file_type = "text.plist.entitlements"

Dir.glob("Shared/**/*.swift").sort.each do |path|
  ref = shared_group.new_file(path.sub("Shared/", ""))
  app_target.source_build_phase.add_file_reference(ref)
  widget_target.source_build_phase.add_file_reference(ref)
end

Dir.glob("BiteMemoWidget/**/*.swift").sort.each do |path|
  ref = widget_group.new_file(path.sub("BiteMemoWidget/", ""))
  widget_target.source_build_phase.add_file_reference(ref)
end

widget_info_ref = widget_group.new_file("Info.plist")
widget_info_ref.last_known_file_type = "text.plist.xml"
widget_entitlements_ref = widget_group.new_file("BiteMemoWidget.entitlements")
widget_entitlements_ref.last_known_file_type = "text.plist.entitlements"

Dir.glob("BiteMemoTests/**/*.swift").sort.each do |path|
  ref = test_group.new_file(path.sub("BiteMemoTests/", ""))
  test_target.source_build_phase.add_file_reference(ref)
end

embed_extensions_phase = app_target.new_copy_files_build_phase("Embed App Extensions")
embed_extensions_phase.dst_subfolder_spec = "13"
widget_build_file = embed_extensions_phase.add_file_reference(widget_target.product_reference, true)
widget_build_file.settings = { "ATTRIBUTES" => ["RemoveHeadersOnCopy"] }

project.build_configurations.each do |config|
  config.build_settings["IPHONEOS_DEPLOYMENT_TARGET"] = "17.0"
  config.build_settings["SUPPORTED_PLATFORMS"] = "iphoneos iphonesimulator"
  config.build_settings["SWIFT_VERSION"] = "5.0"
end

app_target.build_configurations.each do |config|
  settings = config.build_settings
  settings["CODE_SIGN_ENTITLEMENTS"] = "BiteMemo/BiteMemo.entitlements"
  settings["CODE_SIGN_STYLE"] = "Automatic"
  settings["CURRENT_PROJECT_VERSION"] = "1"
  settings["DEVELOPMENT_TEAM"] = ""
  settings["ENABLE_PREVIEWS"] = "YES"
  settings["GENERATE_INFOPLIST_FILE"] = "NO"
  settings["INFOPLIST_FILE"] = "BiteMemo/Info.plist"
  settings["MARKETING_VERSION"] = "1.0"
  settings["PRODUCT_BUNDLE_IDENTIFIER"] = "com.yuxuanwu.bitememo"
  settings["PRODUCT_MODULE_NAME"] = "BiteMemo"
  settings["PRODUCT_NAME"] = "BiteMemo"
  settings["BITEMEMO_ENABLE_CLOUDKIT"] = config.name == "Release" ? "YES" : "NO"
  settings["SUPPORTED_PLATFORMS"] = "iphoneos iphonesimulator"
  settings["SUPPORTS_MACCATALYST"] = "NO"
  settings["SWIFT_VERSION"] = "5.0"
  settings["TARGETED_DEVICE_FAMILY"] = "1"
end

widget_target.build_configurations.each do |config|
  settings = config.build_settings
  settings["APPLICATION_EXTENSION_API_ONLY"] = "YES"
  settings["CODE_SIGN_ENTITLEMENTS"] = "BiteMemoWidget/BiteMemoWidget.entitlements"
  settings["CODE_SIGN_STYLE"] = "Automatic"
  settings["CURRENT_PROJECT_VERSION"] = "1"
  settings["DEVELOPMENT_TEAM"] = ""
  settings["GENERATE_INFOPLIST_FILE"] = "NO"
  settings["INFOPLIST_FILE"] = "BiteMemoWidget/Info.plist"
  settings["IPHONEOS_DEPLOYMENT_TARGET"] = "17.0"
  settings["LD_RUNPATH_SEARCH_PATHS"] = "$(inherited) @executable_path/Frameworks @executable_path/../../Frameworks"
  settings["MARKETING_VERSION"] = "1.0"
  settings["PRODUCT_BUNDLE_IDENTIFIER"] = "com.yuxuanwu.bitememo.widget"
  settings["PRODUCT_MODULE_NAME"] = "BiteMemoWidgetExtension"
  settings["PRODUCT_NAME"] = "$(TARGET_NAME)"
  settings["SKIP_INSTALL"] = "YES"
  settings["SUPPORTED_PLATFORMS"] = "iphoneos iphonesimulator"
  settings["SUPPORTS_MACCATALYST"] = "NO"
  settings["SWIFT_VERSION"] = "5.0"
  settings["TARGETED_DEVICE_FAMILY"] = "1"
end

test_target.build_configurations.each do |config|
  settings = config.build_settings
  settings["BUNDLE_LOADER"] = "$(TEST_HOST)"
  settings["CODE_SIGN_STYLE"] = "Automatic"
  settings["CURRENT_PROJECT_VERSION"] = "1"
  settings["DEVELOPMENT_TEAM"] = ""
  settings["GENERATE_INFOPLIST_FILE"] = "YES"
  settings["IPHONEOS_DEPLOYMENT_TARGET"] = "17.0"
  settings["MARKETING_VERSION"] = "1.0"
  settings["PRODUCT_BUNDLE_IDENTIFIER"] = "com.yuxuanwu.bitememo.tests"
  settings["PRODUCT_MODULE_NAME"] = "BiteMemoTests"
  settings["SUPPORTED_PLATFORMS"] = "iphoneos iphonesimulator"
  settings["SWIFT_VERSION"] = "5.0"
  settings["TEST_HOST"] = "$(BUILT_PRODUCTS_DIR)/BiteMemo.app/BiteMemo"
end

project.save

scheme = Xcodeproj::XCScheme.new
scheme.configure_with_targets(app_target, test_target)
scheme.set_launch_target(app_target)
scheme.save_as(project_path, "BiteMemo", true)
