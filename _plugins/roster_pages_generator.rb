# Builds a profile page for every soldier in the 1st Alabama Cavalry roster
# (_data/1st-alabama-cavalry-roster-open-media.json).
#
# Each roster record gets a slug from its name. Names shared by more than one
# soldier get the company (or the record id) added so every page has its own
# address. Soldiers who already have a curated entry in people.json keep that
# page; the roster record is attached to it as page.roster instead.
#
# Runs before the photo generator so photo and gallery pages can link to
# roster soldiers. Adds to site.data:
#   roster_people  every soldier as { url, name, unit, company, ... } for lists
#   roster_meta    counts used on the people and unit pages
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

    def generate(site)
      dataset = site.data[DATA_KEY]
      return unless dataset.is_a?(Hash) && dataset["roster"].is_a?(Array)

      roster = dataset["roster"]
      people = site.data["people"] || []
      photos = site.data["photos"] || []
      curated = people.each_with_object({}) { |p, h| h[p["name"]] = p }

      assign_slugs(roster, curated)

      list = roster.map { |record| summary(record, curated) }
      site.data["roster_people"] = list
      site.data["roster_meta"] = meta(dataset, list)

      template = "profile"
      return unless site.layouts.key?(template)

      roster.each do |record|
        record_photos = photos.select { |p| (p["people"] || []).include?(record["slug"]) }

        if (person = curated[record["name"]])
          person["roster"] = record
          person["roster_photos"] = record_photos
          next
        end

        site.pages << RosterPage.new(site, "people/#{record['slug']}", page_data(record, record_photos), template)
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

    def outcome(record)
      events = record["service_events"] || []
      types = events.map { |e| e["event_type"] }
      OUTCOMES.find { |t| types.include?(t) }
    end

    def first_present(*values)
      values.find { |v| v && v.to_s.strip != "" }
    end

    def summary(record, curated)
      enlist = record["enlistment"] || {}
      {
        "id" => record["id"],
        "url" => record["slug"],
        "name" => record["name"],
        "unit" => record["unit"],
        "curated" => curated.key?(record["name"]),
        "company" => record["company"],
        "rank_in" => record["rank_in"],
        "rank_out" => record["rank_out"],
        "enlist_date" => first_present(enlist["date"], record["enlistment_date"]),
        "enlist_place" => first_present(enlist["place_as_transcribed"], record["enlistment_place"]),
        "age" => record["age_at_enlistment"],
        "birthplace" => first_present(record["birthplace_as_transcribed"], record["birthplace"]),
        "occupation" => first_present(record["occupation_as_transcribed"], record["occupation"]),
        "outcome" => outcome(record),
        "has_photo" => (record["photographs"] || []).any?,
        "photo_status" => record["photo_status"],
        "flagged" => (record["data_quality_flags"] || []).any?,
        "review" => record["name_review_status"],
      }
    end

    def meta(dataset, list)
      {
        "title" => dataset["_title"],
        "scope" => dataset["_scope"],
        "total" => list.size,
        "with_photos" => list.count { |p| p["has_photo"] },
        "flagged" => list.count { |p| p["flagged"] },
        "companies" => list.map { |p| p["company"] }.compact.uniq.sort,
        "outcomes" => OUTCOMES.select { |o| list.any? { |p| p["outcome"] == o } },
        "unit_context" => dataset["_unit_context"],
        "research_method" => dataset["_research_method"],
      }
    end

    def page_data(record, record_photos)
      enlist = record["enlistment"] || {}
      company = record["company"] ? "Company #{record['company']}, " : ""
      portrait = record_photos.find { |p| p["image-type"] == "portrait" }
      avatar = (portrait || record_photos.first)&.dig("url")
      data = {
        "title" => record["name"],
        "metaDescription" => "#{record['name']}, #{company}1st Alabama Cavalry Regiment (Union). Roster record from the regimental roster.",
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
