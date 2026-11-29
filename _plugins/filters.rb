module Jekyll
  module StringFilters
    def unix_to_date(input)
      Time.at(input / 1000).strftime("%B %d, %Y")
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
  end
end

Liquid::Template.register_filter(Jekyll::StringFilters)