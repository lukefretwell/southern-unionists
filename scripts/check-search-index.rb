# Checks the built search index: counts entries by kind and confirms every
# address opens a page in _site. Run after a build:
#
#   ruby scripts/check-search-index.rb [_site]
#
# Exits 1 when an address has no page or an entry is missing a field.
require "json"

site = ARGV[0] || "_site"
data = JSON.parse(File.read(File.join(site, "search-index.json")))
entries = data["entries"]
names = data["kinds"].to_h { |k| [k["id"], k["name"]] }

puts "#{entries.size} entries, #{File.size(File.join(site, 'search-index.json')) / 1024} KB"
entries.group_by { |e| e["k"] }.each { |k, list| puts "  #{names.fetch(k, k)}: #{list.size}" }

opens = lambda do |h|
  path = File.join(site, h.sub(/\A\//, ""))
  File.file?(path) || File.file?(File.join(path, "index.html")) || File.file?("#{path.chomp('/')}.html")
end
broken = entries.reject { |e| e["k"] && e["n"] && e["h"] && opens.call(e["h"]) }
dupes = entries.group_by { |e| e["h"] }.select { |_, list| list.size > 1 }.keys

puts "#{broken.size} addresses with no page"
broken.first(20).each { |e| puts "  #{e['h']} (#{e['n']})" }
puts "#{dupes.size} addresses listed twice"
dupes.first(20).each { |h| puts "  #{h}" }
exit(broken.empty? && dupes.empty? ? 0 : 1)
