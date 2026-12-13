#!/usr/bin/env ruby
# Marks roster records that are the same man as another record. A merged
# record gets merged_into (the record kept) and merge_note; the site hides
# it and lists it on the kept record's page. Reads and writes the local
# data file only.
#
#   ruby scripts/merge-records.rb
require "json"

DATA = File.expand_path("../_data/1st-alabama-cavalry-roster-open-media.json", __dir__)

MERGES = []

# William Erby Fretwell, Company G: merged on request, 2026-12-12. The
# roster prints him as "Esby" (a misread of Erby), with the same company,
# enlistment, muster and rank as his profile. The "Wm. W." entry shares the
# company and dates but gives Blount County and age 42 where his profile
# gives Winston County and 38.
MERGES << ["fac-0394", "fac-supp-1621", "Merged on request: same man as William Erby Fretwell (\"Esby\" is a misread of Erby)."]
MERGES << ["fac-0395", "fac-supp-1621", "Merged on request: same man as William Erby Fretwell. This entry gives Blount County and age 42; his profile gives Winston County and 38."]

# The roster page from Montgomery to Morris was entered twice, from two
# scan readings: fac-0894 to fac-0913 repeat fac-0849 to fac-0868.
(0..19).each do |i|
  MERGES << ["fac-0#{894 + i}", "fac-0#{849 + i}", "Second copy of a roster page entered twice (Montgomery to Morris)."]
end

data = JSON.parse(File.read(DATA))
by_id = data["roster"].to_h { |r| [r["id"], r] }
MERGES.each do |from, to, note|
  abort "Unknown record #{from} or #{to}" unless by_id[from] && by_id[to]
  by_id[from]["merged_into"] = to
  by_id[from]["merge_note"] = note
end
File.write(DATA, JSON.pretty_generate(data))
puts "#{MERGES.size} records merged"
