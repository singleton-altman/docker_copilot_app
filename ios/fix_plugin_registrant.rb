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

contents = contents.gsub(
  /#if __has_include\((<[^>]+>)\)\s*\n#import \1\s*\n#else\s*\n(?:@import [\w_]+;|#import \1)\s*\n#endif/m,
  '#import \1'
)

contents = contents.gsub(/@import ([\w_]+);/) do
  resolve_plugin_header(Regexp.last_match(1)) || Regexp.last_match(0)
end

File.write(registrant, contents) if contents != original
