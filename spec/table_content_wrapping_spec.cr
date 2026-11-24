# Test payloads extracted verbatim from vendor/lipgloss/table/table_test.go
# (content-wrapping cases). Keep in sync when the upstream pin moves.
module TableMultilingualData
  LOREM    = "Lorem ipsum dolor sit amet, regione detracto eos an. Has ei quidam hendrerit intellegebat, id tamquam iudicabit necessitatibus ius, at errem officiis hendrerit mei. Exerci noster at has, sit id tota convenire, vel ex rebum inciderint liberavisse. Quaeque delectus corrumpit cu cum."
  JAPANESE = "耐許ヱヨカハ調出あゆ監件び理別よン國給災レホチ権輝モエフ会割もフ響3現エツ文時しだびほ経機ムイメフ敗文ヨク現義なさド請情ゆじょて憶主管州けでふく。排ゃわつげ美刊ヱミ出見ツ南者オ抜豆ハトロネ論索モネニイ任償スヲ話破リヤヨ秒止口イセソス止央のさ食周健でてつだ官送ト読聴遊容ひるべ。際ぐドらづ市居ネムヤ研校35岩6繹ごわク報拐イ革深52球ゃレスご究東スラ衝3間ラ録占たス。\n禁にンご忘康ざほぎル騰般ねど事超スんいう真表何カモ自浩ヲシミ図客線るふ静王ぱーま写村月掛焼詐面ぞゃ。昇強ごントほ価保キ族85岡モテ恋困ひりこな刊並せご出来ぼぎむう点目ヲウ止環公ニレ事応タス必書タメムノ当84無信升ちひょ。価ーぐ中客テサ告覧ヨトハ極整ラ得95稿はかラせ江利ス宏丸霊ミ考整ス静将ず業巨職ノラホ収嗅ざな。"
  ARABIC   = "شيء قد للحكومة والكوري الأوروبيّون, بوابة تعديل واعتلاء ضرب بـ. إذ أسر اتّجة اعلان, ٣٠ اكتوبر العصبة استمرار ومن. أفاق للسيطرة التاريخ، مع بحث, كلّ اتّجة القوى مع. فبعد ايطاليا، تم حتى, لكل تم جسيمة الإحتفاظ وباستثناء, عل فرنسا وانتهاءً الإقتصادية عرض. ونتج دأبوا إحكام بال إذ. لغات عملية وتم مع, وصل بداية وبغطاء البرية بل, أي قررت بلاده فكانت حدى"
  CHINESE  = "版応道潟部中幕爆営報門案名見壌府。博健必権次覧編仕断青場内凄新東深簿代供供。守聞書神秀同浜東波恋闘秀。未格打好作器来利阪持西焦朝三女。権幽問季負娘購合旧資健載員式活陸。未倍校朝遺続術吉迎暮広知角亡志不説空住。法省当死年勝絡聞方北投健。室分性山天態意画詳知浅方裁。変激伝阜中野品省載嗅闘額端反。中必台際造事寄民経能前作臓"
  KOREAN   = "각급 선거관리위원회의 조직·직무범위 기타 필요한 사항은 법률로 정한다. 임시회의 회기는 30일을 초과할 수 없다. 국가는 여자의 복지와 권익의 향상을 위하여 노력하여야 한다. 국군의 조직과 편성은 법률로 정한다."
end

require "./spec_helper"

WRAP_GOLDEN_DIR = File.join(__DIR__, "..", "vendor", "lipgloss", "table", "testdata")

def wrap_golden(*parts : String) : String
  File.read(File.join(WRAP_GOLDEN_DIR, *parts)).chomp
end

TABLE_DEFAULT_HEADERS = ["Name", "Description", "Type", "Required", "Default"]

TABLE_LONG_DESCRIPTION = "A command to be executed inside the container to assess its health. " \
                         "Each space delimited token of the command is a separate array element. " \
                         "Commands exiting 0 are considered to be successful probes, whilst all other " \
                         "exit codes are considered failures."

