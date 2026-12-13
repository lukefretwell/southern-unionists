#!/usr/bin/env ruby
# Splits roster entries that the scan ran into the entry above them back
# into records of their own. In Alabama Tories the entries are printed one
# after another; where the scan missed a line break, one record's
# source_transcription holds two soldiers ("STEELE, GEORGE D., ... MO
# 10-20-65, Huntsville. STEMBERG [STERNBERG] [STEMBURG], PHILLIP A., It.,
# capt. B. ..."), and the second soldier had no record.
#
# For each joined entry with no record of its own, this adds a record right
# after the one it was found in (id "<host id>-b", "-c"...), parsed with
# scripts/roster_entry_parser.rb, and trims the host record back to its own
# text and service events. Writes a list to data/split-entries.md.
#
# Usage: ruby scripts/split-joined-entries.rb [--dry-run]
require "json"
require_relative "roster_entry_parser"

ROSTER = File.expand_path("../_data/1st-alabama-cavalry-roster-open-media.json", __dir__)
REPORT = File.expand_path("../data/split-entries.md", __dir__)
# Spellings confirmed by the editor, by the printed head of the entry.
VERIFIED = { "STEMBERG [STERNBERG] [STEMBURG], PHILLIP A." => "Phillip A. Sternberg" }.freeze

dry = ARGV.include?("--dry-run")
raw = File.read(ROSTER)
data = JSON.parse(raw)
roster = data["roster"]

