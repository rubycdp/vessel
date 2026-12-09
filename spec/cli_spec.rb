# frozen_string_literal: true

require "spec_helper"
require "support/server"
require "tmpdir"

module Vessel
  describe CLI do
    def cli(*args) = described_class.start(args.map(&:to_s))

    def in_tmpdir(&) = Dir.mktmpdir { |d| Dir.chdir(d, &) }

    def define_crawler(name, &)
      url = TestServer.instance.url("/pages/3")
      Class.new(Cargo) do
        domain name
        driver :mechanize
        start_urls url
        class_eval(&) if block_given?
      end
    end

    describe "#version" do
      it("prints the version") { expect { cli(:version) }.to output("#{Vessel::VERSION}\n").to_stdout }
    end

    describe "#new" do
      it("copies the project skeleton") { expect(files_of_new_project).to include("config/boot.rb", "Gemfile") }
      it("adds the folders for the crawlers") { expect(files_of_new_project).to include("crawlers", "lib/helpers") }

      def files_of_new_project
        in_tmpdir do
          silence_stdout { cli(:new, "demo") }
          Dir.chdir("demo") { Dir["**/*"] }
        end
      end
    end

    describe "#generate" do
      it("writes a crawler for the domain") { expect(generated_crawler).to include("ExampleCom < ApplicationCrawler") }
      it("starts the crawler at the domain") { expect(generated_crawler).to include('start_urls "https://example.com"') }

      def generated_crawler
        allow(Vessel).to receive(:boot)
        in_tmpdir do
          Dir.mkdir("crawlers")
          cli(:generate, "example.com")
          File.read("crawlers/example.com.rb")
        end
      end
    end

    describe "#list" do
      it("prints the names of the crawlers") { expect { list_with("a.test") }.to output(/^a\.test$/).to_stdout }

      def list_with(name)
        allow(Vessel).to receive(:boot)
        define_crawler(name)
        in_tmpdir { cli(:list) }
      end
    end

    describe "#settings" do
      it("prints the settings of the crawler") { expect { settings_of("s.test") }.to output(/Delay: 0/).to_stdout }
      it("prints the start urls") { expect { settings_of("s.test") }.to output(%r{/pages/3}).to_stdout }

      def settings_of(name)
        allow(Vessel).to receive(:boot)
        define_crawler(name)
        cli(:settings, name)
      end
    end

    describe "#parse" do
      it("calls the handler with the response") { expect { parse_page }.to output("Page 3 humor\n").to_stdout }

      def parse_page
        allow(Vessel).to receive(:boot)
        define_crawler("parse.test") do
          define_method(:parse_title) { puts "#{at_css('h1').text} #{data[:category]}" }
        end
        cli(:parse, "parse.test", TestServer.instance.url("/pages/3"), :parse_title, "--data=category:humor")
      end
    end

    describe "#start" do
      it("logs at the level from --log-level") { expect(log_of_start("--log-level=debug")).to include(debug_line) }
      it("logs at the info level without --log-level") { expect(log_of_start).not_to include(debug_line) }

      def log_of_start(*options)
        allow(Vessel).to receive(:boot)
        define_crawler("cli.test") { define_method(:parse) { nil } }
        capture_log { cli(:start, "cli.test", *options) }
      ensure
        ENV.delete("VESSEL_LOG_LEVEL")
      end

      def capture_log
        io = StringIO.new
        previous = Vessel.logger
        Vessel.logger = ::Logger.new(io, level: :info)
        yield
        io.string
      ensure
        Vessel.logger = previous
      end

      def debug_line
        "Engine: crawler starts processing"
      end
    end

    def silence_stdout
      previous = $stdout
      $stdout = StringIO.new
      yield
    ensure
      $stdout = previous
    end
  end
end
