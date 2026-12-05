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
  end
end
