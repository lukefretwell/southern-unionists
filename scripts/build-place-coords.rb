#!/usr/bin/env ruby
# Builds _data/place_coords.json, the map positions for places in people's
# records, from the Census Bureau's gazetteer files saved in data/source/
# (see data/source/MANIFEST.md). Reads only those saved files; it never
# downloads anything.
#
#   ruby scripts/build-place-coords.rb
#
# Output: { "states": { "Alabama": [lat, lng] },
#           "counties": { "Alabama|Morgan County": [lat, lng] },
#           "places": { "Alabama|Huntsville": [lat, lng] } }
# A state's point is the average of its counties' points.
require "json"

ROOT = File.expand_path("..", __dir__)
SOURCE = File.join(ROOT, "data", "source")
COUNTIES = File.join(SOURCE, "2024_Gaz_counties_national.zip")
PLACES = File.join(SOURCE, "2024_Gaz_place_national.zip")

STATES = {
  "AL" => "Alabama", "AK" => "Alaska", "AZ" => "Arizona", "AR" => "Arkansas", "CA" => "California",
  "CO" => "Colorado", "CT" => "Connecticut", "DE" => "Delaware", "DC" => "District of Columbia",
  "FL" => "Florida", "GA" => "Georgia", "HI" => "Hawaii", "ID" => "Idaho", "IL" => "Illinois",
  "IN" => "Indiana", "IA" => "Iowa", "KS" => "Kansas", "KY" => "Kentucky", "LA" => "Louisiana",
  "ME" => "Maine", "MD" => "Maryland", "MA" => "Massachusetts", "MI" => "Michigan", "MN" => "Minnesota",
  "MS" => "Mississippi", "MO" => "Missouri", "MT" => "Montana", "NE" => "Nebraska", "NV" => "Nevada",
  "NH" => "New Hampshire", "NJ" => "New Jersey", "NM" => "New Mexico", "NY" => "New York",
  "NC" => "North Carolina", "ND" => "North Dakota", "OH" => "Ohio", "OK" => "Oklahoma", "OR" => "Oregon",
  "PA" => "Pennsylvania", "RI" => "Rhode Island", "SC" => "South Carolina", "SD" => "South Dakota",
  "TN" => "Tennessee", "TX" => "Texas", "UT" => "Utah", "VT" => "Vermont", "VA" => "Virginia",
  "WA" => "Washington", "WV" => "West Virginia", "WI" => "Wisconsin", "WY" => "Wyoming",
}.freeze

def rows(zip)
  abort "Missing #{zip}. See data/source/MANIFEST.md." unless File.exist?(zip)
  text = IO.popen(["unzip", "-p", zip], &:read).force_encoding("UTF-8")
  lines = text.lines.map { |l| l.chomp.split("\t").map(&:strip) }
  header = lines.shift
  lines.map { |l| header.zip(l).to_h }
end

def point(row)
  [row["INTPTLAT"].to_f.round(4), row["INTPTLONG"].to_f.round(4)]
end

counties = {}
by_state = Hash.new { |h, k| h[k] = [] }
rows(COUNTIES).each do |r|
  state = STATES[r["USPS"]] or next
  counties["#{state}|#{r['NAME']}"] = point(r)
  by_state[state] << point(r)
end

states = by_state.transform_values do |pts|
  [(pts.sum(&:first) / pts.size).round(4), (pts.sum(&:last) / pts.size).round(4)]
end

# "Huntsville city" => "Huntsville"; "Nashville-Davidson metropolitan
# government (balance)" => "Nashville-Davidson" and "Nashville".
places = {}
rows(PLACES).each do |r|
  state = STATES[r["USPS"]] or next
  name = r["NAME"].sub(/\s*\(.*\)\z/, "").sub(/\s+CDP\z/, "").sub(/(\s+[a-z][a-z ]*)+\z/, "").strip
  [name, name.split("-").first].uniq.each { |n| places["#{state}|#{n}"] ||= point(r) }
end

out = { "source" => "U.S. Census Bureau 2024 Gazetteer Files", "states" => states.sort.to_h,
        "counties" => counties.sort.to_h, "places" => places.sort.to_h }
File.write(File.join(ROOT, "_data", "place_coords.json"), JSON.generate(out))
puts "#{states.size} states, #{counties.size} counties, #{places.size} places"
