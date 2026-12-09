# frozen_string_literal: true

require "spec_helper"
require "support/deprecation"

describe Vessel::Response do
  include Deprecation

  describe "#callback" do
    it("returns the handler") { expect(silence_stderr { response.callback }).to eq(:item) }

    it("warns that it is deprecated") { expect { response.callback }.to output(callback_warning(__LINE__)).to_stderr }

    def callback_warning(line) = deprecation("callback", "handler", line)
  end

  def response = described_class.new(url: "https://example.com", handler: :item)
end