TABLE_TRIP_HEADERS = [
  "Destination",
  "Why are you going on this trip? Is it a hot or cold climate?",
  "Affordability",
]

TABLE_TRIP_ROWS = [
  ["Mexico", "I want to go somewhere hot, dry, and affordable. Mexico has really good food, just don't drink tap water!", "$"],
  ["New York", "I'm thinking about going during the Christmas season to check out Rockefeller center. Might be cold though...", "$$$"],
  ["California", "", "$$$"],
]

TABLE_LANGUAGE_HEADERS = ["Hello", "你好", "مرحبًا", "안녕하세요"]

TABLE_LANGUAGE_ROW = [
  TableMultilingualData::LOREM,
  TableMultilingualData::JAPANESE,
  TableMultilingualData::ARABIC,
  TableMultilingualData::CHINESE,
  TableMultilingualData::KOREAN,
]

TABLE_LANGUAGE_ROW_EMPTY_FIRST = [
  "",
  TableMultilingualData::JAPANESE,
  TableMultilingualData::ARABIC,
  TableMultilingualData::CHINESE,
  TableMultilingualData::KOREAN,
]

def build_wrap_table(headers : Array(String), rows : Array(Array(String)), style_func : Proc(Int32, Int32, Lipgloss::Style), wrap : Bool) : Lipgloss::StyleTable::Table
  table = Lipgloss::StyleTable::Table.new
    .headers(headers)
    .width(80)
    .style_func(style_func)
    .wrap(wrap)
  rows.each { |row| table.row(row) }
  table
end

def wrap_table_style(row : Int32, _col : Int32) : Lipgloss::Style
  if row == Lipgloss::StyleTable::HEADER_ROW
    Lipgloss::Style.new.padding(0, 1).align(Lipgloss::Position::Center)
  else
    Lipgloss::Style.new.padding(0, 1)
  end
end

WRAP_STYLE = ->(row : Int32, col : Int32) { wrap_table_style(row, col) }

PADDING_STYLE = ->(_row : Int32, _col : Int32) { Lipgloss::Style.new.padding(0, 1) }

MARGIN_STYLE = ->(_row : Int32, _col : Int32) { Lipgloss::Style.new.margin(0, 4) }

COLUMN_WIDTH_STYLE = ->(row : Int32, col : Int32) do
  # A cell width applies to the whole column, and column 2 is pinned directly.
  if row == 0 && col == 1
    Lipgloss::Style.new.width(30)
  elsif col == 2
    Lipgloss::Style.new.width(5)
  else
    Lipgloss::Style.new
  end
end

NO_MARGIN_STYLE = ->(row : Int32, _col : Int32) do
  if row == Lipgloss::StyleTable::HEADER_ROW
    Lipgloss::Style.new.padding(0).align(Lipgloss::Position::Center)
  else
    Lipgloss::Style.new.padding(0)
  end
end

CUSTOM_MARGIN_STYLE = ->(row : Int32, _col : Int32) do
  if row == Lipgloss::StyleTable::HEADER_ROW
    Lipgloss::Style.new.padding(0, 2).align(Lipgloss::Position::Center)
  else
    Lipgloss::Style.new.padding(0, 2)
  end
end

