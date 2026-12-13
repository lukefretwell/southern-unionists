# Turns place text from the roster and people.json into schema.org-style
# places, so every place can link to a page of what happened there.
#
#   Gazetteer.parse("Morgan Co., Ala")  => Morgan County, Alabama (county)
#   Gazetteer.parse("Rome, Ga., disability")
#                                       => Rome, Georgia, note "disability"
#   Gazetteer.parse("Corinth")          => Corinth, Mississippi, with the
#                                          state marked as inferred
#
# A place is a hash: name, label, slug, type (locality, county, state,
# country), region and region_slug (the state), country, inferred. Text that
# is not a place ("WIA", "disability") comes back as a note with no place.
module Jekyll
  module Gazetteer
    STATES = {
      "Alabama" => %w[ala al alabama],
      "Arkansas" => %w[ark ar arkansas],
      "District of Columbia" => ["d.c", "dc", "d. c"],
      "Georgia" => %w[ga georgia gave gaz],
      "Illinois" => %w[ill il illinois],
      "Indiana" => %w[ind in indiana],
      "Iowa" => %w[ia iowa],
      "Kentucky" => %w[ky kentucky],
      "Louisiana" => %w[la louisiana],
      "Maryland" => %w[md maryland],
      "Michigan" => %w[mich mi michigan],
      "Mississippi" => %w[miss ms mississippi],
      "Missouri" => %w[mo missouri],
      "New York" => ["n. y", "n.y", "ny", "new york"],
      "North Carolina" => ["n. c", "n.c", "nc", "north carolina"],
      "Ohio" => %w[ohio oh],
      "Pennsylvania" => %w[pa pennsylvania],
      "South Carolina" => ["s. c", "s.c", "sc", "8. c", "8s. c", "south carolina"],
      "Tennessee" => %w[tenn tn tennessee enn tevin teéenn],
      "Texas" => %w[tex tx texas],
      "Virginia" => %w[va virginia],
    }.freeze

    COUNTRIES = {
      "England" => %w[eng england],
      "France" => %w[france],
      "Germany" => %w[germany],
      "Ireland" => %w[ireland],
      "Norway" => %w[norway],
    }.freeze

    STATE_LOOKUP = STATES.each_with_object({}) { |(name, keys), h| keys.each { |k| h[k] = name } }.freeze
    COUNTRY_LOOKUP = COUNTRIES.each_with_object({}) { |(name, keys), h| keys.each { |k| h[k] = name } }.freeze

    # Places the roster names without a state. The regiment's camps and
    # muster points are well known, so the state is filled in and marked as
    # inferred.
    KNOWN = {
      "Andersonville" => "Georgia",
      "Atlanta" => "Georgia",
      "Blountsville" => "Alabama",
      "Camp Chase" => "Ohio",
      "Camp Davies" => "Mississippi",
      "Chattanooga" => "Tennessee",
      "Chewalla" => "Tennessee",
      "Corinth" => "Mississippi",
      "Decatur" => "Alabama",
      "Glendale" => "Mississippi",
      "Huntsville" => "Alabama",
      "Iuka" => "Mississippi",
      "Larkinsville" => "Alabama",
      "Memphis" => "Tennessee",
      "Monroe's Crossroads" => "North Carolina",
      "Mooresville" => "Alabama",
      "Nashville" => "Tennessee",
      "Pulaski" => "Tennessee",
      "Rome" => "Georgia",
      "Savannah" => "Georgia",
      "St. Louis" => "Missouri",
      "Stevenson" => "Alabama",
    }.freeze

    # Scanning errors and old spellings, fixed before matching.
    FIXES = {
      "Abbeyville" => "Abbeville",
      "Barriwell" => "Barnwell",
      "Boliver" => "Bolivar",
      "Bridge if Port" => "Bridgeport",
      "Cape Vinson" => "Cape Vincent",
      "Carmth" => "Corinth",
      "Cave Springs" => "Cave Spring",
      "Daffin" => "Dauphin",
      "Davies Island" => "Davids Island",
      "Durham Station" => "Durham",
      "Durham’s Station" => "Durham",
      "Durham's Station" => "Durham",
      "Faison St" => "Faison",
      "Faison’s Station" => "Faison",
      "Faison's Station" => "Faison",
      "Fintress" => "Fentress",
      "Gilsmore" => "Gilmer",
      "Kenesaw Mt" => "Kennesaw Mountain",
      "Kensaw" => "Kershaw",
      "Madison Station" => "Madison",
      "Melogorde" => "Matagorda",
      "Merriweather" => "Meriwether",
      "Merriwether" => "Meriwether",
      "Miscoga" => "Muscogee",
      "Monroe Crossroads" => "Monroe's Crossroads",
      "Oldom" => "Oldham",
      "Paudon" => "Paulding",
      "Rheo" => "Rhea",
      "Roawn" => "Rowan",
      "Rockinham" => "Rockingham",
      "Troope" => "Troup",
      "Willet’s Point" => "Willets Point",
      "Willet's Point" => "Willets Point",
      "Yancy" => "Yancey",
      "Buncom" => "Buncombe",
      "Buncum" => "Buncombe",
      "Chatooga" => "Chattooga",
      "Che___walla" => "Chewalla",
      "Cornith" => "Corinth",
      "Cowetta" => "Coweta",
      "Forsythe" => "Forsyth",
      "Harden" => "Hardin",
      "Hardiman" => "Hardeman",
      "Hunatsville" => "Huntsville",
      "Huntsvlle" => "Huntsville",
      "LaGrange" => "La Grange",
      "Lampkin" => "Lumpkin",
      "Lumkin" => "Lumpkin",
      "McNary" => "McNairy",
      "Mhmphis" => "Memphis",
      "Monroe’s Cr. Rds" => "Monroe's Crossroads",
      "Monroe's Cr. Rds" => "Monroe's Crossroads",
      "Pauldin" => "Paulding",
      "Pocohontas" => "Pocahontas",
      "Pulaspi" => "Pulaski",
      "Sulfur Springs" => "Sulphur Springs",
      "Vincent’s Cr. Rds" => "Vincent's Crossroads",
      "Vincent's Cr. Rds" => "Vincent's Crossroads",
      "Vincent’s Cross Roads" => "Vincent's Crossroads",
      "Vincent's Cross Roads" => "Vincent's Crossroads",
      "Surrey" => "Surry",
      "ashville" => "Nashville",
      "ome" => "Rome",
      "orinth" => "Corinth",
      "untsville" => "Huntsville",
      "piendale" => "Glendale",
    }.freeze

    # Misspellings that only hold in one state: "Lawrence" is Laurens in
    # South Carolina and Georgia, but a real county in Alabama and Tennessee.
    STATE_FIXES = {
      "Georgia" => { "Clark" => "Clarke", "Gilmore" => "Gilmer", "Green" => "Greene", "Huston" => "Houston",
                     "Kinston" => "Kingston", "La Grange" => "LaGrange", "Lawrence" => "Laurens",
                     "Murry" => "Murray", "Upton" => "Upson", "Wilks" => "Wilkes" },
      "Missouri" => { "Davis" => "Daviess" },
      "North Carolina" => { "Ash" => "Ashe", "Johnson" => "Johnston", "Stanley" => "Stanly",
                            "Wilke" => "Wilkes", "Wilks" => "Wilkes" },
      "South Carolina" => { "Greeneville" => "Greenville", "Lawrence" => "Laurens" },
      "Tennessee" => { "Green" => "Greene", "Murry" => "Maury", "Ray" => "Rhea" },
    }.freeze

    # Counties the roster names without a state, where only one state the
    # men came from has a county of that name.
    KNOWN_COUNTIES = { "Limestone County" => "Alabama" }.freeze

    # Whole entries the scan garbled, read from the printed page.
    RAW_FIXES = {
      "Anson, N" => "Anson, N. C",
      "Fayette COnwANLaan LEVT.s" => "Fayette Co., Ala",
      "Fayette On Alaa ovine" => "Fayette Co., Ala",
      "Glendale. Li" => "Glendale",
      "Hunts- — ville" => "Huntsville",
      "If Decatur" => "Decatur",
      "Memphis pneumonia" => "Memphis, pneumonia",
      "Monroe’s Crt Rdse Ne. G" => "Monroe's Crossroads, N. C",
      "New Ori Ne Yue W LA" => "New Orleans, La",
    }.freeze

    module_function

    def slugify(text)
      text.to_s.downcase.tr("’'", "").gsub(/[^a-z0-9]+/, "-").gsub(/\A-+|-+\z/, "")
    end

    def tidy(text)
      text.to_s.gsub(/\s+/, " ").sub(/\A[^A-Za-z]+/, "").sub(/[\s.,;:_|—–-]+\z/, "").strip
    end

    def state_for(segment)
      STATE_LOOKUP[segment.to_s.downcase.delete_suffix(".").strip]
    end

    def country_for(segment)
      COUNTRY_LOOKUP[segment.to_s.downcase.delete_suffix(".").strip]
    end

    def region_place(name)
      { "name" => name, "label" => name, "slug" => slugify(name), "type" => "state",
        "country" => "United States", "inferred" => false }
    end

    def country_place(name)
      { "name" => name, "label" => name, "slug" => slugify(name), "type" => "country",
        "country" => name, "inferred" => false }
    end

    # Builds a town or county place inside a state (or with no known state).
    def local_place(raw_name, region: nil, country: nil, inferred: false)
      # Stray marks from the scan: "Pike’ County", "Madison — County".
      name = raw_name.to_s.gsub(/[’'](?=\s|\z)/, "").gsub(/\s+—\s*/, " ").strip
      printed = name.sub(/,?\s+(?:Co|County|Cty|Dist|District)\.?\z/i, "")
      name = FIXES.fetch(name, name)
      type = "locality"
      suffix = nil
      if name =~ /\A(.+?)\s+(?:Co|County|Cty)\.?\z/i
        name = Regexp.last_match(1)
        suffix = "County"
      elsif name =~ /\A(.+?),?\s+Dist(?:rict)?\.?\z/i
        name = Regexp.last_match(1)
        suffix = "District"
      end
      name = FIXES.fetch(name, name)
      name = STATE_FIXES.fetch(region, {}).fetch(name, name) if region
      # "Hall, Ga.": no town of that name in the state, but a county.
      suffix ||= "County" if county_only?(name, region)
      if suffix
        name = "#{name} #{suffix}"
        type = "county"
      end
      if region.nil? && type == "locality" && KNOWN.key?(name)
        region = KNOWN[name]
        inferred = true
      elsif region.nil? && type == "county" && KNOWN_COUNTIES.key?(name)
        region = KNOWN_COUNTIES[name]
        inferred = true
      end
      label = [name, region || (country == "United States" ? nil : country)].compact.join(", ")
      note_spelling(slugify(label), printed, name)
      {
        "name" => name,
        "label" => label,
        "slug" => slugify(label),
        "type" => type,
        "region" => region,
        "region_slug" => region && slugify(region),
        "country" => country || (region ? "United States" : nil),
        "country_slug" => country && country != "United States" ? slugify(country) : nil,
        "inferred" => inferred,
      }
    end

    def note_spelling(slug, printed, name)
      base = name.sub(/\s+(?:County|District)\z/, "")
      return if base.casecmp?(printed) || !printed.match?(/\A[A-Z][A-Za-z .'’-]*\z/)

      list = Gazetteer.spellings[slug]
      list << printed unless list.include?(printed)
    end

    # True when a state has a county by this name and no town by it, so
    # the roster's "Hall, Ga." means Hall County. Needs the Census list.
    def county_only?(name, region)
      data = Gazetteer.coords_data
      return false unless data && region
      return false if data.dig("places", "#{region}|#{name}") || Gazetteer.historic_data&.key?("#{region}|#{name}")

      !data.dig("counties", "#{region}|#{name} County").nil? ||
        Gazetteer.historic_data&.key?("#{region}|#{name} County") == true
    end

    # Returns [place or nil, note or nil].
    def parse(text)
      raw = text.to_s.strip
      return [nil, nil] if raw.empty?

      raw = RAW_FIXES.fetch(raw, raw)
      raw = raw.gsub(/\b(Co|Dist)\.\s+(?=[A-Z])/, '\1., ') # "Fayette Co. Ala"
      raw = raw.gsub(/\b8s?\.\s*C\b/, "S. C") # "8. C" is a scanned "S. C"
      raw = raw.gsub(/\(CO;\s*t/, "Co., ") # "Fayette (CO; tAla"
      raw = raw.tr(";", ",") # "Fayette Co., Ala; leyra"
      segments = raw.split(",").map { |s| tidy(s) }.reject(&:empty?)
      return [nil, raw] if segments.empty?

      region_index = segments.index { |s| state_for(s) || country_for(s) }
      first = segments.first

      # A lone state or country.
      if region_index&.zero?
        place = state_for(first) ? region_place(state_for(first)) : country_place(country_for(first))
        return [place, note_from(segments[1..])]
      end

      return [nil, raw] unless place_like?(first)

      if region_index
        before = segments[0...region_index]
        name = before.last
        name = before.join(", ") if before.size > 1 && before.last =~ /\A(?:Co|Dist)\.?\z/i
        region = state_for(segments[region_index])
        country = region ? "United States" : country_for(segments[region_index])
        place = local_place(name, region: region, country: country)
        return [place, note_from(segments[(region_index + 1)..])]
      end

      [local_place(first), note_from(segments[1..])]
    end

    def place_like?(segment)
      return false if segment.nil? || segment.length < 3
      return false if segment =~ /\A[a-z]/ && !FIXES.key?(segment) # "disability", "ret"
      return false if segment =~ /\A[A-Z]{2,5}\b/ # "WIA", "POW", "MO 6-16"
      return false if segment =~ /\d/

      true
    end

    def note_from(segments)
      return nil if segments.nil? || segments.empty?

      note = segments.join(", ").strip
      note.empty? ? nil : note
    end

    # schema.org Place for JSON-LD.
    def schema(place)
      return nil unless place

      case place["type"]
      when "state"
        { "@type" => "State", "name" => place["name"], "containedInPlace" => { "@type" => "Country", "name" => "United States" } }
      when "country"
        { "@type" => "Country", "name" => place["name"] }
      else
        address = { "@type" => "PostalAddress" }
        address[place["type"] == "county" ? "addressRegion" : "addressLocality"] = place["name"]
        address["addressRegion"] = place["region"] if place["region"] && place["type"] != "county"
        address["addressCountry"] = place["country"] == "United States" ? "US" : place["country"] if place["country"]
        out = { "@type" => place["type"] == "county" ? "AdministrativeArea" : "Place", "name" => place["label"], "address" => address }
        out["containedInPlace"] = { "@type" => "State", "name" => place["region"] } if place["region"]
        out
      end
    end

    # Map positions from _data/place_coords.json (scripts/build-place-coords.rb).
    # Set once per build by the roster generator.
    class << self
      attr_accessor :coords_data, :historic_data

      # Spellings the roster prints that were corrected ("Buncom" for
      # Buncombe County), by place slug, so search can find a place by them.
      def spellings
        @spellings ||= Hash.new { |h, k| h[k] = [] }
      end
    end

    # Camps and old place names the Census list lacks or puts elsewhere, from
    # _data/historic_places.json, each with its source.
    def self.historic(place)
      place && historic_data && historic_data["#{place['region']}|#{place['name']}"]
    end

    # [lat, lng] for a place: from historic_places.json first (the Census
    # Glendale, for one, is near Hattiesburg, not the camp near Corinth), then
    # the Census gazetteer. nil for misspelled towns and places abroad. South Carolina's
    # old districts sit where the counties of the same name are now.
    def self.coords(place)
      data = coords_data
      return nil unless data && place
      return historic(place)["geo"] if historic(place)

      name = place["name"].to_s
      region = place["region"]
      case place["type"]
      when "state" then data.dig("states", name)
      when "county"
        region && (data.dig("counties", "#{region}|#{name}") ||
                   data.dig("counties", "#{region}|#{name.sub(/ District\z/, ' County')}"))
      when "locality" then region && data.dig("places", "#{region}|#{name}")
      end
    end
  end
end
