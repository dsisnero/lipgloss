require "../../../src/lipgloss"

# Upstream: examples/table/mindy — the 256-colour palette rendered as label and
# swatch column pairs behind a hidden border.

row_length = 12

make_row = ->(start : Int32, finish : Int32) {
  row = [] of String
  i = start
  while i <= finish
    row << i.to_s
    row << ""
    i += 1
  end
  while row.size < row_length
    row << ""
  end
  row
}

make_empty_row = -> { make_row.call(0, -1) }

label_style = Lipgloss::Style.new.width(3).align(Lipgloss::Position::Right)
swatch_style = Lipgloss::Style.new.width(6)

data = [] of Array(String)
i = 0
while i < 13
  data << make_row.call(i, i + 5)
  i += 8
end
data << make_empty_row.call
i = 6
while i < 15
  data << make_row.call(i, i + 1)
  i += 8
end
data << make_empty_row.call
i = 16
while i < 231
  data << make_row.call(i, i + 5)
  i += 6
end
data << make_empty_row.call
i = 232
while i < 256
  data << make_row.call(i, i + 5)
  i += 6
end

t = Lipgloss::StyleTable::Table.new
  .border(Lipgloss::Border.hidden)
  .rows(data)
  .style_func(->(row : Int32, col : Int32) {
    color = Lipgloss.color(data[row][col - col % 2])
    if col % 2 == 0
      label_style.foreground(color)
    else
      swatch_style.background(color)
    end
  })

Lipgloss.println(t.render)
