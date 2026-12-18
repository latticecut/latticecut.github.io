# frozen_string_literal: true
require "json"
require "digest"
site = ARGV.fetch(0)
bytes = Dir.glob(File.join(site, "**", "*"), File::FNM_DOTMATCH).select { |path| File.file?(path) }.sum { |path| File.size(path) }
raise "Pages artifact exceeds 900 MiB: #{bytes} bytes" if bytes > 900 * 1024 * 1024
data = File.join(site, "projects/ai-math/data")
dashboard = JSON.parse(File.read(File.join(data, "dashboard.json")))
snapshot = dashboard.fetch("snapshot")
dashboard.fetch("assets").each do |path, expected|
  raise "Unsafe runtime path" unless path.start_with?("runtime/#{snapshot}/") && !path.split("/").include?("..")
  raise "Missing or mismatching runtime asset: #{path}" unless Digest::SHA256.file(File.join(data, path)).hexdigest == expected
end
runtime = File.join(data, "runtime")
raise "Missing active runtime" unless File.directory?(File.join(runtime, snapshot))
raise "Too many deployed runtime snapshots" if Dir.children(runtime).length > 2
puts "Pages artifact: #{bytes} bytes; active runtime #{snapshot}; #{Dir.children(runtime).length} snapshots"
