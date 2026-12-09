# frozen_string_literal: true

require "spec_helper"

describe Vessel::Response do
  def response(url = "https://example.com/quotes/") = described_class.new(url: url, handler: :parse)

  describe "#absolute_url" do
    it("resolves a relative url against the url of the response") { expect(absolute("page/2")).to eq(quotes("page/2")) }
    it("resolves an absolute path against the host") { expect(absolute("/tag/love")).to eq("https://example.com/tag/love") }
    it("encodes the url") { expect(absolute("tag/hard work")).to eq(quotes("tag/hard%20work")) }
    it("leaves an encoded url as is") { expect(absolute("tag/hard%20work")).to eq(quotes("tag/hard%20work")) }
    it("skips the encoding when told to") { expect(response.absolute_url("a b", encode: false)).to eq(quotes("a b")) }

    def absolute(url) = response.absolute_url(url)

    def quotes(path) = "https://example.com/quotes/#{path}"
  end

  describe "#join_url" do
    it("joins two urls") { expect(response.join_url("https://example.com/a/", "b")).to eq("https://example.com/a/b") }
  end

  describe "#url_encode" do
    it("percent-encodes the url") { expect(response.url_encode("/a b")).to eq("/a%20b") }
  end

  describe "#url_decode" do
    it("percent-decodes the url") { expect(response.url_decode("/a%20b")).to eq("/a b") }
  end

  describe "#stub?" do
    it("returns true without a url") { expect(response(nil).stub?).to be(true) }
    it("returns false with a url") { expect(response.stub?).to be(false) }
  end
end
