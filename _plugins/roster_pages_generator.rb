require "date"
require "json"

# Builds a profile page for every soldier in the 1st Alabama Cavalry roster
# (_data/1st-alabama-cavalry-roster-open-media.json).
#
# Each roster record gets a slug from its name. Names shared by more than one
# soldier get the company (or the record id) added so every page has its own
# address. Soldiers who already have a curated entry in people.json keep that
# page; the roster record is attached to it as page.roster instead.
#
# The roster was scanned from a printed book, so some fields run into the next
# soldier's entry. Each record gets a "display" hash with cleaned values for
# the page and the people list; the printed text stays untouched in the record
# for review.
#
# Runs before the photo generator so photo and gallery pages can link to
# roster soldiers. Adds to site.data:
#   roster_people  every roster soldier as { url, name, unit, ... }
#   people_index   roster_people plus curated people not on a roster, sorted
#                  by surname: the list on the people page
#   roster_meta    counts and filter values for the people and unit pages
module Jekyll
  class RosterPage < Page
    def initialize(site, dir, data, template)
      @site = site
      @base = site.source
      @dir = dir
      @name = "index.html"

      process(@name)
      layout = site.layouts[template]
      base_path = layout.path.dup
      base_path.slice!(layout.name)
      read_yaml(base_path, layout.name)
      self.data.merge!(data)
    end
  end

  class RosterPagesGenerator < Generator
    safe true
    priority :high

    DATA_KEY = "1st-alabama-cavalry-roster-open-media".freeze
    OUTCOMES = %w[killed_in_action death desertion captured wounded_in_action mustered_out].freeze

    # Where scanned text runs into something that is not this field: a column
    # break, a page header, or the next soldier's entry ("CASTEEL, JAMES H.").
    MERGE_MARK = Regexp.union(
      /\|/,
      /ROSTER OF THE REGIMENT|ALABAMA TORIES/,
      # The next soldier's name: "CASTEEL, JAMES H." or "Byrp, WM. R."
      /[A-Z][A-Za-z]*[A-Z]{2,}[A-Za-z]*(?:\s*\[[^\]]*\])*,,?\s+[A-Z]/,
      /\b[A-Z][A-Za-z]+(?:\s*\[[^\]]*\])*,,?\s+[A-Z]{2,}\b/,
    ).freeze
    # Where a place ends and the next part of the entry starts, without
    # running into another soldier: "Memphis. 26.", "Rome, Ga. ret. to duty",
    # "Corinth, en. 2-1-64", "Huntsville. b. St. Clair Co."
    FIELD_END = Regexp.union(
      /\.\s+(?![A-Z](?:[a-z]|\.|,|\z))/,
      /,\s*(?:en|b|d|des|MI|MO)\.?\s/,
      # "Corinth. Eaton, Lewis Cass, 1st corp., sgt": a name and a rank
      /\.\s+(?=[A-Z][^.]{0,40},\s.{0,30}\b(?:pvt|sgt|corp|lt|It|capt|col|maj|bugler|farrier|saddler)\b)/,
    ).freeze
    JUNK = " .,;:|_-–—§»«“”\"'‘’(){}\\!".freeze

    def generate(site)
      dataset = site.data[DATA_KEY]
      return unless dataset.is_a?(Hash) && dataset["roster"].is_a?(Array)

      # Records marked as the same man as another (scripts/merge-records.rb)
      # get no page and appear in no list; the record kept lists them.
      merged, roster = dataset["roster"].partition { |r| r["merged_into"] }
      kept = roster.to_h { |r| [r["id"], r] }
      merged.each do |m|
        next unless (into = kept[m["merged_into"]])

        (into["merged_records"] ||= []) << { "id" => m["id"], "name" => m["name"],
                                              "note" => m["merge_note"], "text" => m["source_transcription"] }
      end
      people = site.data["people"] || []
      photos = site.data["photos"] || []
      units = site.data["units"] || []
      curated = people.each_with_object({}) { |p, h| h[p["name"]] = p }
      unit_names = units.each_with_object({}) { |u, h| h[u["url"]] = u["name"] }
      Gazetteer.coords_data = site.data["place_coords"]
      Gazetteer.historic_data = site.data["historic_places"]
      @baseurl = site.config["baseurl"].to_s

      roster.each { |record| choose_name(record, curated) }
      roster.each { |record| clean_name(record) unless curated.key?(record["name"]) }
      assign_slugs(roster, curated)
      roster.each do |record|
        record["display"] = display(record)
        record["facts"] = facts(record, curated[record["name"]], unit_names)
      end
      # Curated people with no roster record still get facts.
      people.each do |person|
        record = roster.find { |r| r["name"] == person["name"] }
        person["facts"] = record ? record["facts"] : facts(nil, person, unit_names)
        person["person_jsonld"] = person_jsonld(person["name"], person["facts"])
        person["map_json"] = map_json(person["facts"])
        person["lead"] = lead(person["name"], person["facts"])
        person["crumb_label"] = "People"
        person["crumb_href"] = "#{@baseurl}/people/"
        person["tabs"] = tabs(person["url"]) if record
      end

      list = roster.map { |record| summary(record, curated, unit_names) }
      site.data["roster_people"] = list
      site.data["people_index"] = people_index(list, people, photos, unit_names)
      # Causes of death on each index entry, for the cause pages.
      death_causes = {}
      find = ->(f) { [f["death"], *f["events"]].compact.map { |e| e["causes"] }.compact.flatten.uniq }
      roster.each { |r| death_causes[r["slug"]] = find.call(r["facts"]) }
      people.each { |p| death_causes[p["url"]] = find.call(p["facts"]) if death_causes[p["url"]].to_a.empty? }
      site.data["people_index"].each { |e| e["causes"] = death_causes[e["url"]] if death_causes[e["url"]]&.any? }
      site.data["roster_meta"] = meta(dataset, site.data["people_index"])
      site.data["people_events"] = collect_events(roster, people)

      template = "profile"
      return unless site.layouts.key?(template)

      roster.each do |record|
        record_photos = photos.select { |p| (p["people"] || []).include?(record["slug"]) }
        person = curated[record["name"]]
        url = person ? person["url"] : record["slug"]
        if site.layouts.key?("research")
          site.pages << RosterPage.new(site, "people/#{url}/research", research_data(record, url, person), "research")
        end

        if person
          person["roster"] = record
          person["roster_photos"] = record_photos
          next
        end

        site.pages << RosterPage.new(site, "people/#{record['slug']}", page_data(record, record_photos, unit_names), template)
      end

      attach_to_curated_pages(site, curated)
    end

    private

    def slugify(name)
      name.to_s.downcase.strip.gsub(/[^\w\s-]/, "").gsub(/[\s_-]+/, "-").gsub(/\A-+|-+\z/, "")
    end

    # Some names picked up the rest of the scanned line, like
    # "SWAVING, JOHN G. C., surg. FS. en. 1-24-64...". Rebuild those from the
    # printed "SURNAME, GIVEN," entry as "Given Surname". The printed name is
    # kept in name_original for the Name section.
    def clean_name(record)
      name = record["name"].to_s
      return unless name.include?(",") || name.match?(/\d/)

      record["name_original"] ||= name
      surname, given = record["source_transcription"].to_s.split(",").map(&:strip)
      surname = surname.to_s.gsub(/\[[^\]]*\]/, "").strip
      given = given.to_s.strip
      if surname.match?(/\A[A-Za-z'][A-Za-z' ]*\z/) && given.match?(/\A[A-Za-z][A-Za-z. ]*\z/)
        record["name"] = "#{title_words(given)} #{title_words(surname)}"
      else
        record["name"] = "Unreadable name (record #{record['id']})"
      end
    end

    # The name to show: approved (name_verified), else proposed
    # (name_candidate, from scripts/propose-names.rb), else as printed. A
    # curated person (people.json) keeps the name their page uses.
    def choose_name(record, curated)
      record["name_printed"] = record["name"]
      return if curated.key?(record["name"])

      chosen = [record["name_verified"], record["name_candidate"]].map { |n| n.to_s.strip }.find { |n| !n.empty? }
      record["name"] = chosen if chosen
    end

    # Given, middle and surname from a shown name ("John W. Riggs"), plus
    # other surname spellings printed in brackets ("Blalock [Blaylock]").
    # nil when there is no clear surname, as in a cut-off scan.
    def name_parts(name, printed = "")
      words = name.to_s.split
      surname = words.last.to_s
      return nil if words.size < 2 || name.start_with?("Unreadable") || surname.end_with?(".") || surname.size < 2

      # The surname as printed ("Stemberg" in "Phillip A. Stemberg [Sternberg]")
      # and the other spellings in its brackets.
      printed_surname = printed.to_s.gsub(/\s*\[[^\]]*\]/, "").split.last
      variants = ([printed_surname] + printed.to_s.scan(/\[([^\]]+)\]/).flatten).compact.map(&:strip)
                        .select { |v| v.match?(/\A[A-Za-z']{2,}\z/) }
                        .map { |v| v.capitalize.gsub(/\bMc([a-z])/) { "Mc#{Regexp.last_match(1).upcase}" } }
                        .reject { |v| v == surname }.uniq
      {
        "given" => words.first,
        "middle" => words[1...-1].join(" ").then { |m| m.empty? ? nil : m },
        "surname" => surname,
        "surname_slug" => slugify(surname),
        "variants" => variants.map { |v| { "label" => v, "slug" => slugify(v) } },
      }
    end

    def title_words(text)
      text.split(/\s+/).map(&:capitalize).join(" ")
    end

    def assign_slugs(roster, curated)
      counts = Hash.new(0)
      roster.each { |r| counts[slugify(r["name"])] += 1 }
      taken = {}
      roster.each do |r|
        base = slugify(r["name"])
        slug = base
        if counts[base] > 1 && !curated.key?(r["name"])
          slug = r["company"] ? "#{base}-co-#{r['company'].downcase}" : base
          slug = "#{base}-#{r['id']}" if taken[slug] || slug == base
        end
        slug = "#{slug}-#{r['id']}" if taken[slug]
        taken[slug] = true
        r["slug"] = slug
      end
    end

    # --- Cleaning scanned text -------------------------------------------

    def tidy(text)
      t = text.to_s.gsub(/(\w)- (\w)/, '\1\2').gsub(/\s+/, " ")
      t = t.sub(/\A[#{Regexp.escape(JUNK)}]+/, "")
      t.sub(/[#{Regexp.escape(JUNK)}]+\z/, "").strip
    end

    # Cuts a place at the first merge mark and drops a trailing age or term of
    # service ("Glendale. 18", "Huntsville, 3 yrs"). Returns [text, merged?].
    def clean_place(raw)
      return [nil, false] if raw.nil? || raw.to_s.strip.empty?

      text = raw.to_s.sub(/\A[\s|_]+/, "")
      merged = false
      if (m = text.match(MERGE_MARK))
        text = text[0...m.begin(0)]
        merged = true
      end
      text = text[0...text.index(FIELD_END)] if text.index(FIELD_END)
      text = text.sub(/\A\d+\s+/, "")
      text = tidy(text).sub(/[.,]?\s*\d+\)?\s*(?:[yv]\w*\.?)?\s*\z/i, "")
      text = tidy(text)
      [text.empty? ? nil : text, merged]
    end

    # "en. 3-16-64, Decatur, 3 yrs., MI 3-27-64, Decatur. b. Jackson Co., Ala"
    # becomes "Jackson Co., Ala".
    def clean_birthplace(raw)
      return nil if raw.nil? || raw.to_s.strip.empty?

      text = raw.to_s
      text = text.split(/(?:\A|\s)b\.\s+/).last if text =~ /(?:\A|\s)b\.\s+/
      return nil if text =~ /\ben\.\s|\bMI\s\d/

      clean_place(text).first
    end

    # "farmer. MIA 5-3-63" and "farmer. |" become "farmer".
    def clean_occupation(raw)
      return nil if raw.nil? || raw.to_s.strip.empty?

      text = raw.to_s.gsub(/(\w)- (\w)/, '\1\2').sub(/\A[\s|_]+/, "")
      text = text.split(/\.\s|\.\z|\||\s+d\.\s|\s+des\.?\s/).first.to_s
      text = text.sub(/,?\s*\bNegro\b.*\z/i, "")
      text = tidy(text)
      text.empty? ? nil : text
    end

    # Cleans each service event's place. Once one event's text runs into the
    # next soldier's entry, later events belong to that soldier, so they are
    # set aside (and counted) instead of shown.
    def clean_events(record)
      shown = []
      hidden = 0
      merged = false
      (record["service_events"] || []).each do |event|
        if merged
          hidden += 1
          next
        end
        place, hit = clean_place(event["place_as_transcribed"])
        shown << event.merge("place" => place)
        merged ||= hit
      end
      [shown, hidden, merged]
    end

    def display(record)
      enlist = record["enlistment"] || {}
      muster = record["muster_in"] || {}
      events, hidden, events_merged = clean_events(record)
      enlist_place, enlist_merged = clean_place(enlist["place_as_transcribed"])
      muster_place, muster_merged = clean_place(muster["place_as_transcribed"])
      {
        "occupation" => clean_occupation(record["occupation_as_transcribed"]) || record["occupation"],
        "birthplace" => clean_birthplace(record["birthplace_as_transcribed"]) || record["birthplace"],
        "enlist_date" => enlist["date"] || record["enlistment_date"],
        "enlist_place" => enlist_place || record["enlistment_place"],
        "muster_date" => muster["date"] || record["muster_in_date"],
        "muster_place" => muster_place || record["muster_in_place"],
        "muster_out_place" => record["muster_out_place"],
        "muster_out_date" => record["muster_out_date"],
        "events" => events,
        "hidden_events" => hidden,
        "merged" => events_merged || enlist_merged || muster_merged ||
          record["source_transcription"].to_s.include?("|"),
      }
    end

    # --- Facts: dates and places in standard form ---------------------------

    EVENT_LABELS = {
      "born" => "Born",
      "enlisted" => "Enlisted",
      "mustered_in" => "Mustered in",
      "mustered_out" => "Mustered out",
      "death" => "Died",
      "died" => "Died",
      "killed_in_action" => "Killed in action",
      "desertion" => "Deserted",
      "captured" => "Captured",
      "wounded_in_action" => "Wounded in action",
      "buried" => "Buried",
    }.freeze

    # Causes of death as the records write them, in one spelling each, with
    # the schema.org type for their page (nil when it is a circumstance, not
    # a condition). Text not listed here, like a stray "A", is not a cause.
    CAUSES = {
      "measles" => ["Measles", "InfectiousDisease"],
      "smallpox" => ["Smallpox", "InfectiousDisease"],
      "pneumonia" => ["Pneumonia", "InfectiousDisease"],
      "double pneumonia" => ["Pneumonia", "InfectiousDisease"],
      "typhoid" => ["Typhoid fever", "InfectiousDisease"],
      "typhoid fever" => ["Typhoid fever", "InfectiousDisease"],
      "fever" => ["Fever", "MedicalCondition"],
      "dysentery" => ["Dysentery", "InfectiousDisease"],
      "wia" => ["Wounds received in action", "MedicalCondition"],
      "accidentally shot" => ["Accidental gunshot wound", "MedicalCondition"],
      "accidental gunshot wound" => ["Accidental gunshot wound", "MedicalCondition"],
      "pow" => ["Prisoner of war", nil],
      "in prison" => ["Prisoner of war", nil],
      "in refugee camp" => ["Refugee camp", nil],
    }.freeze

    # [{ label, slug, schema }] for a death note such as "typhoid, pneumonia".
    def causes(note)
      note.to_s.downcase.split(/\s*(?:,|;|\band\b)\s*/).filter_map do |part|
        label, schema = CAUSES[part.strip]
        label && { "label" => label, "slug" => slugify(label), "schema" => schema }
      end.uniq
    end

    # Font Awesome icons for each kind of event, shown on the profile's lines
    # and on its map.
    EVENT_ICONS = {
      "born" => "fa-baby",
      "enlisted" => "fa-file-signature",
      "mustered_in" => "fa-flag",
      "mustered_out" => "fa-flag-checkered",
      "death" => "fa-dove",
      "died" => "fa-dove",
      "killed_in_action" => "fa-burst",
      "desertion" => "fa-person-running",
      "captured" => "fa-handcuffs",
      "wounded_in_action" => "fa-user-injured",
      "buried" => "fa-monument",
    }.freeze

    def capitalize_first(text)
      return nil if text.nil? || text.to_s.empty?

      text[0].upcase + text[1..]
    end

    # people.json stores dates as milliseconds since 1970.
    def ms_to_iso(ms)
      return nil unless ms.is_a?(Numeric)

      Time.at(ms / 1000).utc.strftime("%Y-%m-%d")
    end

    # An ISO 8601 date (schema.org Date). Dates outside the people's lifetimes
    # are scanning errors ("0638-02-04"): kept as printed, but not linked.
    def date_fact(iso)
      return nil if iso.nil? || iso.to_s.strip.empty?

      ok = false
      if iso.to_s =~ /\A(\d{4})-(\d{2})-(\d{2})\z/
        y, m, d = Regexp.last_match.captures.map(&:to_i)
        ok = y.between?(1780, 1950) && Date.valid_date?(y, m, d)
      end
      { "iso" => iso.to_s, "valid" => ok }
    end

    def fact(type, date, place_text, extra = {})
      place, note = Gazetteer.parse(place_text)
      date = date_fact(date)
      return nil unless date || place || note || extra.any?

      place = place.merge("geo" => Gazetteer.coords(place)) if place && Gazetteer.coords(place)
      out = { "type" => type, "label" => EVENT_LABELS.fetch(type, type.to_s.tr('_', ' ').capitalize),
              "icon" => EVENT_ICONS.fetch(type, "fa-location-dot"),
              "date" => date, "place" => place, "note" => note }.merge(extra)
      if %w[death died killed_in_action].include?(type) && note
        out["causes"] = causes(note)
      end
      out
    end

    # Everything shown on a profile, from people.json first and the roster
    # record second, with dates as ISO strings and places parsed.
    def facts(record, person, unit_names)
      r = record || {}
      d = r["display"] || {}
      p = person || {}
      unit = p["unit"] || r["unit"]
      burial_text = p["buried"] || r["burial_place"]
      muster_out = fact("mustered_out", ms_to_iso(p["mustered-out"]) || d["muster_out_date"], p["mustered-out-place"] || d["muster_out_place"])
      events = (d["events"] || []).map { |e| fact(e["event_type"], e["date"], e["place"]) }.compact
      events.reject! { |e| e["type"] == "mustered_out" && muster_out && e["date"] == muster_out["date"] }
      {
        "name" => name_parts(p["name"] || r["name"], r["name_printed"]),
        "occupation" => capitalize_first(p["occupation"] || d["occupation"]),
        "unit" => unit,
        "unit_name" => unit && (unit_names[unit] || unit),
        "company" => p["company"] || r["company"],
        "rank_in" => p["rank-in"] || r["rank_in"],
        "rank_out" => p["rank-out"] || r["rank_out"],
        "age" => p["enlist-age"] || r["age_at_enlistment"],
        "birth" => fact("born", ms_to_iso(p["birthdate"]) || r["birth_date"], p["birthplace"] || d["birthplace"]),
        "death" => fact("died", ms_to_iso(p["died"]) || r["death_date"], p["death-place"]),
        "burial" => burial_text && fact("buried", nil, burial_text, "text" => burial_text),
        "enlist" => fact("enlisted", ms_to_iso(p["enlist-date"]) || d["enlist_date"], p["enlist-place"] || d["enlist_place"]),
        "muster_in" => fact("mustered_in", ms_to_iso(p["mustered-in"]) || d["muster_date"], p["mustered-in-place"] || d["muster_place"]),
        "muster_out" => muster_out,
        "events" => events,
      }
    end

    # The profile map: one marker per place, listing what happened there, for
    # _includes/leaflet-map.html. nil when no place in the record has a
    # known position.
    def map_json(f)
      lines = [f["birth"], f["enlist"], f["muster_in"], *f["events"], f["muster_out"], f["death"], f["burial"]].compact
      stops = lines.select { |e| e.dig("place", "geo") }.group_by { |e| e["place"]["slug"] }
      return nil if stops.empty?

      icons = {}
      markers = stops.map do |slug, list|
        icon = list.first["icon"]
        icons[icon] = { "html" => "fa-solid #{icon}", "size" => [32, 32], "anchor" => [16, 16], "popupAnchor" => [0, -14] }
        lat, lng = list.first["place"]["geo"]
        meta = list.map { |e| [e["label"], e.dig("date", "valid") ? human_date(e["date"]["iso"]) : nil].compact.join(": ") }
        marker = { "lat" => lat, "lng" => lng, "icon" => icon, "title" => list.first["place"]["label"],
                   "url" => "#{@baseurl}/places/#{slug}/", "meta" => meta.join("; ") }
        if (known = Gazetteer.historic(list.first["place"]))
          marker["text"] = [known["approximate"] ? "Approximate location." : nil, known["note"]].compact.join(" ")
          marker["source"] = known["source"]
          marker["sourceUrl"] = known["source_url"]
        end
        marker
      end
      lats = markers.map { |m| m["lat"] }
      lngs = markers.map { |m| m["lng"] }
      span = [lats.max - lats.min, lngs.max - lngs.min].max
      zoom = if markers.size == 1 then 8
             elsif span < 0.5 then 9
             elsif span < 1.5 then 8
             elsif span < 3 then 7
             elsif span < 6 then 6
             elsif span < 12 then 5
             else 4
             end
      center = [((lats.max + lats.min) / 2).round(4), ((lngs.max + lngs.min) / 2).round(4)]
      JSON.generate({ "center" => center, "zoom" => zoom, "icons" => icons, "markers" => markers })
    end

    def human_date(iso)
      d = Date.iso8601(iso)
      "#{Date::MONTHNAMES[d.month]} #{d.day}, #{d.year}"
    rescue ArgumentError
      iso
    end

    # One flat list of what happened to whom, when and where, for the place
    # and date pages.
    def collect_events(roster, people)
      out = []
      add = lambda do |name, url, f|
        [f["birth"], f["enlist"], f["muster_in"], f["muster_out"], *f["events"], f["death"], f["burial"]].compact.each do |e|
          date = e["date"] && e["date"]["valid"] ? e["date"]["iso"] : nil
          next unless date || e["place"]

          out << { "name" => name, "url" => url, "type" => e["type"], "label" => e["label"],
                   "date" => date, "place" => e["place"], "note" => e["note"] }
        end
      end
      roster.each { |r| add.call(r["name"], r["slug"], r["facts"]) }
      on_roster = roster.map { |r| r["name"] }
      people.reject { |p| on_roster.include?(p["name"]) }.each { |p| add.call(p["name"], p["url"], p["facts"]) }
      out
    end

    # schema.org Person, as JSON-LD.
    def person_jsonld(name, f)
      data = { "@context" => "https://schema.org", "@type" => "Person", "name" => name }
      if (n = f["name"])
        data["givenName"] = n["given"]
        data["additionalName"] = n["middle"] if n["middle"]
        data["familyName"] = n["surname"]
      end
      data["hasOccupation"] = { "@type" => "Occupation", "name" => f["occupation"] } if f["occupation"]
      if (b = f["birth"])
        data["birthDate"] = b["date"]["iso"] if b["date"] && b["date"]["valid"]
        data["birthPlace"] = Gazetteer.schema(b["place"]) if b["place"]
      end
      if (dth = f["death"])
        data["deathDate"] = dth["date"]["iso"] if dth["date"] && dth["date"]["valid"]
        data["deathPlace"] = Gazetteer.schema(dth["place"]) if dth["place"]
      end
      if f["unit_name"]
        role = { "@type" => "OrganizationRole", "memberOf" => { "@type" => "Organization", "name" => f["unit_name"] } }
        role["roleName"] = [f["rank_in"], f["rank_out"]].compact.uniq.join(", ") if f["rank_in"]
        start = f["enlist"] && f["enlist"]["date"]
        role["startDate"] = start["iso"] if start && start["valid"]
        finish = (f["muster_out"] && f["muster_out"]["date"]) || f["events"].map { |e| e["date"] }.compact.select { |x| x["valid"] }.last
        role["endDate"] = finish["iso"] if finish && finish["valid"]
        data["memberOf"] = role
      end
      JSON.generate(data)
    end

    # --- Lists ---------------------------------------------------------------

    def outcome(events)
      types = (events || []).map { |e| e["event_type"] }
      OUTCOMES.find { |t| types.include?(t) }
    end

    # Sorts by surname. The printed roster starts each entry "SURNAME, FIRST",
    # which is more reliable than the last word of a scanned name.
    def surname_key(name, transcription = nil)
      if transcription.to_s =~ /\A\W*([A-Za-z.' -]+?)\s*(?:\[[^\]]*\]\s*)*,\s*([^,]+)/
        return "#{Regexp.last_match(1).downcase.strip} #{Regexp.last_match(2).downcase.strip}"
      end

      words = name.to_s.gsub(/\[[^\]]*\]/, "").split
      "#{words.last.to_s.downcase} #{words[0...-1].join(' ').downcase}"
    end

    def summary(record, curated, unit_names)
      d = record["display"]
      {
        "id" => record["id"],
        "url" => record["slug"],
        "name" => record["name"],
        "sort" => surname_key(record["name"], record["source_transcription"]),
        "unit" => record["unit"],
        "unit_name" => unit_names[record["unit"]] || record["unit"],
        "curated" => curated.key?(record["name"]),
        "company" => record.dig("facts", "company") || record["company"],
        "rank_in" => record.dig("facts", "rank_in") || record["rank_in"],
        "rank_out" => record.dig("facts", "rank_out") || record["rank_out"],
        "enlist_date" => d["enlist_date"],
        "enlist_place" => record.dig("facts", "enlist", "place", "label") || d["enlist_place"],
        "age" => record["age_at_enlistment"],
        "birthplace" => record.dig("facts", "birth", "place", "label") || d["birthplace"],
        "occupation" => record.dig("facts", "occupation") || capitalize_first(d["occupation"]),
        "surname" => record.dig("facts", "name", "surname"),
        "surname_slug" => record.dig("facts", "name", "surname_slug"),
        "surname_variants" => record.dig("facts", "name", "variants"),
        "outcome" => outcome(d["events"]),
        "has_photo" => (record["photographs"] || []).any?,
        "photo_status" => record["photo_status"],
        "flagged" => (record["data_quality_flags"] || []).any? || d["merged"],
        "review" => record["verification_status"],
      }
    end

    # Everyone on the people page: roster soldiers plus curated people who are
    # not on a roster (such as Sheats and Dodge).
    def people_index(list, people, photos, unit_names)
      on_roster = list.map { |p| p["name"] }
      extras = people.reject { |p| on_roster.include?(p["name"]) }.map do |p|
        {
          "url" => p["url"],
          "name" => p["name"],
          "sort" => surname_key(p["name"]),
          "unit" => p["unit"],
          "unit_name" => unit_names[p["unit"]] || p["unit"],
          "curated" => true,
          "company" => p["company"],
          "rank_in" => p["rank-in"],
          "rank_out" => p["rank-out"],
          "birthplace" => p.dig("facts", "birth", "place", "label") || p["birthplace"],
          "occupation" => p["occupation"],
          "surname" => p.dig("facts", "name", "surname"),
          "surname_slug" => p.dig("facts", "name", "surname_slug"),
          "has_photo" => photos.any? { |ph| ph["url"] == p["avatar"] },
        }
      end
      (list + extras).sort_by { |p| p["sort"] }
    end

    def meta(dataset, index)
      {
        "title" => dataset["_title"],
        "scope" => dataset["_scope"],
        "total" => index.size,
        "with_photos" => index.count { |p| p["has_photo"] },
        "flagged" => index.count { |p| p["flagged"] },
        "units" => index.map { |p| p["unit_name"] }.compact.uniq.sort,
        "companies" => index.map { |p| p["company"] }.compact.uniq.sort,
        "outcomes" => OUTCOMES.select { |o| index.any? { |p| p["outcome"] == o } },
        "ranks" => index.flat_map { |p| [p["rank_in"], p["rank_out"]] }.compact.uniq
                        .sort_by { |r| [-index.count { |p| p["rank_in"] == r || p["rank_out"] == r }, r] },
        "unit_context" => dataset["_unit_context"],
        "research_method" => dataset["_research_method"],
      }
    end

    # The one-sentence lead of a person page: "John W. Riggs (1840–1910)
    # served as a corporal in Company G of the 1st Alabama Cavalry Regiment."
    def lead(name, f)
      year = ->(fact) { fact && fact.dig("date", "valid") ? fact["date"]["iso"][0, 4] : nil }
      born, died = year.call(f["birth"]), year.call(f["death"])
      years = if born && died then " (#{born}–#{died})"
              elsif born then " (born #{born})"
              elsif died then " (died #{died})"
              else ""
              end
      rank = f["rank_out"] || f["rank_in"]
      rank = rank && rank.to_s.strip != "" ? rank.downcase : nil
      as = rank ? " as #{rank.match?(/\A[aeiou8]/i) ? 'an' : 'a'} #{rank}" : ""
      unit = f["unit_name"]
      return "#{name}#{years} is listed in the regiment's roster." unless unit

      unit_text = unit.match?(/\A\d/) ? "the #{unit}" : unit
      where = f["company"] ? "Company #{f['company']} of #{unit_text}" : unit_text
      "#{name}#{years} served#{as} in #{where}."
    end

    # Profile and Research tabs, for article.html.
    def tabs(url)
      [{ "label" => "Profile", "url" => "/people/#{url}/" },
       { "label" => "Research", "url" => "/people/#{url}/research/" }]
    end

    # /people/<slug>/research/: the record as printed, where its review
    # stands and its references, kept off the profile.
    def research_data(record, url, person)
      {
        "sources" => person && person["sources"],
        "title" => record["name"],
        "lead" => "Where the record of #{record['name']} stands: the roster entry as printed, and what has been checked.",
        "metaDescription" => "Research notes on the roster record of #{record['name']}.",
        "isPeople" => true,
        "isResearch" => true,
        "roster" => record,
        "crumb_label" => "People",
        "crumb_href" => "#{@baseurl}/people/",
        "tabs" => tabs(url),
      }
    end

    def page_data(record, record_photos, unit_names)
      company = record["company"] ? "Company #{record['company']}, " : ""
      unit = unit_names[record["unit"]] || record["unit"]
      portrait = record_photos.find { |p| p["image-type"] == "portrait" }
      avatar = (portrait || record_photos.first)&.dig("url")
      data = {
        "title" => record["name"],
        "metaDescription" => "#{record['name']}, #{company}#{unit}.",
        "isPeople" => true,
        "isRoster" => true,
        "unit" => record["unit"],
        "company" => record["company"],
        "rank-in" => record["rank_in"],
        "rank-out" => record["rank_out"],
        "roster" => record,
        "roster_photos" => record_photos,
        "facts" => record["facts"],
        "person_jsonld" => person_jsonld(record["name"], record["facts"]),
        "map_json" => map_json(record["facts"]),
        "lead" => lead(record["name"], record["facts"]),
        "crumb_label" => "People",
        "crumb_href" => "#{@baseurl}/people/",
        "tabs" => tabs(record["slug"]),
      }
      data["avatar"] = avatar if avatar
      data
    end

    # jekyll-datapage-generator builds the curated profiles; it may run before
    # or after this generator, so attach to any curated pages already built and
    # leave the data on site.data.people for any built later.
    def attach_to_curated_pages(site, curated)
      site.pages.each do |page|
        next unless page.data["layout"] == "profile" || page.url.start_with?("/people/")

        person = curated[page.data["title"]]
        next unless person && person["roster"]

        page.data["roster"] ||= person["roster"]
        page.data["roster_photos"] ||= person["roster_photos"]
      end
    end
  end
end
