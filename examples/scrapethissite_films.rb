# frozen_string_literal: true

require "json"
require "vessel"

class OscarFilms < Vessel::Cargo
  domain "www.scrapethissite.com"
  start_urls((2010..2015).map { |y| "https://www.scrapethissite.com/pages/ajax-javascript/##{y}" })

  def parse
    wait_for("tr.film")

    response.body.css("tr.film").each do |film|
      yield({
        year: url.fragment.to_i,
        title: film.at_css("td.film-title").text.strip,
        nominations: film.at_css("td.film-nominations").text.to_i,
        awards: film.at_css("td.film-awards").text.to_i,
        best_picture: !film.at_css("td.film-best-picture i").nil?
      })
    end
  end

  private

  def wait_for(selector, timeout: 10)
    deadline = Time.now + timeout
    sleep(0.2) while at_css(selector).nil? && Time.now < deadline
  end
end

films = []
OscarFilms.run { |f| films << f }
puts JSON.pretty_generate(films.sort_by { |f| [f[:year], -f[:awards]] })
