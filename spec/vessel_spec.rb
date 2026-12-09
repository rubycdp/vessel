# frozen_string_literal: true

require "spec_helper"

describe Vessel do
  describe ".logger=" do
    let(:log) { StringIO.new }
    let!(:default_logger) { described_class.logger }

    after { described_class.logger = default_logger }

    it "replaces the logger Vessel logs to" do
      described_class.logger = Logger.new(log)

      Vessel::Logger.info("saved")

      expect(log.string).to include("INFO -- : saved")
    end
  end
end
