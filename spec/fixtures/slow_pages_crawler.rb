# frozen_string_literal: true

require "vessel"

$stdout.sync = true

class SlowPagesCrawler < Vessel::Cargo
  driver :mechanize
  threads max: 1
  start_urls "#{ENV.fetch('TEST_SERVER_URL')}/pages/1"

  def parse
    yield request(url: "/slow/2"), request(url: "/slow/3") if url.path == "/pages/1"
    yield({ title: at_css("h1").text })
  end

  def before_start = puts("callback: before_start")
  def after(_stats) = puts("callback: after")
  def before_stop = puts("callback: before_stop")
end

handler = proc {}
trap("INT", handler)

SlowPagesCrawler.run { |i| puts "item: #{i[:title]}" }

puts "trap restored: #{trap('INT', 'DEFAULT').equal?(handler)}"
