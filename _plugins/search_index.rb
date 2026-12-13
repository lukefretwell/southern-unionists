# Builds /search-index.json, the list the site search reads (see
# SEARCH-PLAN.md): one short entry per page people would want to open.
#
#   { "k": "person", "n": "Phillip A. Sternberg", "h": "/people/phillip-a-sternberg/",
#     "a": ["Stemberg", "Stemburg"], "w": "Captain, Company B, 1st Alabama Cavalry Regiment, killed 1863" }
#
# k is the kind, n the name, h the address (without the site's baseurl, which
# is in "base"), a other names, w what it is, d a line of text. Keys with no
# value are left out, to keep the file small. "kinds" gives the kinds their
# order and group headings.
#
# Runs last, after every page generator, and reads the pages they made.
require "json"

module Jekyll
  class SearchIndexGenerator < Generator
    safe true
    priority :lowest

    KINDS = [
      %w[person People], %w[unit Units], %w[event Events], %w[place Places],
      %w[surname Surnames], %w[photo Photos], %w[book Books],
      %w[term Glossary], %w[page Pages]
    ].freeze

    # Index pages worth finding by name; the pages they list are found
    # one by one, or (dates, ranks and so on) through the people.
    INDEX_FLAGS = %w[isPlaceIndex isSurnameIndex isDateIndex isRankIndex isCompanyIndex
                     isOccupationIndex isCauseIndex].freeze

    SKIP_URLS = ["/", "/404.html", "/search/", "/search-index.json"].freeze

    def generate(site)
      written = site.collections["pages"]&.docs || []
      entries = (site.pages + written).filter_map { |page| entry(page) }
      order = KINDS.map(&:first)
      entries.sort_by! { |e| [order.index(e["k"]), e["n"].downcase] }
      data = {
        "schemaVersion" => "1.0.0",
        "app" => site.config["title"],
        "base" => site.config["baseurl"].to_s,
        "kinds" => KINDS.map { |id, name| { "id" => id, "name" => name } },
        "entries" => entries,
      }
      file = PageWithoutAFile.new(site, site.source, "", "search-index.json")
      file.content = JSON.generate(data)
      file.data["layout"] = nil
      file.data["sitemap"] = false
      file.data["render_with_liquid"] = false
      site.pages << file
    end

    private

    def entry(page)
      d = page.data
      url = page.url
      return nil if SKIP_URLS.include?(url) || page.output_ext != ".html"
      return nil if d["isResearch"] || d["title"].to_s.strip.empty?

      kind, what, text, other, name = classify(page)
      return nil unless kind

      out = { "k" => kind, "n" => (name || d["title"]).to_s.strip, "h" => url }
      other = Array(other).map(&:to_s).map(&:strip).reject(&:empty?).uniq
      out["a"] = other if other.any?
      out["w"] = what if what && !what.empty?
      out["d"] = text if text && !text.empty?
      out
    end

    # [kind, what it is, a line of text, other names, name if not the
    # title] for a page, or nil for pages search leaves out.
    def classify(page)
      d = page.data
      if d["isPeople"] || d["person_jsonld"]
        f = d["facts"] || {}
        ["person", person_line(f), nil, (f.dig("name", "variants") || []).map { |v| v["label"] }]
      elsif d["isPlace"]
        place = d["place"] || {}
        ["place", place_line(place), nil, Gazetteer.spellings[place["slug"]]]
      elsif d["isSurname"]
        count = Array(d["people"]).size + Array(d["also_people"]).size
        ["surname", count == 1 ? "1 person" : "#{count} people", nil, nil]
      elsif d["isPhoto"]
        # A photo's title is its caption; its name is short.
        record = d["title"].to_s.end_with?("service record")
        ["photo", record ? "Service record" : "Photo", nil, nil, d["name"]]
      elsif d["isGlossary"]
        ["term", "Glossary term", d["metaDescription"], nil]
      elsif page.url.start_with?("/units/") && d["jsonld"]
        ["unit", unit_line(d), nil, nil]
      elsif page.url.start_with?("/events/") && d["jsonld"]
        ["event", event_line(d), nil, nil]
      elsif page.url.start_with?("/books/") && d["jsonld"]
        ["book", d["author"] ? "Book by #{d['author']}" : "Book", nil, nil]
      elsif INDEX_FLAGS.any? { |flag| d[flag] } || written_page?(page)
        ["page", "Page", d["metaDescription"] || d["lead"], nil]
      end
    end

    # The site's own pages (About, People, Stats...) in the _pages
    # collection, not generated ones.
    def written_page?(page)
      page.is_a?(Document) && page.collection.label == "pages"
    end

    # "Captain, Company B, 1st Alabama Cavalry Regiment, 1840–1863"
    def person_line(f)
      year = ->(fact) { fact && fact.dig("date", "valid") ? fact["date"]["iso"][0, 4] : nil }
      born = year.call(f["birth"])
      died = year.call(f["death"]) ||
             year.call(Array(f["events"]).find { |e| %w[killed_in_action died death].include?(e["type"]) })
      years = if born && died then "#{born}–#{died}"
              elsif born then "born #{born}"
              elsif died then "died #{died}"
              end
      rank = f["rank_out"] || f["rank_in"]
      company = f["company"] && "Company #{f['company']}"
      [rank, company, f["unit_name"], years].compact.map(&:to_s).reject(&:empty?).join(", ")
    end

    def place_line(place)
      case place["type"]
      when "county" then place["name"].to_s.end_with?("District") ? "District" : "County"
      when "state" then "State"
      when "country" then "Country"
      else "Place"
      end
    end

    def unit_line(d)
      from = d["founded"].to_s[0, 4]
      to = d["dissolved"].to_s[0, 4]
      years = from.empty? ? nil : [from, to].reject(&:empty?).join("–")
      ["Union regiment", years].compact.join(", ")
    end

    def event_line(d)
      type = Array(d["tags"]).include?("battle") ? "Battle" : "Event"
      return type unless d["start"].is_a?(Numeric)

      date = Time.at(d["start"] / 1000).utc
      "#{type}, #{date.strftime('%B')} #{date.year}"
    end
  end
end
