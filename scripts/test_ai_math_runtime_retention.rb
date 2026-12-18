# frozen_string_literal: true
require "minitest/autorun"
require "tmpdir"
require "fileutils"
require_relative "ai_math_runtime_retention"

class RuntimeRetentionTest < Minitest::Test
  def test_rotation_is_idempotent_and_preserves_archives_and_other_config
    Dir.mktmpdir do |root|
      ids = %w[a b c].map { |letter| letter * 24 }
      runtime = File.join(root, AiMathRuntimeRetention::PREFIX)
      ids.each { |id| FileUtils.mkdir_p(File.join(runtime, id)) }
      data = File.dirname(runtime.chomp("/"))
      File.write(File.join(data, "dashboard.json"), JSON.generate("snapshot" => ids[2]))
      config = "title: unchanged\nexclude:\n  # BEGIN managed AI-math runtime exclusions\n  # Retained: #{ids[1]} #{ids[0]}\n  # END managed AI-math runtime exclusions\n  - unrelated\n"
      path = File.join(root, "_config.yaml")
      File.write(path, config)
      assert_equal [ids[2], ids[1]], AiMathRuntimeRetention.refresh(root)
      updated = File.read(path)
      assert_includes updated, "  - #{AiMathRuntimeRetention::PREFIX}#{ids[0]}\n"
      assert_equal config.gsub(AiMathRuntimeRetention::BLOCK, ""), updated.gsub(AiMathRuntimeRetention::BLOCK, "")
      AiMathRuntimeRetention.refresh(root)
      assert_equal updated, File.read(path)
      assert_equal ids.sort, Dir.children(runtime).sort
      File.write(File.join(data, "dashboard.json"), JSON.generate("snapshot" => "../unsafe"))
      assert_raises(RuntimeError) { AiMathRuntimeRetention.refresh(root) }
      assert_equal updated, File.read(path)
    end
  end
end
