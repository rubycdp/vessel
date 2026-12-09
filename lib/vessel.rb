# frozen_string_literal: true

module Vessel
  class Error < StandardError; end

  class NotImplementedError < Error; end

  class DriverNotFoundError < Error; end

  class << self
    attr_writer :loader, :page_snapshot

    def boot
      require File.expand_path("config/boot")
    end

    def env
      ENV.fetch("VESSEL_ENV", "dev")
    end

    def page_snapshot
      !!@page_snapshot
    end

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

    # Resolves the deprecated `Vessel::Crawler` to {Cargo} with a warning.
    #
    # @param [Symbol] name
    #
    # @return [Class] the constant
    def const_missing(name)
      return super unless name == :Crawler

      Util.deprecate("Vessel::Crawler", "Vessel::Cargo")
      Cargo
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
