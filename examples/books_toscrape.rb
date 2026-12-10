# frozen_string_literal: true

require "json"
require "vessel"

class TravelBooks < Vessel::Cargo
  RATINGS = %w[One Two Three Four Five].freeze

  domain "books.toscrape.com"
  start_urls "https://books.toscrape.com/catalogue/category/books/travel_2/index.html"
  driver :mechanize

  def parse
    css("article.product_pod").each do |book|
      rating = RATINGS.index(book.at_css("p.star-rating").attribute("class").to_s.split.last) + 1
      link = book.at_css("h3 a").attribute("href").to_s
      yield request(url: link, handler: :parse_book, data: { rating: rating })
    end

    next_page = at_css("li.next a")
    yield request(url: next_page.attribute("href").to_s) if next_page
  end

  def parse_book
    yield({
      title: at_css("div.product_main h1").text,
      price: at_css("div.product_main p.price_color").text,
      in_stock: at_css("div.product_main p.availability").text.strip,
      upc: at_xpath("//th[text()='UPC']/following-sibling::td").text,
      rating: data[:rating]
    })
  end
end

books = []
TravelBooks.run { |b| books << b }
puts JSON.pretty_generate(books.sort_by { |b| b[:title] })
