module JinjaLint
  # Per-file rule switches, j2lint style: a Jinja comment can turn rules off for
  # the whole template it appears in.
  #
  #     {# j2lint: disable=S6 #}
  #     {# j2lint: disable=jinja-statements-no-tabs #}
  #     {# j2lint: disable=S5,S6 #}
  #
  # A comment may hold several `j2lint: disable=` directives, and each takes the
  # rule IDs or names that follow it up to whitespace, comma separated. The
  # comment does not have to be the first line: like j2lint, a directive applies
  # to the whole file, because a lint finding should not depend on where the
  # comment sits.
  module DisableDirective
    PREFIX = "j2lint: disable="

    # The rule IDs and names the template disables, in order of appearance.
    def self.disabled(text : String) : Array(String)
      disabled = [] of String
      Scanner.segments(text).each do |segment|
        next unless segment.comment?
        read(segment.text, disabled)
      end
      disabled
    end

    # One comment can hold several directives, so the scan resumes after the
    # value it just read.
    private def self.read(text : String, disabled : Array(String)) : Nil
      position = 0
      loop do
        index = text.byte_index(PREFIX, position)
        break if index.nil?
        start = index + PREFIX.bytesize
        stop = start
        while stop < text.bytesize && !text.byte_at(stop).unsafe_chr.whitespace?
          stop += 1
        end
        text.byte_slice(start, stop - start).split(',').each do |entry|
          name = entry.strip
          disabled << name unless name.empty?
        end
        position = stop
      end
    end
  end
end
