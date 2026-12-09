# frozen_string_literal: true

require "spec_helper"

describe Vessel do
  describe ".logger=" do
    it("replaces the logger Vessel logs to") { expect(logged_with_own_logger).to include("INFO -- : saved") }

    def logged_with_own_logger
      io = StringIO.new
      previous = described_class.logger
      described_class.logger = Logger.new(io)
      Vessel::Logger.info("saved")
      io.string
    ensure
      described_class.logger = previous
    end
  end
end
