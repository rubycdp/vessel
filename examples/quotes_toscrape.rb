# frozen_string_literal: true

require "json"
require "vessel"

class HumorQuotes < Vessel::Cargo
  domain "quotes.toscrape.com"
  start_urls "https://quotes.toscrape.com/tag/humor/"

  def parse
    css("div.quote").each do |quote|
      yield({ author: quote.at_css("small.author").text, text: quote.at_css("span.text").text })
    end

    next_page = at_css("li.next a")
    yield request(url: next_page.attribute("href").to_s) if next_page
  end
end

quotes = []
HumorQuotes.run { |q| quotes << q }
puts JSON.pretty_generate(quotes)