# Where the next soldier's entry starts: after ". ", an all-caps surname,
# a given name, then a rank and company that the parser can read.
def split_points(text)
  points = []
  text.to_enum(:scan, /(?<=[.)]\s)(?=[A-Z][A-Z'’]{2,}(?:\s*\[[^\]]+\])*,\s+[A-Z])/).each do
    pos = Regexp.last_match.begin(0)
    parsed = RosterEntryParser.parse(text[pos..])
    points << pos if parsed
  end
  points
end

def key(text)
  text.to_s.upcase.gsub(/[^A-Z]/, "")[0, 24]
end

def date_review(parsed)
  items = []
  items << ["enlistment.date", parsed["enlistment"]] if parsed["enlistment"]
  items << ["muster_in.date", parsed["muster_in"]] if parsed["muster_in"]
  parsed["service_events"].each_with_index { |e, i| items << ["service_events[#{i}].date", e] }
  strings = parsed["source_date_strings"]
  used = []
  list = items.map do |field, f|
    src = strings.find { |s| RosterEntryParser.iso(s) == f["date"] && !used.include?(s) }
    used << src if src
    { "field" => field, "value" => f["date"], "status" => "candidate_not_verified", "source_date_string" => src }
  end
  { "status" => "pending", "source_date_strings" => strings, "parsed_date_candidates" => list,
    "items" => list, "unmatched_source_date_strings" => strings - used }
end

def query_name(name)
  name.gsub(/\s*\[[^\]]*\]/, "").squeeze(" ").strip
end

def references(host, name)
  q = query_name(name)
  first = q.split.first
  last = q.split.last
  host["references"].map do |ref|
    r = JSON.parse(JSON.generate(ref))
    r["link_label"] = r["link_label"].sub(host["name_query"] || query_name(host["name"]), q) if r["link_label"]
    r["person_query"] = q if r.key?("person_query")
    if r["url"].to_s.include?("findagrave.com/memorial/search")
      r["url"] = "https://www.findagrave.com/memorial/search?firstname=#{first}&lastname=#{last}"
      r["link_label"] = "Search Find a Grave for #{q}"
    end
    r
  end
end

added = []
skipped = []
out = []
roster.each do |host|
  out << host
  next if host["merged_into"]

  text = host["source_transcription"].to_s
  points = split_points(text)
  next if points.empty?

  # Split only at entries that have no record yet and a readable name; any
  # other joined text stays with the entry before it.
  others = roster.reject { |r| r.equal?(host) }.map { |r| key(r["source_transcription"]) }
  kept = points.select do |p|
    rest = text[p..]
    next false if others.include?(key(rest))

    readable = RosterEntryParser.name_from(RosterEntryParser.parse(rest)["head"])
    skipped << [host["id"], rest[0, 80]] unless readable
    readable
  end
  next if kept.empty?

  new_ones = kept.each_with_index.map { |p, i| text[p...(kept[i + 1] || text.length)].strip }

  # The host keeps the text before the first joined entry it gives up.
  cut = text.index(new_ones.first)
  own = text[0...cut].strip
  host_parsed = RosterEntryParser.parse(own)
  host["source_transcription"] = own
  if host_parsed
    host["service_events"] = host_parsed["service_events"]
    host.delete("service_events") if host["service_events"].empty?
    %w[enlistment muster_in birthplace_as_transcribed occupation_as_transcribed].each do |f|
      next unless JSON.generate(host[f]).include?(new_ones.first[0, 12])

      host_parsed[f] ? host[f] = host_parsed[f] : host.delete(f)
    end
    host["date_review"] = date_review(host_parsed)
  end

  new_ones.each_with_index do |seg, i|
    parsed = RosterEntryParser.parse(seg)
    name = RosterEntryParser.name_from(parsed["head"])
    q = query_name(name)
    rec = {
      "id" => "#{host['id']}-#{('b'.ord + i).chr}",
      "name" => name,
      "unit" => host["unit"],
      "company" => parsed["company"],
      "source" => host["source"],
      "verification_status" => "needs_source_check",
      "rank_in" => parsed["rank_in"],
    }
    rec["rank_out"] = parsed["rank_out"] if parsed["rank_out"]
    %w[enlistment muster_in birthplace_as_transcribed age_at_enlistment occupation_as_transcribed].each { |f| rec[f] = parsed[f] if parsed[f] }
    rec["service_events"] = parsed["service_events"] unless parsed["service_events"].empty?
    verified = VERIFIED[parsed["head"]]
    rec.merge!(
      "references" => references(host, name),
      "research_status" => host["research_status"],
      "reference_note" => host["reference_note"],
      "name_original" => name,
      "name_candidate" => name,
      "name_verified" => verified,
      "name_review_status" => verified ? "approved_by_editor" : "pending",
      "source_transcription" => seg,
      "transcription_source" => host["transcription_source"],
      "date_review" => date_review(parsed),
      "dates_verified" => false,
      "find_a_grave" => { "search_url" => "https://www.findagrave.com/memorial/search?firstname=#{q.split.first}&lastname=#{q.split.last}",
                          "memorial_url" => nil, "cemetery" => nil, "burial_location" => nil, "status" => "search_not_yet_performed" },
      "photo_status" => "no_open_license_photo_confirmed",
      "photographs" => [],
      "data_quality_flags" => ["possible_ocr_error; verify against printed roster"],
      "split_from" => host["id"],
      "split_note" => "The scan ran this entry into the end of #{host['id']} (#{host['name']}); split back into its own record.",
    )
    out << rec
    added << [rec["id"], verified || name, host["id"], host["name"]]
  end
end

data["roster"] = out
puts "#{added.size} entries split out"
skipped.each { |sk| puts "  SKIPPED (garbled name) in #{sk[0]}: #{sk[1]}" }
added.each { |a| puts "  #{a[0]}  #{a[1]}  (from #{a[2]} #{a[3]})" }
exit if dry

File.write(ROSTER, JSON.pretty_generate(data) + (raw.end_with?("\n") ? "\n" : ""))
lines = ["# Entries split out of joined roster text", "",
         "Made by `scripts/split-joined-entries.rb`. Each soldier below was printed in Alabama Tories but the scan ran his entry into the one above, so he had no record. Check each against the printed roster.", "",
         "| New record | Name | Found inside |", "| --- | --- | --- |"]
added.each { |a| lines << "| #{a[0]} | #{a[1]} | #{a[2]} (#{a[3]}) |" }
unless skipped.empty?
  lines += ["", "Left joined, because the scan garbled the name:", ""]
  skipped.each { |sk| lines << "- #{sk[0]}: #{sk[1]}" }
end
File.write(REPORT, lines.join("\n") + "\n")
