#!/usr/bin/env ruby
# Proposes a clean name for every roster record and writes it to the
# record's name_candidate field, leaving name (as printed) untouched. Also
# writes data/name-review.md: every change and why, misread names to
# approve, and possible duplicate records. Reads and writes local files only.
#
#   ruby scripts/propose-names.rb
#
# Applied automatically:
#   - names run together with the rest of the scanned line are rebuilt
#     from the printed "SURNAME, GIVEN" entry
#   - names printed last-name-first ("Ripley Francis M.") are put in order
#   - other spellings in brackets ("Blalock [Blaylock]") move out of the
#     name (the site shows them as "Also spelled")
#   - abbreviated first names: Wm. (and its misreads Wo., Wmm., Wom., Wn.,
#     Won.) to William; Geo., Chas., Thos. (Tuos.), Rost.
#   - Mc names capitalized (Mcdonald to McDonald)
#   - "Or" between choices lowercased ("Wiley L. or S. Johnson")
#   - doubled periods ("Wm..") made single
# Scan misreads from the MISREADS list (Davip to David, Moopy to Moody) go
# in name_verified once approved (see NOT_APPROVED). Cut-off names and
# possible duplicates are only listed.
require "json"

ROOT = File.expand_path("..", __dir__)
DATA = File.join(ROOT, "_data", "1st-alabama-cavalry-roster-open-media.json")
REPORT = File.join(ROOT, "data", "name-review.md")

ABBREVIATIONS = {
  "Wm." => "William", "Wo." => "William", "Wmm." => "William", "Wom." => "William",
  "Wn." => "William", "Won." => "William", "Geo." => "George", "Chas." => "Charles",
  "Thos." => "Thomas", "Tuos." => "Thomas", "Rost." => "Robert",
}.freeze

def title_words(text)
  text.split(/\s+/).map(&:capitalize).join(" ")
end

def mc(text)
  text.gsub(/\bMc([a-z])/) { "Mc#{Regexp.last_match(1).upcase}" }
end

def propose(rec)
  name = rec["name"].to_s.strip
  printed = (rec["source_transcription"] || "").strip
  reasons = []
  flags = []

  # Run together with the rest of the scanned line.
  if name.include?(",") || name.match?(/\d/)
    surname, given = printed.split(",").map(&:strip)
    surname = surname.to_s.gsub(/\[[^\]]*\]/, "").strip
    if surname.match?(/\A[A-Za-z'][A-Za-z' ]*\z/) && given.to_s.match?(/\A[A-Za-z][A-Za-z. ]*\z/)
      name = "#{title_words(given)} #{title_words(surname)}"
      reasons << "rebuilt from the printed entry"
    else
      flags << "no readable name in the scan"
      return ["Unreadable name (record #{rec['id']})", reasons, flags]
    end
  end

  # Printed last name first, with no comma.
  first_printed = printed.sub(/\A[^A-Za-z]+/, "").split.first.to_s
  words = name.split
  bare = name.gsub(/\s*\[[^\]]*\]/, "").split
  if first_printed.downcase == words.first.to_s.downcase && !first_printed.end_with?(",")
    if first_printed.match?(/\A[a-z]/) || %w[ock].include?(first_printed.downcase)
      flags << "name looks cut off in the scan"
    elsif bare.size >= 2
      name = (words[1..] + [words.first]).join(" ")
      reasons << "printed last name first"
    end
  end

  # Other spellings in brackets.
  if name.include?("[")
    flags << "letters in brackets inside the name" if name.match?(/\w\[[^\]]*\]\w/)
    name = name.gsub(/\s*\[[^\]]*\]/, "")
    reasons << "other spellings moved out of the name"
  end

  fixed = name.gsub(/\.{2,}/, ".")
  reasons << "extra period removed" if fixed != name
  name = fixed

  # Abbreviated first and middle names (never the surname).
  parts = name.split
  parts[0...-1] = parts[0...-1].map do |w|
    if ABBREVIATIONS.key?(w)
      reasons << "#{w} to #{ABBREVIATIONS[w]}"
      ABBREVIATIONS[w]
    else
      w
    end
  end
  name = parts.join(" ")

  fixed = mc(name)
  reasons << "Mc capitalized" if fixed != name
  name = fixed

  fixed = name.gsub(/\bOr\b/, "or")
  reasons << "Or lowercased" if fixed != name
  name = fixed

  [name.squeeze(" ").strip, reasons.uniq, flags]
end

