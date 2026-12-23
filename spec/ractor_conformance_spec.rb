# frozen_string_literal: true

require "spec_helper"
require "open3"
require "rbconfig"

# Ractor contract (isoics#38): metanorma compiles documents in non-main
# Ractors, so the public API and its shareable ICS data table have to run
# there.
#
# Every example runs in a child Ruby process: once a process has spawned a
# Ractor, later examples in it can fail on lazy class-level state, so the
# suite process never creates one.
RSpec.describe "Ractor conformance" do
  # Runs a script in a child Ruby process against the working tree's lib.
  def run_child(script)
    out, err, status = Open3.capture3(RbConfig.ruby, "-Ilib", "-e", script)
    raise "#{err}#{out}" unless status.success?

    out
  end

  # Runs the block inside Ractor.new in a fresh process and returns its
  # printed result. Ractor#take became Ractor#value in Ruby 4.0.
  def in_child_ractor(args, body)
    run_child(<<~RUBY)
      require "isoics"
      ractor = Ractor.new(#{args.inspect}) { |*a| #{body} }
      print(RUBY_VERSION.start_with?('3.') ? ractor.take : ractor.value)
    RUBY
  end

  it "fetches a subgroup (with notes) in a non-main Ractor" do
    result = in_child_ractor(
      "01.140.30",
      "ics = Isoics.fetch(a[0]); " \
      "[ics.code, ics.fieldcode, ics.groupcode, ics.subgroupcode, " \
      "ics.description, ics.notes.size].inspect",
    )

    expect(result).to eq(
      '["01.140.30", "01", "140", "30", ' \
      '"Documents in administration, commerce and industry", 3]',
    )
  end

  it "resolves a note's referenced ICS in a non-main Ractor" do
    result = in_child_ractor(
      "01.140.30",
      "note = Isoics.fetch(a[0]).notes.first; " \
      "[note.text, note.ics_code, note.ics.code, " \
      "note.ics.description].inspect",
    )

    expect(result).to eq(
      '["Technical product documentation, see {ics-code}", "01.110", ' \
      '"01.110", "Technical product documentation"]',
    )
  end

  it "fetches a field in a non-main Ractor" do
    result = in_child_ractor(
      "01",
      "ics = Isoics.fetch(fieldcode: a[0]); " \
      "[ics.code, ics.description, ics.notes.size].inspect",
    )

    expect(result).to eq(
      '["01", "Generalities. Terminology. Standardization. Documentation", 0]',
    )
  end

  it "publishes the ICS data table as shareable state" do
    out = run_child(<<~RUBY)
      require "isoics"
      raise "table not shareable" unless Ractor.shareable?(Isoics::Data::TABLE)
      raise "publish" unless Isoics.publish_ractor_state! == true
      raise "publish idempotent" unless Isoics.publish_ractor_state! == true
      print Isoics::Data::TABLE["01.140.30"][:code]
    RUBY

    expect(out).to eq("01.140.30")
  end
end
