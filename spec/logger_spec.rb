# frozen_string_literal: true

require "spec_helper"
require "open3"

module Vessel
  describe Logger do
    describe ".instance" do
      let(:level) { nil }
      let(:output) do
        code = 'Vessel::Logger.debug("debug line"); Vessel::Logger.info("info line")'
        stdout, stderr, = Open3.capture3({ "VESSEL_LOG_LEVEL" => level }, RbConfig.ruby, "-rbundler/setup",
                                         "-I", File.join(PROJECT_ROOT, "lib"), "-rvessel", "-e", code)
        { stdout: stdout, stderr: stderr }
      end

      it "logs to stderr and keeps stdout free of logs" do
        expect(output[:stderr]).to include("INFO -- : info line")
        expect(output[:stdout]).to be_empty
      end

      it "skips debug lines by default" do
        expect(output[:stderr]).not_to include("debug line")
      end

      context "with VESSEL_LOG_LEVEL set" do
        let(:level) { "debug" }

        it "logs at that level" do
          expect(output[:stderr]).to include("debug line")
        end
      end
    end
  end
end
