# frozen_string_literal: true

require "spec_helper"
require "support/server"

module Vessel
  describe CLI do
    describe "#start" do
      it("logs at the level from --log-level") { expect(log_of_start("--log-level=debug")).to include(debug_line) }
      it("logs at the info level without --log-level") { expect(log_of_start).not_to include(debug_line) }

      def log_of_start(*options)
        url = TestServer.instance.url("/pages/3")
        Class.new(Cargo) do
          domain "cli.test"
          driver :mechanize
          start_urls url
          def parse; end
        end
        allow(Vessel).to receive(:boot)
        capture_log { described_class.start(["start", "cli.test", *options]) }
      ensure
        ENV.delete("VESSEL_LOG_LEVEL")
      end

      def capture_log
        io = StringIO.new
        previous = Vessel.logger
        Vessel.logger = ::Logger.new(io, level: :info)
        yield
        io.string
      ensure
        Vessel.logger = previous
      end

      def debug_line
        "Engine: crawler starts processing"
      end
    end
  end
end
