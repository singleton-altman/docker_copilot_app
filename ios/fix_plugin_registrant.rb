#!/usr/bin/env ruby
registrant = File.join(__dir__, 'Runner', 'GeneratedPluginRegistrant.m')
exit 0 unless File.exist?(registrant)

def resolve_plugin_header(module_name)
  public_dir = File.join(__dir__, 'Pods', 'Headers', 'Public', module_name)
  return nil unless Dir.exist?(public_dir)

  umbrella = File.join(public_dir, "#{module_name}-umbrella.h")
  if File.exist?(umbrella)
    File.read(umbrella).scan(/#import "([^"]+\.h)"/).flatten.each do |header|
      return "#import <#{module_name}/#{header}>"
    end
  end

  Dir.glob(File.join(public_dir, '*Plugin.h')).sort.each do |path|
    return "#import <#{module_name}/#{File.basename(path)}>"
  end

  Dir.glob(File.join(public_dir, '*.h')).reject { |path| path.end_with?('-umbrella.h') }.sort.each do |path|
    return "#import <#{module_name}/#{File.basename(path)}>"
  end

  nil
end

contents = File.read(registrant)
original = contents.dup

# url_launcher_ios is Swift-only in current releases and does not expose the
# old Objective-C plugin header. Always import its module instead.
contents = contents.gsub(
  /#if __has_include\(<url_launcher_ios\/URLLauncherPlugin\.h>\)\s*\n#import <url_launcher_ios\/URLLauncherPlugin\.h>\s*\n#else\s*\n@import url_launcher_ios;\s*\n#endif/m,
  '@import url_launcher_ios;'
)
# Also handle registrants that already contain the legacy direct imports.
contents = contents.gsub(
  '#import <url_launcher_ios/URLLauncherPlugin.h>',
  '@import url_launcher_ios;'
)

File.write(registrant, contents) if contents != original
