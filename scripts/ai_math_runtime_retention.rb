# frozen_string_literal: true
require "json"

module AiMathRuntimeRetention
  PREFIX = "projects/ai-math/data/runtime/"
  ID = /\A[0-9a-f]{24}\z/
  BLOCK = /^  # BEGIN managed AI-math runtime exclusions\n.*?^  # END managed AI-math runtime exclusions\n/m

  def self.refresh(root)
    config_path = File.join(root, "_config.yaml")
    config = File.read(config_path)
    blocks = config.scan(BLOCK)
    raise "Expected one managed runtime block" unless blocks.length == 1
    previous = blocks.first[/^  # Retained: (.*)$/, 1].to_s.split
    raise "Invalid retained snapshot IDs" unless previous.all? { |id| ID.match?(id) }
    current = JSON.parse(File.read(File.join(root, "projects/ai-math/data/dashboard.json"))).fetch("snapshot")
    raise "Invalid current snapshot" unless current.is_a?(String) && ID.match?(current)
    runtime = File.join(root, PREFIX)
    available = Dir.children(runtime).sort
    raise "Unexpected runtime entry" unless available.all? { |id| ID.match?(id) && File.directory?(File.join(runtime, id)) && !File.symlink?(File.join(runtime, id)) }
    raise "Missing current runtime" unless available.include?(current)
    retained = ([current] + previous).uniq.select { |id| available.include?(id) }.first(2)
    replacement = "  # BEGIN managed AI-math runtime exclusions\n" \
      "  # Retained: #{retained.join(' ')}\n" \
      "  # Historical snapshots remain in Git; deploy only current + previous.\n" \
      + (available - retained).map { |id| "  - #{PREFIX}#{id}\n" }.join \
      + "  # END managed AI-math runtime exclusions\n"
    updated = config.sub(BLOCK, replacement)
    File.write(config_path, updated) unless updated == config
    retained
  end
end
