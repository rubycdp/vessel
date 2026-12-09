# frozen_string_literal: true

require "spec_helper"

describe Vessel::Response do
  subject(:response) { described_class.new(url: "https://example.com/quotes/", handler: :parse) }

  describe "#absolute_url" do
    it "resolves a relative url against the url of the response" do
      expect(response.absolute_url("page/2")).to eq("https://example.com/quotes/page/2")
    end

    it "resolves an absolute path against the host" do
      expect(response.absolute_url("/tag/love")).to eq("https://example.com/tag/love")
    end

    it "encodes the url" do
      expect(response.absolute_url("tag/hard work")).to eq("https://example.com/quotes/tag/hard%20work")
    end

    it "leaves an encoded url as is" do
      expect(response.absolute_url("tag/hard%20work")).to eq("https://example.com/quotes/tag/hard%20work")
    end

    it "skips the encoding when told to" do
      expect(response.absolute_url("a b", encode: false)).to eq("https://example.com/quotes/a b")
    end
  end

  describe "#join_url" do
    it "joins two urls" do
      expect(response.join_url("https://example.com/a/", "b")).to eq("https://example.com/a/b")
    end
  end

  describe "#url_encode" do
    it "percent-encodes the url" do
      expect(response.url_encode("/a b")).to eq("/a%20b")
    end
  end

  describe "#url_decode" do
    it "percent-decodes the url" do
      expect(response.url_decode("/a%20b")).to eq("/a b")
    end
  end

  describe "#stub?" do
    it "returns false with a url" do
      expect(response.stub?).to be(false)
    end

    it "returns true without a url" do
      expect(described_class.new(handler: :parse).stub?).to be(true)
    end
  end
end
