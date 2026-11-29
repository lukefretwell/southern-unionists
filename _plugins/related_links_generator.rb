module Jekyll
  class RelatedLinksGenerator < Generator
    safe true
    priority :lowest

    def generate(site)
      units = site.data["units"] || []

      site.pages.each do |page|
        unit_slugs = page.data["units"]
        next unless unit_slugs.is_a?(Array) && !unit_slugs.empty?

        related = page.data["related"] || []
        existing_links = related.map { |r| r["link"] }

        unit_slugs.each do |slug|
          unit = units.find { |u| u["url"] == slug }
          next unless unit

          link = "/units/#{slug}"
          next if existing_links.include?(link)

          related << { "name" => unit["name"], "link" => link }
          existing_links << link
        end

        page.data["related"] = related unless related.empty?
      end
    end
  end
end
