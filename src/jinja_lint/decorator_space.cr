module JinjaLint
  # Shared check for the two "single space inside the delimiters" rules: S4 for
  # `{% %}` statements and S1 for `{{ }}` expressions.
  #
  # Whitespace-trim markers belong to the delimiter (`{%- if x -%}` is
  # `{% if x %}` plus trimming), so callers pass `Segment#body`, which has them
  # removed. Exactly one space is wanted on each side of the tag body. A tag
  # whose inner whitespace holds a tab is left to S5, which owns tabs, and an
  # empty or whitespace-only tag is S0's finding.
  module DecoratorSpace
    # The byte offsets, in the template, of the positions where a single space is
    # missing: at most one per side. A missing leading space is reported at the
    # tag body's first byte; a missing trailing space at the first byte after the
    # body's last one, which is the closer's first byte.
    def self.violations(body : String, offset : Int32) : Array(Int32)
      size = body.bytesize
      return [] of Int32 if size == 0

      start = 0
      while start < size && body.byte_at(start).unsafe_chr.whitespace?
        start += 1
      end
      stop = size
      while stop > start && body.byte_at(stop - 1).unsafe_chr.whitespace?
        stop -= 1
      end
      # `{% %}` has no content to separate from its delimiters; that is S0's.
      return [] of Int32 if start == stop

      found = [] of Int32
      leading = body.byte_slice(0, start)
      found << offset unless leading == " " || leading.includes?('\t')
      trailing = body.byte_slice(stop, size - stop)
      found << offset + stop unless trailing == " " || trailing.includes?('\t')
      found
    end
  end
end
