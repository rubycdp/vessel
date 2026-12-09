# frozen_string_literal: true

require "spec_helper"
require "support/server"
require "tmpdir"

module Vessel
  describe CLI do
    let(:page_url) { TestServer.instance.url("/pages/3") }
    let(:tmpdir) { Dir.mktmpdir }

    before { allow(Vessel).to receive(:boot) }

    after { FileUtils.remove_entry(tmpdir) }

    def define_crawler(name, url = page_url, &)
      Class.new(Cargo) do
        domain name
        driver :mechanize
        start_urls url
        class_eval(&) if block_given?
      end
    end

    describe "#version" do
      it "prints the version" do
        expect { described_class.start(["version"]) }.to output("#{Vessel::VERSION}\n").to_stdout
      end
    end

    describe "#new" do
      before do
        allow($stdout).to receive(:puts)
        Dir.chdir(tmpdir) { described_class.start(%w[new demo]) }
      end

      it "copies the project skeleton" do
        expect(Dir.children(File.join(tmpdir, "demo"))).to include("config", "Gemfile")
        expect(File).to exist(File.join(tmpdir, "demo/config/boot.rb"))
      end

      it "adds the folders for the crawlers" do
        expect(File).to be_directory(File.join(tmpdir, "demo/crawlers"))
        expect(File).to be_directory(File.join(tmpdir, "demo/lib/helpers"))
      end
    end

    describe "#generate" do
      let(:crawler_file) { File.join(tmpdir, "crawlers/example.com.rb") }

      before do
        Dir.mkdir(File.join(tmpdir, "crawlers"))
        Dir.chdir(tmpdir) { described_class.start(["generate", "example.com"]) }
      end

      it "writes a crawler for the domain" do
        expect(File.read(crawler_file)).to include("class ExampleCom < ApplicationCrawler", 'domain "example.com"')
      end

      it "starts the crawler at the domain" do
        expect(File.read(crawler_file)).to include('start_urls "https://example.com"')
      end
    end

    describe "#list" do
      it "prints the names of the crawlers" do
        define_crawler("a.test")

        expect { Dir.chdir(tmpdir) { described_class.start(["list"]) } }.to output(/^a\.test$/).to_stdout
      end
    end

    describe "#settings" do
      before { define_crawler("s.test") }

      it "prints the settings of the crawler" do
        expect { described_class.start(["settings", "s.test"]) }.to output(/Delay: 0\nAllow cookies: true/).to_stdout
      end

      it "prints the start urls" do
        expect { described_class.start(["settings", "s.test"]) }.to output(/#{Regexp.escape(page_url)}/).to_stdout
      end
    end

    describe "#parse" do
      it "calls the handler with the response of the url" do
        define_crawler("parse.test") do
          def parse_title = puts("#{at_css('h1').text} #{data[:category]}")
        end

        expect { described_class.start(["parse", "parse.test", page_url, "parse_title", "--data=category:humor"]) }
          .to output("Page 3 humor\n").to_stdout
      end
    end

    describe "#start" do
      let(:log) { StringIO.new }
      let!(:default_logger) { Vessel.logger }

      before do
        Vessel.logger = ::Logger.new(log, level: :info)
        define_crawler("cli.test") { def parse = nil }
      end

      after do
        Vessel.logger = default_logger
        ENV.delete("VESSEL_LOG_LEVEL")
      end

      it "logs at the level from --log-level" do
        described_class.start(["start", "cli.test", "--log-level=debug"])

        expect(log.string).to include("Engine: crawler starts processing")
      end

      it "logs at the info level without --log-level" do
        described_class.start(["start", "cli.test"])

        expect(log.string).not_to include("Engine: crawler starts processing")
      end
    end
  end
end
