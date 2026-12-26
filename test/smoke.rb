# frozen_string_literal: true

# Loads an installed native gem and bundles two modules with it. Run it with plain `ruby`,
# outside of Bundler, so that `require "rolldown"` finds the gem and not this checkout.

require "tmpdir"
require "rolldown"

abi = RUBY_VERSION.split(".").first(2).join(".")
spec = Gem.loaded_specs["rolldown"] or abort "rolldown was not loaded from an installed gem"
expected = File.join(spec.full_gem_path, "lib", "rolldown", abi, "rolldown.#{RbConfig::CONFIG["DLEXT"]}")
loaded = $LOADED_FEATURES.grep(%r{/rolldown\.(so|bundle)\z})

abort "expected #{expected} to be loaded, got #{loaded.inspect}" unless loaded.map { |path| File.realpath(path) } == [File.realpath(expected)]

Dir.mktmpdir do |dir|
  File.write(File.join(dir, "greet.js"), "export const greet = (name) => `Hello ${name}`;\n")
  File.write(File.join(dir, "main.js"), "import { greet } from './greet.js';\nconsole.log(greet(globalThis.name));\n")

  code = Rolldown.build(input: "main.js", cwd: dir, output: { format: "esm" }).entry.code

  abort "unexpected bundle:\n#{code}" if !code.include?("Hello ") || code.include?("import ")
end

puts "#{spec.full_name} works on #{RUBY_DESCRIPTION} (Rolldown #{Rolldown.rolldown_version})"
