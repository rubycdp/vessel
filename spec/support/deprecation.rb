# frozen_string_literal: true

module Deprecation
  def deprecation(name, replacement, line)
    path = caller_locations.find { |l| l.path.end_with?("_spec.rb") }.path
    message = "#{path}:#{line}: warning: Vessel: `#{name}` is deprecated " \
              "and will be removed in 1.0, use `#{replacement}` instead\n"
    /\A#{Regexp.escape(message)}\z/
  end

  def silence_stderr
    previous = $stderr
    $stderr = StringIO.new
    yield
  ensure
    $stderr = previous
  end
end
