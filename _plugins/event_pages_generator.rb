require "date"
require "json"

# Builds a page for every place and every date that appears in someone's
# record, each listing what happened there or then:
#
#   /places/                    every place, grouped by state
#   /places/<slug>/             one town, county, state or country
#   /dates/                     every year and month
#   /dates/<yyyy>/              one year
#   /dates/<yyyy-mm>/           one month
#   /dates/<yyyy-mm-dd>/        one day
#
# Reads site.data.people_events, which _plugins/roster_pages_generator.rb
# builds (it runs first, at a higher priority).
module Jekyll
  class EventIndexPage < Page
    def initialize(site, dir, data)
      @site = site
      @base = site.source
      @dir = dir
      @name = "index.html"

      process(@name)
      layout = site.layouts["event-index"]
      base_path = layout.path.dup
      base_path.slice!(layout.name)
      read_yaml(base_path, layout.name)
      self.data.merge!(data)
    end
  end

  class EventPagesGenerator < Generator
    safe true
    priority :normal

    MONTHS = Date::MONTHNAMES

    def generate(site)
      events = site.data["people_events"]
      return unless events && site.layouts.key?("event-index")

      rows = events.map { |e| row(e) }.sort_by { |r| [r["date"] || "9999", r["sort"]] }
      generate_places(site, rows)
      generate_dates(site, rows)
    end

    private

    def row(event)
      place = event["place"]
      {
        "name" => event["name"],
        "url" => event["url"],
        "sort" => event["name"].to_s.downcase,
        "label" => event["label"],
        "type" => event["type"],
        "date" => event["date"],
        "note" => event["note"],
        "place" => place,
        "place_slug" => place && place["slug"],
        "region_slug" => place && (place["region_slug"] || place["country_slug"]),
      }
    end

    def add(site, dir, data)
      site.pages << EventIndexPage.new(site, dir, data)
    end

    # --- Places --------------------------------------------------------------

    def generate_places(site, rows)
      places = {}
      rows.each do |r|
        next unless (place = r["place"])

        places[place["slug"]] ||= place
        if place["region"]
          places[place["region_slug"]] ||= Gazetteer.region_place(place["region"])
        elsif place["country_slug"]
          places[place["country_slug"]] ||= Gazetteer.country_place(place["country"])
        end
      end

      direct = rows.group_by { |r| r["place_slug"] }
      within = rows.group_by { |r| r["region_slug"] }

      places.each_value do |place|
        slug = place["slug"]
        list = (direct[slug] || []) + (within[slug] || [])
        list = list.uniq.sort_by { |r| [r["date"] || "9999", r["sort"]] }
        children = places.values.select { |p| (p["region_slug"] || p["country_slug"]) == slug && p["slug"] != slug }
                         .map { |p| { "label" => p["name"], "url" => "/places/#{p['slug']}/", "count" => (direct[p["slug"]] || []).size } }
                         .sort_by { |c| c["label"] }
        parent = place["region_slug"] || place["country_slug"]
        data = {
          "title" => place["label"],
          "metaDescription" => "People and events of the Southern Union in #{place['label']}.",
          "isPlace" => true,
          "place" => place,
          "place_jsonld" => place_jsonld(place),
          "events" => list,
          "children" => children,
          "children_heading" => place["type"] == "state" ? "Counties and towns" : "Places",
        }
        if parent && places[parent]
          data["parents"] = [{ "label" => places[parent]["label"], "url" => "/places/#{parent}/" }]
        end
        data["inferred_note"] = true if place["inferred"]
        add(site, "places/#{slug}", data)
      end

      # Index: states and countries first, each with its places.
      tops = places.values.select { |p| %w[state country].include?(p["type"]) }.sort_by { |p| p["name"] }
      groups = tops.map do |top|
        kids = places.values.select { |p| (p["region_slug"] || p["country_slug"]) == top["slug"] && p["slug"] != top["slug"] }
        { "label" => top["name"], "url" => "/places/#{top['slug']}/",
          "count" => (direct[top["slug"]] || []).size + (within[top["slug"]] || []).size,
          "items" => kids.sort_by { |p| p["name"] }.map { |p| { "label" => p["name"], "url" => "/places/#{p['slug']}/", "count" => (direct[p["slug"]] || []).size } } }
      end
      loose = places.values.select { |p| p["type"] != "state" && p["type"] != "country" && !p["region_slug"] && !p["country_slug"] }
      unless loose.empty?
        groups << { "label" => "State not known", "items" => loose.sort_by { |p| p["name"] }.map { |p| { "label" => p["name"], "url" => "/places/#{p['slug']}/", "count" => (direct[p["slug"]] || []).size } } }
      end
      add(site, "places", {
        "title" => "Places",
        "metaDescription" => "Every place named in the people's records, with what happened there.",
        "isPlaceIndex" => true,
        "groups" => groups,
      })
    end

    def place_jsonld(place)
      data = Gazetteer.schema(place)
      return nil unless data

      JSON.generate({ "@context" => "https://schema.org" }.merge(data))
    end

    # --- Dates ---------------------------------------------------------------

    def label_day(iso)
      d = Date.iso8601(iso)
      "#{MONTHS[d.month]} #{d.day}, #{d.year}"
    end

    def label_month(ym)
      y, m = ym.split("-").map(&:to_i)
      "#{MONTHS[m]} #{y}"
    end

    def generate_dates(site, rows)
      dated = rows.select { |r| r["date"] }
      by_day = dated.group_by { |r| r["date"] }
      # Lets date-link.html link a bare date only when its page exists.
      site.data["event_dates"] = by_day.keys.each_with_object({}) { |day, h| h[day] = true }
      by_month = dated.group_by { |r| r["date"][0, 7] }
      by_year = dated.group_by { |r| r["date"][0, 4] }

      by_day.each do |day, list|
        month = day[0, 7]
        add(site, "dates/#{day}", {
          "title" => label_day(day),
          "metaDescription" => "What happened on #{label_day(day)}.",
          "isDate" => true,
          "date_iso" => day,
          "events" => list,
          "parents" => [{ "label" => label_month(month), "url" => "/dates/#{month}/" },
                        { "label" => day[0, 4], "url" => "/dates/#{day[0, 4]}/" }],
        })
      end

      by_month.each do |month, list|
        days = list.map { |r| r["date"] }.uniq.sort.map do |day|
          { "label" => label_day(day), "url" => "/dates/#{day}/", "count" => by_day[day].size }
        end
        add(site, "dates/#{month}", {
          "title" => label_month(month),
          "metaDescription" => "What happened in #{label_month(month)}.",
          "isDate" => true,
          "date_iso" => month,
          "events" => list,
          "children" => days,
          "children_heading" => "Days",
          "parents" => [{ "label" => month[0, 4], "url" => "/dates/#{month[0, 4]}/" }],
        })
      end

      years = by_year.keys.sort.map do |year|
        months = by_month.keys.select { |m| m.start_with?(year) }.sort.map do |m|
          { "label" => MONTHS[m[5, 2].to_i], "url" => "/dates/#{m}/", "count" => by_month[m].size }
        end
        add(site, "dates/#{year}", {
          "title" => year,
          "metaDescription" => "What happened in #{year}.",
          "isDate" => true,
          "date_iso" => year,
          "children" => months,
          "children_heading" => "Months",
          "events" => by_year[year],
        })
        { "label" => year, "url" => "/dates/#{year}/", "count" => by_year[year].size, "items" => months }
      end

      add(site, "dates", {
        "title" => "Dates",
        "metaDescription" => "Every date in the people's records, with what happened then.",
        "isDateIndex" => true,
        "groups" => years,
      })
    end
  end
end
