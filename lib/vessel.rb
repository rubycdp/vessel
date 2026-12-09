# frozen_string_literal: true

# A crawling framework that loads pages with a browser or plain HTTP and passes
# what it extracts through a middleware pipeline.
module Vessel
  # The base class of the errors Vessel raises.
  class Error < StandardError; end

  # Raised by a method a subclass has to implement.
  class NotImplementedError < Error; end

  # Raised when a driver isn't registered or its gem is missing.
  class DriverNotFoundError < Error; end

  class << self
    # @return [Loader] the loader of the project's crawlers
    attr_writer :loader

    # @return [Boolean] whether the selectors run against the html instead of the driver's page
    attr_writer :page_snapshot

    # Loads +config/boot.rb+ of the project in the current directory.
    #
    # @return [Boolean]
    def boot
      require File.expand_path("config/boot")
    end

    # @return [String] the project environment, +VESSEL_ENV+ or +dev+
    def env
      ENV.fetch("VESSEL_ENV", "dev")
    end

    # @return [Boolean] whether the selectors run against the html instead of the driver's page
    def page_snapshot
      !!@page_snapshot
    end

    # @return [Loader] the loader of the project's crawlers
    def loader
      @loader ||= Loader.new
    end

    # @return [::Logger] the logger Vessel logs to
    def logger
      Logger.instance
    end

    # Replaces the logger Vessel logs to.
    #
    # @param [::Logger] logger
    #
    # @return [void]
    def logger=(logger)
      Logger.instance = logger
    end
  end
end

require "concurrent-ruby"
require "vessel/cli"
require "vessel/engine"
require "vessel/middleware"
require "vessel/middleware_scheduler"
require "vessel/scheduler"
require "vessel/request"
require "vessel/response"
require "vessel/version"
require "vessel/cargo"
require "vessel/driver"
require "vessel/templator"
require "vessel/loader"
require "vessel/logger"
