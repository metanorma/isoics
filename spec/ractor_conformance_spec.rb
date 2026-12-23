# frozen_string_literal: true

require "spec_helper"
require "open3"
require "rbconfig"

# Ractor contract (isoics#38): metanorma compiles documents in non-main
# Ractors, so the public API has to run there.
#
# Every example runs in a child Ruby process: once a process has spawned a
# Ractor, later examples in it can fail on lazy class-level state, so the
# suite process never creates one.
RSpec.describe "Ractor conformance" do
  # Runs the block inside Ractor.new in a fresh process and returns its
  # printed result. `prelude` runs in the child's main Ractor after the
  # require and before the worker spawns. Ractor#take became Ractor#value
  # in Ruby 4.0.
  def in_child_ractor(args, body, prelude: "")
    script = +"require \"isoics\"\n"
    script << prelude
    script << "ractor = Ractor.new(#{args.inspect}) { |*a| #{body} }\n"
    script << "print(RUBY_VERSION.start_with?('3.') ? ractor.take : ractor.value)\n"

    out, err, status = Open3.capture3(RbConfig.ruby, "-Ilib", "-e", script)
    raise "#{err}#{out}" unless status.success?

    out
  end

  it "fetches an ICS subgroup (with notes) in a non-main Ractor" do
    result = in_child_ractor(
      "01.140.30",
      "ics = Isoics.fetch(a[0]); " \
      "[ics.code, ics.fieldcode, ics.description, ics.notes.size].inspect",
    )

    expect(result).to eq('["01.140.30", "01", ' \
                         '"Documents in administration, commerce and ' \
                         'industry", 3]')
  end

  it "resolves a note's referenced ICS in a non-main Ractor" do
    result = in_child_ractor(
      "01.140.30",
      "note = Isoics.fetch(a[0]).notes.first; " \
      "[note.ics_code, note.ics.description].inspect",
    )

    expect(result).to eq('["01.110", "Technical product documentation"]')
  end

  it "publishes its data table as a Ractor-shareable constant" do
    result = in_child_ractor(
      [],
      "[Ractor.shareable?(Isoics::ICS::TABLE), " \
      "Isoics::ICS::TABLE[\"01.140.30\"][:subgroupcode]].inspect",
      prelude: "Isoics.publish_ractor_state!\nIsoics.publish_ractor_state!\n",
    )

    expect(result).to eq('[true, "30"]')
  end
end
