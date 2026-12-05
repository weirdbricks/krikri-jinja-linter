module JinjaLint
  # One template under lint: its path (as given on the command line or found
  # while walking a directory) and its full text.
  struct Source
    getter path : String
    getter text : String
    getter lines : Array(String)

    def initialize(@path : String, @text : String)
      @lines = @text.lines
    end

    def line_count : Int32
      @lines.size
    end

    # 1-based line and column of a byte offset in the text. Columns count bytes,
    # which is what a source-text rule has when it finds a character.
    def line_column(offset : Int32) : {Int32, Int32}
      line = 1
      column = 1
      limit = offset < @text.bytesize ? offset : @text.bytesize
      index = 0
      while index < limit
        if @text.byte_at(index).unsafe_chr == '\n'
          line += 1
          column = 1
        else
          column += 1
        end
        index += 1
      end
      {line, column}
    end
  end
end
