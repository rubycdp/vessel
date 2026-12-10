# frozen_string_literal: true

require "json"
require "vessel"

class HockeyTeams < Vessel::Cargo
  domain "www.scrapethissite.com"
  start_urls "https://www.scrapethissite.com/pages/forms/?q=New+York"
  driver :mechanize

  def parse
    css("tr.team").each do |team|
      yield({
        name: team.at_css("td.name").text.strip,
        year: team.at_css("td.year").text.to_i,
        wins: team.at_css("td.wins").text.to_i,
        losses: team.at_css("td.losses").text.to_i
      })
    end

    next_page = at_css("a[aria-label='Next']")
    yield request(url: next_page.attribute("href").to_s) if next_page
  end
end

teams = []
HockeyTeams.run { |t| teams << t }
puts JSON.pretty_generate(teams.sort_by { |t| [t[:year], t[:name]] })
