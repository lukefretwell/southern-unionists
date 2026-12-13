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
#   /companies/<unit>/<letter>/ everyone in one company (and /companies/)
#   /ranks/<rank>/              everyone who held a rank (and /ranks/)
#   /occupations/<occupation>/  everyone with an occupation (and /occupations/)
#   /causes-of-death/<cause>/   everyone who died of a cause (and /causes-of-death/)
#
# It also puts the site's own events (_data/events.json) on the date pages,
# and builds site.data.timeline for the Events page: those events plus what
# happened to people, one entry per day and kind of event.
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
      self.data["hideLead"] = true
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
      featured = (site.data["events"] || []).map { |e| featured_row(e) }
      generate_places(site, rows)
      generate_dates(site, (rows + featured).sort_by { |r| [r["date"] || "9999", r["sort"]] })
      generate_groups(site, site.data["people_index"] || [])
      generate_causes(site, site.data["people_index"] || [])
      generate_surnames(site, site.data["people_index"] || [])
      site.data["timeline"] = timeline(rows, featured)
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

    # An event from _data/events.json as a date-page row. Its page is
    # /events/<slug>/, named the way jekyll-datapage-generator names it.
    def featured_row(event)
      slug = event["name"].to_s.sub("'", "-").downcase.gsub(/[^a-z0-9\s_-]+/, "").strip.gsub(/\s+/, "-")
      tags = event["tags"] || ["featured"]
      {
        "name" => event["name"],
        "href" => "/events/#{slug}/",
        "sort" => event["name"].to_s.downcase,
        "label" => tags.include?("battle") ? "Battle" : "Event",
        "type" => "featured",
        "date" => event["start"] && Time.at(event["start"] / 1000).utc.strftime("%Y-%m-%d"),
        "tags" => tags,
      }
    end

    # "Mustered in" => "mustered-in": a day page's section id for that kind.
    def kind_id(label)
      label.to_s.downcase.gsub(/[^a-z0-9]+/, "-").gsub(/\A-|-\z/, "")
    end

    # Which Events page filters an event kind belongs to.
    TIMELINE_TAGS = {
      "Enlisted" => "enlisted",
      "Mustered in" => "mustered-in",
      "Mustered out" => "mustered-out",
      "Died" => "deaths",
      "Killed in action" => "deaths",
    }.freeze

    TIMELINE_ICONS = {
      "Born" => "fa-baby", "Enlisted" => "fa-file-signature", "Mustered in" => "fa-flag",
      "Mustered out" => "fa-flag-checkered", "Died" => "fa-dove", "Killed in action" => "fa-burst",
      "Deserted" => "fa-person-running", "Captured" => "fa-handcuffs",
      "Wounded in action" => "fa-user-injured", "Buried" => "fa-monument",
    }.freeze

    # One entry per day and kind of event ("Enlisted: 14 people, Glendale,
    # Mississippi"), plus the site's own events, in date order. Each has
    # tags for the Events page filters; "all" is on every entry.
    def timeline(rows, featured)
      people = rows.select { |r| r["date"] }.group_by { |r| [r["date"], r["label"]] }.map do |(date, label), list|
        places = list.map { |r| r["place"] && r["place"]["label"] }.uniq
        place = places.size == 1 && places.first ? ", #{places.first}" : ""
        one = list.map { |r| r["url"] }.uniq.size == 1
        {
          "date" => date,
          "title" => one ? "#{label}: #{list.first['name']}#{place}" : "#{label}: #{list.size} people#{place}",
          "url" => one ? "/people/#{list.first['url']}/" : "/dates/#{date}/?event=#{kind_id(label)}##{kind_id(label)}",
          "icon" => TIMELINE_ICONS.fetch(label, "fa-circle"),
          "tags" => ["all", TIMELINE_TAGS[label]].compact,
        }
      end
      events = featured.select { |r| r["date"] }.map do |r|
        { "date" => r["date"], "title" => r["name"], "url" => r["href"],
          "icon" => r["tags"].include?("battle") ? "fa-explosion" : "fa-star", "tags" => ["all", *r["tags"]] }
      end
      (events + people).sort_by { |e| [e["date"], e["tags"].include?("featured") ? 0 : 1, e["title"]] }
    end

    # --- Surnames -------------------------------------------------------------

    # /surnames/<surname>/: everyone with that surname, then anyone whose
    # record also spells their surname that way ("Blalock [Blaylock]").
    def generate_surnames(site, people)
      labels = {}
      main = Hash.new { |h, k| h[k] = [] }
      also = Hash.new { |h, k| h[k] = [] }
      people.each do |p|
        next unless p["surname_slug"]

        labels[p["surname_slug"]] ||= p["surname"]
        main[p["surname_slug"]] << p
        (p["surname_variants"] || []).each do |v|
          labels[v["slug"]] ||= v["label"]
          also[v["slug"]] << p
        end
      end
      labels.each do |slug, label|
        add(site, "surnames/#{slug}", { "title" => label, "isSurname" => true,
                                        "people" => main[slug], "also_people" => also[slug] })
      end
      groups = labels.keys.group_by { |s| labels[s][0].upcase }.sort.map do |letter, slugs|
        { "label" => letter,
          "items" => slugs.sort_by { |s| labels[s] }.map { |s| { "label" => labels[s], "url" => "/surnames/#{s}/", "count" => main[s].size + also[s].size } } }
      end
      add(site, "surnames", { "title" => "Surnames", "isSurnameIndex" => true, "groups" => groups })
    end

    # --- Causes of death -------------------------------------------------------

    def generate_causes(site, people)
      groups = Hash.new { |h, k| h[k] = [] }
      people.each { |p| (p["causes"] || []).each { |c| groups[c] << p } }
      groups.each do |cause, list|
        jsonld = cause["schema"] && JSON.generate({ "@context" => "https://schema.org", "@type" => cause["schema"], "name" => cause["label"] })
        add(site, "causes-of-death/#{cause['slug']}", { "title" => cause["label"], "isCause" => true, "people" => list, "jsonld" => jsonld })
      end
      add(site, "causes-of-death", { "title" => "Causes of death", "isCauseIndex" => true,
                                     "children" => groups.sort_by { |c, l| [-l.size, c["label"]] }.map { |c, l| { "label" => c["label"], "url" => "/causes-of-death/#{c['slug']}/", "count" => l.size } } })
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
          "sections" => list.group_by { |r| r["label"] }.map { |label, rows| { "label" => label, "id" => kind_id(label), "rows" => rows } },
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

    # --- Companies, ranks and occupations -------------------------------------

    def generate_groups(site, people)
      # Same rules as the slugify filter in filters.rb, which the templates use
      # to build these links.
      slug = ->(text) { text.to_s.downcase.strip.gsub(/[^\w\s-]/, "").gsub(/[\s_-]+/, "-").gsub(/\A-+|-+\z/, "") }

      companies = people.select { |p| p["unit"] && p["company"] }.group_by { |p| [p["unit"], p["company"]] }
      companies.each do |(unit, company), list|
        unit_name = list.first["unit_name"]
        add(site, "companies/#{unit}/#{slug.call(company)}", {
          "title" => "Company #{company}",
          "isCompany" => true,
          "people" => list,
          "parents" => [{ "label" => unit_name, "url" => "/units/#{unit}/" }],
        })
      end
      company_groups = companies.keys.group_by(&:first).sort.map do |unit, keys|
        unit_name = companies[keys.first].first["unit_name"]
        { "label" => unit_name, "url" => "/units/#{unit}/",
          "items" => keys.sort_by(&:last).map { |(_, c)| { "label" => "Company #{c}", "url" => "/companies/#{unit}/#{slug.call(c)}/", "count" => companies[[unit, c]].size } } }
      end
      add(site, "companies", { "title" => "Companies", "isCompanyIndex" => true, "groups" => company_groups })

      ranks = Hash.new { |h, k| h[k] = [] }
      people.each { |p| [p["rank_in"], p["rank_out"]].compact.uniq.each { |r| ranks[r] << p } }
      ranks.each do |rank, list|
        add(site, "ranks/#{slug.call(rank)}", { "title" => rank, "isRank" => true, "people" => list })
      end
      add(site, "ranks", { "title" => "Ranks", "isRankIndex" => true,
                           "children" => ranks.sort_by { |r, l| [-l.size, r] }.map { |r, l| { "label" => r, "url" => "/ranks/#{slug.call(r)}/", "count" => l.size } } })

      jobs = people.select { |p| p["occupation"] }.group_by { |p| p["occupation"] }
      jobs.each do |job, list|
        add(site, "occupations/#{slug.call(job)}", { "title" => job, "isOccupation" => true, "people" => list })
      end
      add(site, "occupations", { "title" => "Occupations", "isOccupationIndex" => true,
                                 "children" => jobs.sort_by { |j, l| [-l.size, j] }.map { |j, l| { "label" => j, "url" => "/occupations/#{slug.call(j)}/", "count" => l.size } } })
    end
  end
end
