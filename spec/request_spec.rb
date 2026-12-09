# frozen_string_literal: true

require "spec_helper"
require "support/deprecation"

describe Vessel::Request do
  include Deprecation

  describe ".new" do
    it "takes the callback option as the handler" do
      expect(silence_stderr { described_class.new(callback: :item) }.handler).to eq(:item)
    end

    it "warns that the callback option is deprecated" do
      expect { described_class.new(callback: :item) }.to output(callback_option_warning(__LINE__)).to_stderr
    end

    def callback_option_warning(line) = deprecation("callback:", "handler:", line)
  end

  describe "#callback" do
    it("returns the handler") { expect(silence_stderr { request.callback }).to eq(:item) }

    it("warns that it is deprecated") { expect { request.callback }.to output(callback_warning(__LINE__)).to_stderr }

    def request = described_class.new(handler: :item)

    def callback_warning(line) = deprecation("callback", "handler", line)
  end
end
