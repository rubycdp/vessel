# frozen_string_literal: true

module Vessel
  # Generates a crawler file from the template.
  class Templator
    # The templates the crawlers are generated from.
    TEMPLATES = "templates/*.erb"

    # @param [String] domain
    #   The domain of the crawler, also its file name.
    # @param [Array<String>] options
    #   The options of the +generate+ command.
    def initialize(domain, options)
      @domain = domain
      @options = options
      @class_name = @domain.gsub("-", ".dash.").split(".").map(&:capitalize).join
    end

    # Writes +crawlers/DOMAIN.rb+.
    #
    # @return [void]
    def build
      abort "Template #{template_path} not found" unless File.file?(template_path)

      file = File.read(template_path)
      evaluated = ERB.new(file).result(binding)
      Logger.debug("Templator: creating file #{store_path}")
      File.write(store_path, evaluated)
    end

    private

    def template_path
      File.expand_path("templates/template.erb", __dir__)
    end

    def store_path
      "crawlers/#{@domain}.rb"
    end
  end
end
