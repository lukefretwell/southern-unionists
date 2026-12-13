# Reads one printed entry of the Alabama Tories roster ("STEELE, GEORGE D.,
# pvt. H. en. 2-10-65, Stevenson, Ala., 3 yrs., MI 2-13-65, Nashville.
# b. Jackson Co., Ala., 18, farmer. MO 10-20-65, Huntsville.") into the
# fields the roster JSON uses. Used by scripts/split-joined-entries.rb.
module RosterEntryParser
  # A printed rank: an optional grade ("Ist" is the scan's "1st") and a
  # title. Ranks with no grade keep their plain name.
  GRADE = /(?:1st|Ist|2d|2nd|3d|3rd|[4-8]th|com\.|qm\.|q\.\s?m\.|hosp\.|c\.)/
  TITLE = /(?:pvt|pwt|corp|sgt|lt|It|capt|maj|col|bugler|teamster|undercook|cook|farrier|saddler|wagoner|blacksmith|musician|steward)/
  RANK_RE = /(?:#{GRADE}\s*)?#{TITLE}\b\.?/i
  TITLES = {
    "pvt" => "Private", "pwt" => "Private", "corp" => "Corporal", "sgt" => "Sergeant", "lt" => "Lieutenant",
    "it" => "Lieutenant", "capt" => "Captain", "maj" => "Major", "col" => "Colonel", "bugler" => "Bugler",
    "teamster" => "Teamster", "undercook" => "Undercook", "cook" => "Cook", "farrier" => "Farrier",
    "saddler" => "Saddler", "wagoner" => "Wagoner", "blacksmith" => "Blacksmith", "musician" => "Musician",
    "steward" => "Steward",
  }.freeze

  def self.rank_name(token)
    t = token.downcase.delete(".").squeeze(" ").strip
    title = TITLES[t.split.last]
    return nil unless title
    return "First Lieutenant" if title == "Lieutenant" && t =~ /\A(1st|ist)/
    return "Second Lieutenant" if title == "Lieutenant" && t =~ /\A(2d|2nd)/
    return "Commissary Sergeant" if title == "Sergeant" && t.start_with?("com")
    return "Quartermaster Sergeant" if title == "Sergeant" && t =~ /\Aq/
    return "First Sergeant" if title == "Sergeant" && t =~ /\A(1st|ist)/

    title
  end

  DATE = /\d{1,2}-\d{1,2}-\d{2}/
  EVENTS = { "MO" => "mustered_out", "KIA" => "killed_in_action", "d." => "death", "des." => "desertion",
             "POW" => "captured", "WIA" => "wounded_in_action" }.freeze
  EVENT_RE = /(?<![A-Za-z])(MO|KIA|d\.|des\.|POW|WIA)\s+(#{DATE})/

  module_function

  def iso(us)
    m, d, y = us.split("-").map(&:to_i)
    format("18%02d-%02d-%02d", y, m, d)
  end

  # "STEMBERG [STERNBERG] [STEMBURG], PHILLIP A." -> "Phillip A. Stemberg [Sternberg] [Stemburg]"
  # nil when the scan garbled the name (an unclosed bracket).
  def name_from(head)
    return nil if head.count("[") != head.count("]")

    surname, given = head.split(/,\s*(?![^\[]*\])/, 2)
    cap = ->(s) { s.to_s.gsub(/[A-Za-z][A-Za-z'’]*/) { |w| w.length == 1 ? w.upcase : w[0].upcase + w[1..].downcase } }
    given = cap.call(given).delete(",").squeeze(" ").strip
    suffix = given.sub!(/\s*\bJr\.?\z/i, "") ? " Jr." : ""
    "#{given.strip} #{cap.call(surname).strip}#{suffix}".squeeze(" ")
  end

  def clean_place(text)
    text.to_s.strip.sub(/\A[,.\s_]+/, "").sub(/[.,]\s*\z/, "").strip
  end

  def parse(text)
    out = { "service_events" => [] }
    # The name: letters, initials and bracketed variants only, no dates,
    # column marks or "en." from further along the entry.
    m = text.match(/\A(?<name>[A-Z][^0-9|§}{\/]{2,70}?),?\s+(?<ranks>#{RANK_RE}(?:[,.]?\s*#{RANK_RE})*)[,.]?\s+(?<co>[A-M])\./)
    return nil unless m && m[:name] !~ /\b(?:en|MI|MO|b)\.\s/ && m[:name].count(",") <= 2

    out["head"] = m[:name]
    ranks = m[:ranks].scan(RANK_RE).map { |r| rank_name(r) }.compact
    out["rank_in"] = ranks.first
    out["rank_out"] = ranks.last if ranks.size > 1 && ranks.last != ranks.first
    out["company"] = m[:co]
    rest = text[m.end(0)..]

    if (e = rest.match(/en\.\s+(#{DATE}),\s*(.*?)(?:,\s*\d+\s*(?:yrs?|mos?)\.?|,\s*MI\s|\.\s+(?:MI|b\.)|\z)/))
      out["enlistment"] = { "date" => iso(e[1]), "place_as_transcribed" => clean_place(e[2]) }
    end
    if (e = rest.match(/MI\s+(#{DATE}),?\s*(.*?)(?:\.\s+|,\s+b\.|\z)/))
      out["muster_in"] = { "date" => iso(e[1]), "place_as_transcribed" => clean_place(e[2].sub(/\A_\s*/, "")) }
    end
    if (b = rest.match(/b\.\s+(.+?),\s*(\d{1,2}),\s*([a-z][a-z ,'-]*?)\./))
      out["birthplace_as_transcribed"] = clean_place(b[1])
      out["age_at_enlistment"] = b[2].to_i
      out["occupation_as_transcribed"] = b[3].strip
    elsif (a = rest.match(/\.\s+(\d{1,2})\.(?:\s|\z)/))
      out["age_at_enlistment"] = a[1].to_i
    end

    matches = rest.to_enum(:scan, EVENT_RE).map { Regexp.last_match }
    matches.each_with_index do |em, i|
      stop = matches[i + 1] ? matches[i + 1].begin(0) : rest.length
      tail = rest[em.end(0)...stop].sub(/\A,\s*/, "")
      # Stop at the next sentence, but not inside "N. C." or "St. Clair".
      tail = tail.split(/\.\s+(?=[A-Z][A-Za-z]{2,}(?!\.)|\d)/).first.to_s
      out["service_events"] << { "event_type" => EVENTS[em[1]], "date" => iso(em[2]), "place_as_transcribed" => clean_place(tail.sub(/,\s*\z/, "")) }
    end
    out["source_date_strings"] = text.scan(DATE)
    out
  end
end
