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

      roster = dataset["roster"]
      people = site.data["people"] || []
      photos = site.data["photos"] || []
      units = site.data["units"] || []
      curated = people.each_with_object({}) { |p, h| h[p["name"]] = p }
      unit_names = units.each_with_object({}) { |u, h| h[u["url"]] = u["name"] }

      assign_slugs(roster, curated)
      roster.each { |record| record["display"] = display(record) }

      list = roster.map { |record| summary(record, curated, unit_names) }
      site.data["roster_people"] = list
      site.data["people_index"] = people_index(list, people, photos, unit_names)
      site.data["roster_meta"] = meta(dataset, site.data["people_index"])

      template = "profile"
      return unless site.layouts.key?(template)

      roster.each do |record|
        record_photos = photos.select { |p| (p["people"] || []).include?(record["slug"]) }

        if (person = curated[record["name"]])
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
        "company" => record["company"],
        "rank_in" => record["rank_in"],
        "rank_out" => record["rank_out"],
        "enlist_date" => d["enlist_date"],
        "enlist_place" => d["enlist_place"],
        "age" => record["age_at_enlistment"],
        "birthplace" => d["birthplace"],
        "occupation" => d["occupation"],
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
          "birthplace" => p["birthplace"],
          "occupation" => p["occupation"],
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
        "unit_context" => dataset["_unit_context"],
        "research_method" => dataset["_research_method"],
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
