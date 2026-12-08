# frozen_string_literal: true

require "spec_helper"
require "support/server"

describe "Crawling" do
  let(:server) { TestServer.instance }
  let(:items) { [] }
  let(:titles) { ["Page 1", "Page 2", "Page 3"] }
  let(:crawler) do
    Class.new(Vessel::Cargo) do
      threads max: 1

      def parse
        yield({ title: at_css("h1").text, header: at_css("#header").text, cookie: at_css("#cookie").text,
                script: at_css("#script").text, status: response.status, size: response.size,
                cookies: response.cookies.map { |c| "#{c[:name]}=#{c[:value]}" } })

        link = at_css("a.next")
        yield request(url: absolute_url(link.attribute("href").to_s)) if link
      end
    end
  end

  def crawl
    crawler.run { |i| items << i }
    items.sort_by { |i| i[:title] }
  end

  shared_examples "a driver" do
    before do
      crawler.driver(driver_name)
      crawler.start_urls(server.url("/pages/1"))
    end

    it "follows links and yields an item for every page" do
      expect(crawl).to match(titles.map { |t| a_hash_including(title: t, status: 200, size: be_positive) })
    end

    it "runs scripts on the page when the driver supports it" do
      expect(crawl.map { |i| i[:script] }).to all(eq(script_result))
    end

    it "sends headers" do
      crawler.headers("X-Test" => "vessel")

      expect(crawl.map { |i| i[:header] }).to all(eq("vessel"))
    end

    it "sends cookies from the settings" do
      crawler.cookie(name: "token", value: "secret", domain: "127.0.0.1", path: "/")

      expect(crawl.first[:cookie]).to eq("token=secret")
    end

    it "keeps the cookies a page sets for the next requests" do
      expect(crawl.map { |i| i[:cookie] }).to eq(["", "visited=1", "visited=2"])
      expect(items.map { |i| i[:cookies] }).to eq([["visited=1"], ["visited=2"], ["visited=3"]])
    end

    it "drops the cookies a page sets when they aren't allowed" do
      crawler.allow_cookies(false)

      expect(crawl.map { |i| i[:cookie] }).to all(eq(""))
    end

    it "crawls through a proxy" do
      proxy = Class.new(Vessel::RoundRobinProxy)
      proxy.const_set(:PROXIES, [{ host: "127.0.0.1", port: server.port }].freeze)
      crawler.proxy(proxy)
      crawler.start_urls("http://vessel.test/pages/1")

      expect(crawl.map { |i| i[:title] }).to eq(titles)
    end

    it "retries a request that fails with a network error" do
      url = "http://127.0.0.1:#{closed_port}/"
      allow(Vessel::Logger.instance).to receive(:error)
      crawler.network_error_attempts(2)
      crawler.start_urls(url)

      expect(crawl).to be_empty
      expect(Vessel::Logger.instance).to have_received(:error).with("Driver: network issue for #{url}, attempt #1")
      expect(Vessel::Logger.instance).to have_received(:error).with("Driver: network issue for #{url}, attempt #2")
    end

    def closed_port
      server = TCPServer.new("127.0.0.1", 0)
      server.addr[1]
    ensure
      server.close
    end
  end

  context "with ferrum" do
    let(:driver_name) { :ferrum }
    let(:script_result) { "executed" }

    it_behaves_like "a driver"

    it "doesn't load blacklisted resources" do
      crawler.driver(driver_name)
      crawler.start_urls(server.url("/pages/3"))
      full_size = crawl.first[:size]

      items.clear
      crawler.blacklist([/image\.png/])

      expect(crawl.first[:size]).to be < full_size - 1000
    end
  end

  context "with mechanize" do
    let(:driver_name) { :mechanize }
    let(:script_result) { "" }

    it_behaves_like "a driver"
  end
end