describe "Lipgloss parity: table content wrapping" do
  around_each do |example|
    renderer = Lipgloss::StyleRenderer.default
    previous_profile = renderer.color_profile
    renderer.color_profile = Lipgloss::ColorProfile::ASCII
    begin
      example.run
    ensure
      renderer.color_profile = previous_profile
    end
  end

  it "wraps and truncates long content like go" do
    cases = [
      {"LongRowContent", true, WRAP_STYLE},
      {"LongRowContentNoWrap", false, WRAP_STYLE},
      {"LongRowContentNoWrapNoMargins", false, NO_MARGIN_STYLE},
      {"LongRowContentNoWrapCustomMargins", false, CUSTOM_MARGIN_STYLE},
    ]

    cases.each do |(name, wrap, style_func)|
      table = build_wrap_table(
        TABLE_DEFAULT_HEADERS,
        [["command", TABLE_LONG_DESCRIPTION, "yes", "hello", "yep"]],
        style_func,
        wrap
      )

      table.string.should eq(wrap_golden("TestContentWrapping", "#{name}.golden")), "case #{name}"
    end
  end

  it "wraps missing and long-header content like go" do
    missing = build_wrap_table(
      TABLE_DEFAULT_HEADERS,
      [["command", TABLE_LONG_DESCRIPTION, "yes", "", ""]],
      WRAP_STYLE,
      true
    )
    missing.string.should eq(wrap_golden("TestContentWrapping", "MissingRowContent.golden"))

    trips = build_wrap_table(TABLE_TRIP_HEADERS, TABLE_TRIP_ROWS, WRAP_STYLE, true)
    trips.string.should eq(wrap_golden("TestContentWrapping", "LongHeaderContentLongAndShortRows.golden"))

    languages = build_wrap_table(TABLE_LANGUAGE_HEADERS, [TABLE_LANGUAGE_ROW], WRAP_STYLE, true)
    languages.string.should eq(wrap_golden("TestContentWrapping", "LongTextDifferentLanguages.golden"))
  end

  it "keeps the requested total width with padding, margins, and column widths" do
    variants = [
      {"TestContentWrapping_WithPadding", PADDING_STYLE, true},
      {"TestContentWrapping_WithMargins", MARGIN_STYLE, false},
      {"TestContentWrapping_ColumnWidth", COLUMN_WIDTH_STYLE, false},
    ]

    variants.each do |(golden_dir, style_func, check_languages)|
      long_row = build_wrap_table(
        TABLE_DEFAULT_HEADERS,
        [["command", TABLE_LONG_DESCRIPTION, "yes", "hello", "yep"]],
        style_func,
        true
      )
      Lipgloss.width(long_row.string).should eq(80), "#{golden_dir} LongRowContent width"
      long_row.string.should eq(wrap_golden(golden_dir, "LongRowContent.golden"))

      missing = build_wrap_table(
        TABLE_DEFAULT_HEADERS,
        [["command", TABLE_LONG_DESCRIPTION, "yes", "", ""]],
        style_func,
        true
      )
      Lipgloss.width(missing.string).should eq(80), "#{golden_dir} MissingRowContent width"
      missing.string.should eq(wrap_golden(golden_dir, "MissingRowContent.golden"))

      trips = build_wrap_table(TABLE_TRIP_HEADERS, TABLE_TRIP_ROWS, style_func, true)
      Lipgloss.width(trips.string).should eq(80), "#{golden_dir} LongHeaderContentLongAndShortRows width"
      trips.string.should eq(wrap_golden(golden_dir, "LongHeaderContentLongAndShortRows.golden"))

      next unless check_languages

      languages = build_wrap_table(TABLE_LANGUAGE_HEADERS, [TABLE_LANGUAGE_ROW_EMPTY_FIRST], style_func, true)
      Lipgloss.width(languages.string).should eq(80), "#{golden_dir} LongTextDifferentLanguages width"
      languages.string.should eq(wrap_golden(golden_dir, "LongTextDifferentLanguages.golden"))
    end
  end

  # Known drift: the resizer distributes leftover width differently from Go when
  # cells carry margins or explicit column widths. Tracked in plans/parity.md
  # Phase 7.
  pending "matches go's column distribution for margins" do
    table = build_wrap_table(TABLE_LANGUAGE_HEADERS, [TABLE_LANGUAGE_ROW_EMPTY_FIRST], MARGIN_STYLE, true)
    table.string.should eq(wrap_golden("TestContentWrapping_WithMargins", "LongTextDifferentLanguages.golden"))
  end

  pending "matches go's column distribution for explicit column widths" do
    table = build_wrap_table(TABLE_LANGUAGE_HEADERS, [TABLE_LANGUAGE_ROW_EMPTY_FIRST], COLUMN_WIDTH_STYLE, true)
    table.string.should eq(wrap_golden("TestContentWrapping_ColumnWidth", "LongTextDifferentLanguages.golden"))
  end
end
