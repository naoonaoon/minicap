def parts(version)
  unless /\A(?:0|[1-9]\d*)(?:\.(?:0|[1-9]\d*)){2}\z/.match?(version)
    abort "Expected MAJOR.MINOR.PATCH, for example 0.3.0."
  end
  version.split(".").map(&:to_i)
end

abort "Supply one release version." unless ARGV.length == 1
version = ARGV.first.delete_prefix("v")
target = parts(version)
plist = "app/Info.plist"
current = IO.popen(["plutil", "-extract", "CFBundleShortVersionString", "raw", plist], &:read).chomp
abort "Cannot read #{plist}." unless $?.success?
abort "Choose a version newer than #{current}." unless (target <=> parts(current)).positive?

key = /(<key>CFBundleShortVersionString<\/key>\s*<string>)#{Regexp.escape(current)}<\/string>/
xml = File.read(plist)
abort "Expected one version in #{plist}." unless xml.scan(key).size == 1
updates = { plist => xml.sub(key, "\\1#{version}</string>") }

tag = "v#{current}"
reference = /#{Regexp.escape(tag)}(?![\d.])/
%w[README.md README.ja.md].each do |path|
  text = File.read(path, encoding: "UTF-8")
  unless text.scan("MiniCap-#{tag}-macos-arm64.zip").size == 2 &&
         text.include?("/releases/tag/#{tag})") && text.lines.include?("git checkout #{tag}\n") &&
         text.scan(reference).size == 6
    abort "Check the release references in #{path} before publishing."
  end
  if target.first > 0
    text = text.gsub("#{tag} pre-release", "#{tag} release").gsub("#{tag} プレリリース版", "#{tag} 正式版")
  end
  updates[path] = text.gsub(reference, "v#{version}")
end

updates.each { |path, contents| File.write(path, contents) }
puts version
