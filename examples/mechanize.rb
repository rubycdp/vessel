# frozen_string_literal: true

require "json"
require "vessel"

class Authors < Vessel::Cargo
  domain "quotes.toscrape.com"
  start_urls "https://quotes.toscrape.com/"
  driver :mechanize
  headers "User-Agent" => "Vessel example"

  def parse
    css("div.quote").each do |quote|
      author = quote.at_css("a[href^='/author/']")
      yield request(url: author.attribute("href").to_s, handler: :parse_author)
    end

    next_page = at_css("li.next a")
    yield request(url: next_page.attribute("href").to_s) if next_page
  end

  def parse_author
    yield({
      name: at_css("h3.author-title").text.strip,
      born: at_css("span.author-born-date").text,
      location: at_css("span.author-born-location").text.delete_prefix("in ")
    })
  end
end

authors = []
Authors.run { |a| authors << a }
puts JSON.pretty_generate(authors.sort_by { |a| a[:name] })
