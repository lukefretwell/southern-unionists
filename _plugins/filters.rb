module Jekyll
  module StringFilters
    def unix_to_date(input)
      Time.at(input / 1000).strftime("%B %d, %Y")
    end

    # Milliseconds since 1970 to an ISO 8601 date (UTC), for date links.
    def unix_to_iso(input)
      Time.at(input / 1000).utc.strftime("%Y-%m-%d")
    end

    def slugify(input)
      input.to_s.downcase.strip.gsub(/[^\w\s-]/, '').gsub(/[\s_-]+/, '-').gsub(/\A-+|-+\z/, '')
    end

    def filesize(input)
      path = File.join(Dir.pwd, input.to_s)
      return "" unless File.exist?(path)

      bytes = File.size(path)
      if bytes >= 1024 * 1024
        format("%.1f MB", bytes / (1024.0 * 1024))
      else
        format("%.0f KB", bytes / 1024.0)
      end
    end

    def filetype(input)
      input.to_s.split(".").last.to_s.upcase
    end

    # Path to a photos.json record's image: "/assets/img/<path>/<file>" for
    # local images, or the full address for image-path "external". Pipe the
    # result through relative_url or absolute_url, which leave full addresses
    # as they are.
    def photo_src(photo)
      return "" unless photo.respond_to?(:[])

      image = photo["image"].to_s
      return image if photo["image-path"] == "external" || image.include?("://")

      "/assets/img/#{photo['image-path']}/#{image}"
    end

    # 1600 -> "1,600".
    def delimit(input)
      input.to_s.reverse.scan(/\d{1,3}/).join(",").reverse
    end

    # Turns a data code such as "needs_source_check" into "Needs source check".
    def humanize(input)
      text = input.to_s.tr("_", " ").strip.gsub(/\bocr\b/i, "OCR")
      text.empty? ? text : text[0].upcase + text[1..]
    end
  end
end

Liquid::Template.register_filter(Jekyll::StringFilters)