require "./spec_helper"

describe "Lipgloss parity: writer/query APIs" do
  it "supports print family APIs" do
    io = IO::Memory.new
    previous = Lipgloss.writer
    begin
      Lipgloss.writer = io
      Lipgloss.print("a", 1)
      Lipgloss.println("x", "y")
      Lipgloss.printf("%s-%d", "q", 7)
      io.to_s.should eq("a1x y\nq-7")
    ensure
      Lipgloss.writer = previous
    end
  end

  it "supports fprint family and sprint family APIs" do
    io = IO::Memory.new
    Lipgloss.fprint(io, "foo", 2)
    Lipgloss.fprintln(io, "a", "b")
    Lipgloss.fprintf(io, "%s:%d", "z", 9)
    io.to_s.should eq("foo2a b\nz:9")

    Lipgloss.sprint("a", 1).should eq("a1")
    Lipgloss.sprintln("a", "b").should eq("a b\n")
    Lipgloss.sprintf("%s:%d", "x", 3).should eq("x:3")
  end

  it "provides background query compatibility APIs" do
    input = IO::Memory.new("\e]11;rgb:1a/2b/3c\a")
    output = IO::Memory.new
    parsed = Lipgloss.background_color(input, output)
    parsed.should eq(Lipgloss::Color.rgb(0x1a, 0x2b, 0x3c))
    output.to_s.should eq(Lipgloss::BACKGROUND_QUERY)

    Lipgloss.has_dark_background(IO::Memory.new("\e]11;rgb:ff/ff/ff\a"), IO::Memory.new).should be_false
    Lipgloss.has_dark_background(IO::Memory.new("\e]11;rgb:00/00/00\a"), IO::Memory.new).should be_true
  end
end

private class ChunkedIO < IO
  def initialize(@chunks : Array(Bytes))
    @index = 0
    @offset = 0
  end

  def read(slice : Bytes) : Int32
    return 0 if @index >= @chunks.size

    chunk = @chunks[@index]
    count = Math.min(chunk.size - @offset, slice.size)
    slice[0, count].copy_from(chunk[@offset, count])
    @offset += count
    if @offset >= chunk.size
      @index += 1
      @offset = 0
    end
    count
  end

  def write(slice : Bytes) : Nil
  end
end

private class TimeoutIO < IO
  def read(slice : Bytes) : Int32
    raise IO::TimeoutError.new("query timed out")
  end

  def write(slice : Bytes) : Nil
  end
end

describe "Lipgloss parity: terminal query loop" do
  it "sends the OSC 11 request together with a DA1 request" do
    output = IO::Memory.new
    Lipgloss.background_color(IO::Memory.new("\e]11;rgb:1a/2b/3c\a"), output)
    output.to_s.should eq("\e]11;?\a\e[c")
  end

  it "reassembles a response split across reads" do
    response = "\e]11;rgb:1a/2b/3c\a"
    chunks = [] of Bytes
    index = 0
    while index < response.size
      chunk = response[index, Math.min(4, response.size - index)]
      chunks << chunk.to_slice.dup
      index += 4
    end
    input = ChunkedIO.new(chunks)
    Lipgloss.background_color(input, IO::Memory.new).should eq(Lipgloss::Color.rgb(0x1a, 0x2b, 0x3c))
  end

  it "stops reading when the terminal answers DA1 instead of OSC 11" do
    input = ChunkedIO.new(["\e[?1;2c".to_slice])
    Lipgloss.background_color(input, IO::Memory.new).should eq(Lipgloss::Color::BLACK)
  end

  it "stops after the DA1 response that follows a background color reply" do
    input = IO::Memory.new("\e]11;rgb:ff/ff/ff\a\e[?1;2c")
    Lipgloss.has_dark_background(input, IO::Memory.new).should be_false
  end

  it "falls back when the query times out" do
    Lipgloss.background_color(TimeoutIO.new, IO::Memory.new).should eq(Lipgloss::Color::BLACK)
  end
end
