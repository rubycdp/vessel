# frozen_string_literal: true

require "spec_helper"
require "open3"

module Vessel
  describe Logger do
    describe ".instance" do
      it("logs to stderr") { expect(stderr_of_logging).to include("INFO -- : info line") }
      it("keeps stdout free of logs") { expect(output_of_logging[:stdout]).to be_empty }
      it("skips debug lines by default") { expect(stderr_of_logging).not_to include("debug line") }
      it("logs at the level from VESSEL_LOG_LEVEL") { expect(stderr_of_logging("debug")).to include("debug line") }

      def stderr_of_logging(level = nil)
        output_of_logging(level)[:stderr]
      end

      def output_of_logging(level = nil)
        env = { "VESSEL_LOG_LEVEL" => level }
        code = 'Vessel::Logger.debug("debug line"); Vessel::Logger.info("info line")'
        stdout, stderr, = Open3.capture3(env, RbConfig.ruby, "-rbundler/setup", "-I", File.join(PROJECT_ROOT, "lib"),
                                         "-rvessel", "-e", code)
        { stdout: stdout, stderr: stderr }
      end
    end
  end
end
