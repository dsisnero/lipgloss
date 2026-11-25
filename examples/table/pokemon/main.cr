require "../../../src/lipgloss"

# Upstream: examples/table/pokemon — a width-constrained table of the first 28
# Pokémon, with type-coloured cells and a highlighted selected row.

base_style = Lipgloss::Style.new.padding(0, 1)
header_style = base_style.foreground(Lipgloss.color("252")).bold(true)
selected_style = base_style.foreground(Lipgloss.color("#01BE85")).background(Lipgloss.color("#00432F"))
type_colors = {
  "Bug"      => Lipgloss.color("#D7FF87"),
  "Electric" => Lipgloss.color("#FDFF90"),
  "Fire"     => Lipgloss.color("#FF7698"),
  "Flying"   => Lipgloss.color("#FF87D7"),
  "Grass"    => Lipgloss.color("#75FBAB"),
  "Ground"   => Lipgloss.color("#FF875F"),
  "Normal"   => Lipgloss.color("#929292"),
  "Poison"   => Lipgloss.color("#7D5AFC"),
  "Water"    => Lipgloss.color("#00E2C7"),
}
dim_type_colors = {
  "Bug"      => Lipgloss.color("#97AD64"),
  "Electric" => Lipgloss.color("#FCFF5F"),
  "Fire"     => Lipgloss.color("#BA5F75"),
  "Flying"   => Lipgloss.color("#C97AB2"),
  "Grass"    => Lipgloss.color("#59B980"),
  "Ground"   => Lipgloss.color("#C77252"),
  "Normal"   => Lipgloss.color("#727272"),
  "Poison"   => Lipgloss.color("#634BD0"),
  "Water"    => Lipgloss.color("#439F8E"),
}

headers = ["#", "Name", "Type 1", "Type 2", "Japanese", "Official Rom."]
data = [
  ["1", "Bulbasaur", "Grass", "Poison", "フシギダネ", "Fushigidane"],
  ["2", "Ivysaur", "Grass", "Poison", "フシギソウ", "Fushigisou"],
  ["3", "Venusaur", "Grass", "Poison", "フシギバナ", "Fushigibana"],
  ["4", "Charmander", "Fire", "", "ヒトカゲ", "Hitokage"],
  ["5", "Charmeleon", "Fire", "", "リザード", "Lizardo"],
  ["6", "Charizard", "Fire", "Flying", "リザードン", "Lizardon"],
  ["7", "Squirtle", "Water", "", "ゼニガメ", "Zenigame"],
  ["8", "Wartortle", "Water", "", "カメール", "Kameil"],
  ["9", "Blastoise", "Water", "", "カメックス", "Kamex"],
  ["10", "Caterpie", "Bug", "", "キャタピー", "Caterpie"],
  ["11", "Metapod", "Bug", "", "トランセル", "Trancell"],
  ["12", "Butterfree", "Bug", "Flying", "バタフリー", "Butterfree"],
  ["13", "Weedle", "Bug", "Poison", "ビードル", "Beedle"],
  ["14", "Kakuna", "Bug", "Poison", "コクーン", "Cocoon"],
  ["15", "Beedrill", "Bug", "Poison", "スピアー", "Spear"],
  ["16", "Pidgey", "Normal", "Flying", "ポッポ", "Poppo"],
  ["17", "Pidgeotto", "Normal", "Flying", "ピジョン", "Pigeon"],
  ["18", "Pidgeot", "Normal", "Flying", "ピジョット", "Pigeot"],
  ["19", "Rattata", "Normal", "", "コラッタ", "Koratta"],
  ["20", "Raticate", "Normal", "", "ラッタ", "Ratta"],
  ["21", "Spearow", "Normal", "Flying", "オニスズメ", "Onisuzume"],
  ["22", "Fearow", "Normal", "Flying", "オニドリル", "Onidrill"],
  ["23", "Ekans", "Poison", "", "アーボ", "Arbo"],
  ["24", "Arbok", "Poison", "", "アーボック", "Arbok"],
  ["25", "Pikachu", "Electric", "", "ピカチュウ", "Pikachu"],
  ["26", "Raichu", "Electric", "", "ライチュウ", "Raichu"],
  ["27", "Sandshrew", "Ground", "", "サンド", "Sand"],
  ["28", "Sandslash", "Ground", "", "サンドパン", "Sandpan"],
]

capitalize_headers = ->(values : Array(String)) do
  values.map!(&.upcase)
  values
end

t = Lipgloss::StyleTable::Table.new
  .border(Lipgloss::Border.normal)
  .border_style(Lipgloss::Style.new.foreground(Lipgloss.color("238")))
  .headers(capitalize_headers.call(headers))
  .width(80)
  .rows(data)
  .style_func(->(row : Int32, col : Int32) {
    even = row % 2 == 0

    if row == Lipgloss::StyleTable::HEADER_ROW
      header_style
    elsif data[row][1] == "Pikachu"
      selected_style
    elsif col == 2 || col == 3 # Type 1 + 2
      colors = even ? dim_type_colors : type_colors
      base_style.foreground(colors[data[row][col]]?)
    elsif even
      base_style.foreground(Lipgloss.color("245"))
    else
      base_style.foreground(Lipgloss.color("252"))
    end
  })

Lipgloss.println(t.render)
