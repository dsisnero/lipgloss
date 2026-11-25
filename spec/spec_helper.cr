require "spec"
require "lipgloss"

# The specs exercise this working tree. `lipgloss` resolves through lib/lipgloss,
# which shard.override.yml points at the repository root — needed because
# bubbletea depends on the published lipgloss shard and TUI code has to reach the
# same files the specs do. Fail loudly rather than silently testing a stale
# installed copy.
__local_source = File.realpath(File.expand_path("../src/lipgloss.cr", __DIR__))
__installed_source = File.expand_path("../lib/lipgloss/src/lipgloss.cr", __DIR__)
unless File.exists?(__installed_source) && File.realpath(__installed_source) == __local_source
  raise "lib/lipgloss does not point at this checkout — run `shards install` " \
        "(shard.override.yml maps the lipgloss dependency to the repository root)"
end
