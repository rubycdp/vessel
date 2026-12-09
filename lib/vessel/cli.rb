# frozen_string_literal: true

require "fileutils"
require "pp"
require "thor"

module Vessel
  # The +vessel+ command.
  class CLI < Thor
    desc "version", "Print version."
    # @return [void]
    def version
      puts Vessel::VERSION
    end

    desc "list", "List all available crawlers of current project."
    # @return [void]
    def list
      Vessel.boot
      Vessel.loader.load_crawlers
      puts Vessel.loader.list_crawlers
    end

    desc "settings NAME", "Get the settings for given name."
    # @param [String] name
    #
    # @return [void]
    def settings(name)
      crawler = find_crawler(name)
      settings = crawler.settings
      puts "Delay: #{settings[:delay]}"
      puts "Allow cookies: #{settings[:allow_cookies]}"
      puts "Cookies: #{settings[:cookies]}"
      puts "Middleware: #{settings[:middleware]}"
      puts "Start urls:\n"
      PP.pp(settings[:start_urls])
    end

    desc "start NAME", "Start crawling given name."
    method_option :log_level, type: :string, desc: "Log at debug, info, warn or error, overrides VESSEL_LOG_LEVEL."
    # @param [String] name
    #
    # @return [void]
    def start(name)
      crawler = find_crawler(name)
      engine = Engine.new(crawler)
      engine.run
    end

    desc "parse NAME URL CALLBACK --data=key:value", "Parse given url and call a callback with response."
    method_option :data, type: :hash, default: {}, required: false
    method_option :log_level, type: :string, desc: "Log at debug, info, warn or error, overrides VESSEL_LOG_LEVEL."
    # @param [String] name
    # @param [String] url
    # @param [String] callback
    #
    # @return [void]
    def parse(name, url, callback)
      crawler = find_crawler(name)
      engine = Engine.new(crawler)
      data = options[:data].transform_keys(&:to_sym)
      engine.parse(url, callback, data)
    end

    desc "new NAME", "Generate new project."
    # @param [String] name
    #
    # @return [void]
    def new(name)
      templates = File.expand_path("skeleton", __dir__)
      FileUtils.cp_r(templates, "./#{name}")
      puts "Project #{name} generated"
    end

    desc "generate NAME OPTIONS", "Generate crawler skeleton with given name and parameters."
    # @param [String] name
    # @param [Array<String>] options
    #
    # @return [void]
    def generate(name, *options)
      require "erb"
      Vessel.boot
      templator = Vessel.loader.templator
      templator.new(name, options).build
    end

    private

    def find_crawler(name)
      ENV["VESSEL_LOG_LEVEL"] = options[:log_level] if options[:log_level]
      Vessel.boot
      Vessel.loader.load_crawler(name)
      crawler = Vessel.loader.find_crawler(name)
      abort "Crawler not found" unless crawler
      crawler
    end
  end
end
