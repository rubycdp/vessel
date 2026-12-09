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

  describe "#uri_encode" do
    it("encodes the url") { expect(silence_stderr { response.uri_encode("/a b") }).to eq("/a%20b") }

    it "warns that it is deprecated" do
      expect { response.uri_encode("/a b") }.to output(encode_warning(__LINE__)).to_stderr
    end

    def encode_warning(line) = deprecation("uri_encode", "url_encode", line)
  end

  describe "#uri_decode" do
    it("decodes the url") { expect(silence_stderr { response.uri_decode("/a%20b") }).to eq("/a b") }

    it "warns that it is deprecated" do
      expect { response.uri_decode("/a%20b") }.to output(decode_warning(__LINE__)).to_stderr
    end

    def decode_warning(line) = deprecation("uri_decode", "url_decode", line)
  end

  def response = described_class.new(url: "https://example.com", handler: :item)
end
