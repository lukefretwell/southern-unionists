require "json"

# Adds what the article layout needs to the unit and event records
# (_data/units.json, _data/events.json) before jekyll-datapage-generator
# turns them into pages: the lead sentence, the breadcrumb, schema.org
# JSON-LD, and for events with a position, a one-pin map for the infobox.
module Jekyll
  class UnitEventDataGenerator < Generator
    safe true
    priority :high

    def generate(site)
      base = site.config["baseurl"].to_s
      home = site.config["url"].to_s + base
      units = site.data["units"] || []
      unit_names = units.to_h { |u| [u["url"], u["name"]] }

      units.each do |u|
        u["lead"] ||= u["metaDescription"]
        u["crumb_label"] = "Units"
        u["crumb_href"] = "#{base}/units/"
        u["jsonld"] = JSON.generate(unit_jsonld(u, home))
      end

      (site.data["events"] || []).each do |e|
        e["lead"] ||= e["metaDescription"]
        e["crumb_label"] = "Events"
        e["crumb_href"] = "#{base}/events/"
        e["start_iso"] = iso(e["start"])
        e["end_iso"] = iso(e["end"])
        e["unit_links"] = (e["units"] || []).map { |slug| { "label" => unit_names[slug] || slug, "url" => "/units/#{slug}/" } }
        e["jsonld"] = JSON.generate(event_jsonld(e, unit_names, home))
        next unless e["latitude"] && e["longitude"]

        e["map_json"] = JSON.generate({
          "center" => [e["latitude"], e["longitude"]], "zoom" => 7,
          "icons" => { "event" => { "html" => "fa-solid #{e['battle'] ? 'fa-burst' : 'fa-star'}", "size" => [32, 32], "anchor" => [16, 16], "popupAnchor" => [0, -14] } },
          "markers" => [{ "lat" => e["latitude"], "lng" => e["longitude"], "icon" => "event", "title" => e["name"] }],
        })
      end
    end

    private

    # Event times are milliseconds since 1970, at midnight UTC.
    def iso(ms)
      ms = ms.to_i if ms.is_a?(String) && ms.match?(/\A-?\d+\z/)
      ms.is_a?(Numeric) ? Time.at(ms / 1000).utc.strftime("%Y-%m-%d") : nil
    end

    # A regiment as a schema.org Organization: schema.org has no military
    # unit type, so additionalType names Wikidata's "military unit".
    def unit_jsonld(u, home)
      out = {
        "@context" => "https://schema.org",
        "@type" => "Organization",
        "additionalType" => "https://www.wikidata.org/wiki/Q176799",
        "name" => u["name"],
        "description" => u["metaDescription"],
        "url" => "#{home}/units/#{u['url']}/",
        "parentOrganization" => { "@type" => "Organization", "name" => "Union Army" },
      }
      out["foundingDate"] = u["founded"] if u["founded"]
      out["dissolutionDate"] = u["dissolved"] if u["dissolved"]
      links = (u["sources"] || []).map { |s| s["link"] }.select { |l| l.to_s.start_with?("https://") }
      out["sameAs"] = links unless links.empty?
      out
    end

    def event_jsonld(e, unit_names, home)
      out = {
        "@context" => "https://schema.org",
        "@type" => "Event",
        "name" => e["name"],
        "description" => e["metaDescription"],
        "startDate" => e["start_iso"],
        "endDate" => e["end_iso"],
        "url" => "#{home}/events/#{Utils.slugify(e['name'].sub("'", '-'))}/",
        "eventStatus" => "https://schema.org/EventScheduled",
      }.compact
      if e["latitude"] && e["longitude"]
        out["location"] = { "@type" => "Place", "name" => e["name"],
                            "geo" => { "@type" => "GeoCoordinates", "latitude" => e["latitude"], "longitude" => e["longitude"] } }
      end
      performers = (e["units"] || []).map { |slug| { "@type" => "Organization", "name" => unit_names[slug] || slug, "url" => "#{home}/units/#{slug}/" } }
      out["performer"] = performers unless performers.empty?
      links = (e["sources"] || []).map { |s| s["link"] }.select { |l| l.to_s.start_with?("https://") }
      out["sameAs"] = links unless links.empty?
      out
    end
  end
end
