# frozen_string_literal: true

require "vessel"

class JavaScriptQuotes < Vessel::Cargo
  domain "quotes.toscrape.com"
  start_urls "https://quotes.toscrape.com/js/"

  def parse
    css("div.quote").each { |q| yield({ text: q.at_css("span.text").text }) }

    next_page = at_css("li.next a")
    yield request(url: next_page.attribute("href").to_s) if next_page
  end
end

%i[ferrum mechanize].each do |driver|
  quotes = []
  JavaScriptQuotes.run(driver_name: driver) { |q| quotes << q }
  puts "#{driver}: #{quotes.size} quotes"
end