# Scan misreads found by reading the names by hand: the scan often reads
# "d" as "p", "h" as "u" and doubles letters. Suggestions only; they change
# real names, so each needs approval. Period spellings (Matthew, Jessee,
# Issac, Ephraim) are not misreads and are left alone.
MISREADS = {
  "Davip" => "David", "Davipd" => "David", "Davin" => "David", "Hucu" => "Hugh", "Hugu" => "Hugh",
  "Huch" => "Hugh", "Euisua" => "Elisha", "Epmund" => "Edmund", "Hanpdy" => "Handy",
  "Holuanp" => "Holland", "Howarp" => "Howard", "Hupson" => "Hudson", "Josiau" => "Josiah",
  "Noau" => "Noah", "Noauw" => "Noah", "Ricnarp" => "Richard", "Ricuarp" => "Richard",
  "Ricarp" => "Richard", "Tuomas" => "Thomas", "Morpecal" => "Mordecai", "Younc" => "Young",
  "Frrancis" => "Francis", "Rosbert" => "Robert", "Robertt" => "Robert", "Robeert" => "Robert",
  "Roberrt" => "Robert", "Thommas" => "Thomas", "Jacos" => "Jacob", "Heenry" => "Henry",
  "Hrnry" => "Henry", "Egber" => "Egbert", "Mites" => "Miles", "Smitu" => "Smith",
  "Beearp" => "Beard", "Boyp" => "Boyd", "Forp" => "Ford", "Forpd" => "Ford", "Goop" => "Good",
  "Gopdsey" => "Godsey", "Warp" => "Ward", "Woop" => "Wood", "Woops" => "Woods",
  "Moopy" => "Moody", "Harpy" => "Hardy", "Dopson" => "Dodson", "Dopp" => "Dodd",
  "Murpock" => "Murdock", "Norwoop" => "Norwood", "Norrwoop" => "Norwood",
  "Woopdham" => "Woodham", "Woopruff" => "Woodruff", "Linpsty" => "Lindsey",
  "Lockharpt" => "Lockhart", "McDonatp" => "McDonald", "Coopeer" => "Cooper",
  "Morpphis" => "Morphis", "Murpphy" => "Murphy", "Murpuy" => "Murphy", "Bolping" => "Bolding",
  "Bolpiing" => "Bolding", "Epwarbs" => "Edwards", "Hype" => "Hyde", "Ropcers" => "Rodgers",
  "Hoop" => "Hood",
}.freeze

# Misread fixes approved on 2026-12-12: every MISREADS entry except these,
# which may be real names. An approved fix goes in name_verified (the
# proposed name with the fix applied), which the site shows first.
NOT_APPROVED = %w[Hoop].freeze

source = File.read(DATA)
data = JSON.parse(source)
roster = data["roster"]

changes = []
flagged = []
roster.each do |rec|
  name, reasons, flags = propose(rec)
  rec["name_candidate"] = name
  changes << [rec, name, reasons] if name != rec["name"]
  flagged << [rec, name, flags] if flags.any?
end

suggestions = []
roster.each do |rec|
  w = rec["name_candidate"].split
  next if rec["name_candidate"].start_with?("Unreadable")

  w.each_with_index do |word, i|
    next unless MISREADS.key?(word)

    part = i.zero? ? "first name" : (i == w.size - 1 ? "surname" : "middle name")
    suggestions << [rec, part, word, MISREADS[word]]
  end
end

approved = 0
roster.each do |rec|
  words = rec["name_candidate"].split
  next unless words.any? { |w| MISREADS.key?(w) && !NOT_APPROVED.include?(w) }

  rec["name_verified"] = words.map { |w| NOT_APPROVED.include?(w) ? w : MISREADS.fetch(w, w) }.join(" ")
  rec["name_review_status"] = "misread_fix_approved"
  approved += 1
end

dupes = roster.reject { |r| r["merged_into"] }.group_by { |r| [r["name_candidate"], r["company"]] }.select { |_, list| list.size > 1 }

File.write(DATA, JSON.pretty_generate(data))

counts = Hash.new(0)
changes.each { |_, _, reasons| reasons.each { |r| counts[r.sub(/\A\S+ to /, "abbreviation to ")] += 1 } }
out = +"# Name review\n\n"
out << "Built by `scripts/propose-names.rb`. Proposed names are in each record's\n"
out << "`name_candidate`; the printed `name` is unchanged. Approved names go in\n"
out << "`name_verified`, which the site shows first.\n\n"
out << "## Summary\n\n"
out << "- #{changes.size} of #{roster.size} names changed automatically.\n"
counts.sort_by { |_, n| -n }.each { |r, n| out << "- #{n}: #{r}\n" }
out << "- #{suggestions.size} likely misreads listed; #{approved} records fixed in name_verified.\n"
out << "- #{flagged.size} names flagged.\n"
out << "- #{dupes.size} possible duplicate records.\n\n"
out << "## Likely misreads\n\n"
out << "Approved on 2026-12-12 and written to `name_verified` (#{approved} records), except #{NOT_APPROVED.join(', ')}.\n\n"
out << "| # | Record | Name now | Part | Suggested |\n| --- | --- | --- | --- | --- |\n"
suggestions.each_with_index do |(rec, part, from, to), i|
  out << "| #{i + 1} | #{rec['id']} | #{rec['name_candidate']} | #{part} | #{from} to #{to} |\n"
end
out << "\n## Flagged\n\n| Record | Printed | Proposed | Why |\n| --- | --- | --- | --- |\n"
flagged.each { |rec, name, flags| out << "| #{rec['id']} | #{rec['name'].gsub('|', '/')} | #{name} | #{flags.join('; ')} |\n" }
out << "\n## Possible duplicates\n\nSame proposed name in the same company, leaving out records already merged\n(`scripts/merge-records.rb`). One man may be listed twice.\n\n"
out << "| Name | Company | Records |\n| --- | --- | --- |\n"
dupes.each { |(name, company), list| out << "| #{name} | #{company} | #{list.map { |r| r['id'] }.join(', ')} |\n" }
out << "\n## Every automatic change\n\n| Record | Printed | Proposed | Why |\n| --- | --- | --- | --- |\n"
changes.each { |rec, name, reasons| out << "| #{rec['id']} | #{rec['name'].gsub('|', '/')} | #{name} | #{reasons.join('; ')} |\n" }
File.write(REPORT, out)

puts "#{changes.size} changed, #{approved} misread fixes approved, #{suggestions.size} misreads listed, #{flagged.size} flagged, #{dupes.size} possible duplicates"
