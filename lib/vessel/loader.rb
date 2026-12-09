# frozen_string_literal: true

module Vessel
  # Loads the crawlers of a project and finds them by name.
  class Loader
    # @return [Hash{String => Class<Cargo>}] the crawlers by name
    attr_reader :crawlers

    def initialize
      @crawlers = {}
    end

    # @return [Class<Templator>] the class that generates crawlers
    def templator
      Templator
    end

    # Requires every file in +crawlers/+.
    #
    # @return [void]
    def load_crawlers
      Dir["crawlers/**/*.rb"].each { |file| require(file) }
    end

    # Requires +crawlers/NAME.rb+ when it exists.
    #
    # @param [String] name
    #
    # @return [Boolean, nil]
    def load_crawler(name)
      path = File.expand_path("crawlers/#{name}.rb")
      require(path) if File.exist?(path)
    end

    # @param [String] name
    # @param [Class<Cargo>] klass
    #
    # @return [Hash{String => Class<Cargo>}] the crawlers by name
    def register(name, klass)
      @crawlers.merge!(name => klass)
    end

    # @param [String] name
    #
    # @return [Class<Cargo>, nil] the crawler with the name
    def find_crawler(name)
      @crawlers[name]
    end

    # @return [Array<String>] the names of the crawlers, sorted
    def list_crawlers
      @crawlers.keys.sort
    end
  end
end
