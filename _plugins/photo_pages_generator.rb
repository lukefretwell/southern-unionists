require "json"
module Jekyll
  class PhotoDataPage < Page
    def initialize(site, base, dir, data, template)
      @site = site
      @base = base
      @dir = dir
      @name = "index.html"

      self.process(@name)

      if @site.layouts[template].path.end_with? "html"
        @path = @site.layouts[template].path.dup
      else
        @path = File.join(@site.layouts[template].path, @site.layouts[template].name)
      end

      base_path = @site.layouts[template].path.dup
      base_path.slice! @site.layouts[template].name
      self.read_yaml(base_path, @site.layouts[template].name)

      self.data.merge!(data)
    end
  end

  class PhotoPagesGenerator < Generator
    safe true
    priority :low

    def generate(site)
      photos = site.data["photos"] || []
      # Curated people first, then roster soldiers, so a curated profile wins
      # when both share a slug.
      people = (site.data["people"] || []) + (site.data["roster_people"] || [])
      units = site.data["units"] || []
      glossary = site.data["glossary"] || []

      generate_photo_pages(site, photos, people, units, glossary)
      generate_gallery_pages(site, photos, people, units, "people", "people", "url")
      generate_gallery_pages(site, photos, people, units, "units", "units", "name")
    end

    private

    # The photo as a schema.org ImageObject, with the people in it.
    def image_jsonld(site, photo, title, people)
      home = site.config["url"].to_s + site.config["baseurl"].to_s
      src = photo["image"].to_s
      src = "#{home}/assets/img/#{photo['image-path']}/#{src}" unless photo["image-path"] == "external" || src.include?("://")
      out = {
        "@context" => "https://schema.org", "@type" => "ImageObject",
        "name" => title, "contentUrl" => src, "url" => "#{home}/gallery/#{photo['url']}/",
        "caption" => photo["image-caption"], "creditText" => photo["image-source"],
        "license" => photo["image-license-url"], "width" => photo["image-width"], "height" => photo["image-height"],
      }.compact
      about = (photo["people"] || []).map { |u| people.find { |p| p["url"] == u } }.compact.uniq { |p| p["url"] }
                                     .map { |p| { "@type" => "Person", "name" => p["name"], "url" => "#{home}/people/#{p['url']}/" } }
      out["about"] = about unless about.empty?
      out
    end

    def generate_photo_pages(site, photos, people, units, glossary)
      template = "photo"
      return unless site.layouts.key?(template)

      photos.each do |photo|
        data = photo.dup
        data["title"] = if photo["image-type"].to_s.include?("not_portrait")
                          "#{photo['name']}: service record"
                        else
                          photo["image-caption"] || photo["name"]
                        end
        data["isPhoto"] = true
        data["crumb_label"] = "Gallery"
        data["crumb_href"] = "#{site.config['baseurl']}/gallery/"
        data["lead"] = photo["image-caption"] if photo["image-caption"] && photo["image-caption"] != data["title"]
        data["photoUrl"] = photo["url"]
        data["jsonld"] = JSON.generate(image_jsonld(site, photo, data["title"], people))

        related = []
        seen_links = []
        (photo["people"] || []).each do |person_url|
          person = people.find { |p| p["url"] == person_url }
          next unless person

          link = "/people/#{person_url}"
          unless seen_links.include?(link)
            related << { "name" => person["name"], "link" => link }
            seen_links << link
          end

          next unless person["unit"]

          unit = units.find { |u| u["url"] == person["unit"] }
          next unless unit

          unit_link = "/units/#{person['unit']}"
          next if seen_links.include?(unit_link)

          related << { "name" => unit["name"], "link" => unit_link }
          seen_links << unit_link
        end
        (photo["units"] || []).each do |unit_slug|
          unit = units.find { |u| u["url"] == unit_slug }
          next unless unit

          link = "/units/#{unit_slug}"
          next if seen_links.include?(link)

          related << { "name" => unit["name"], "link" => link }
          seen_links << link
        end
        (photo["glossary"] || []).each do |term_url|
          term = glossary.find { |t| t["url"] == term_url }
          next unless term

          link = "/#{term_url}"
          next if seen_links.include?(link)

          related << { "name" => term["name"], "link" => link }
          seen_links << link
        end
        data["related"] = related unless related.empty?

        site.pages << PhotoDataPage.new(site, site.source, "gallery/#{photo['url']}", data, template)
      end
    end

    def generate_gallery_pages(site, photos, people, units, tag_key, dir_prefix, subject_key)
      template = "photo-gallery"
      return unless site.layouts.key?(template)

      subject_slugs = photos.flat_map { |photo| photo[tag_key] || [] }.uniq

      subject_slugs.each do |slug|
        if tag_key == "people"
          subject = people.find { |p| p["url"] == slug }
          next unless subject
          title = subject["name"]
        else
          subject = units.find { |u| u["url"] == slug }
          next unless subject
          title = subject["name"]
        end

        matching_urls = photos.select { |photo| (photo[tag_key] || []).include?(slug) }.map { |photo| photo["url"] }

        data = {
          "title" => title,
          "lead" => "#{matching_urls.size == 1 ? '1 photo' : "#{matching_urls.size} photos"} of #{title}.",
          "crumb_label" => "Gallery",
          "crumb_href" => "#{site.config['baseurl']}/gallery/",
          "isPhotoGallery" => true,
          "photoUrls" => matching_urls,
        }

        site.pages << PhotoDataPage.new(site, site.source, "gallery/#{dir_prefix}/#{slug}", data, template)
      end
    end
  end
end
