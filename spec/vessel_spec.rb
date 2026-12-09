# frozen_string_literal: true

require "spec_helper"
require "support/deprecation"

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

  describe ".const_missing" do
    include Deprecation

    it("resolves Vessel::Crawler to Vessel::Cargo") { expect(silence_stderr { Vessel::Crawler }).to be(Vessel::Cargo) }

    it "warns that Vessel::Crawler is deprecated and names the caller" do
      expect { Vessel::Crawler }.to output(crawler_warning(__LINE__)).to_stderr
    end

    it "warns once for the same caller" do
      expect { 2.times { Vessel::Crawler } }.to output(crawler_warning(__LINE__)).to_stderr
    end

    it("raises NameError for other missing constants") { expect { Vessel::Missing }.to raise_error(NameError) }

    def crawler_warning(line) = deprecation("Vessel::Crawler", "Vessel::Cargo", line)
  end
end
