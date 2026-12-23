# frozen_string_literal: true

require "json"

module Isoics
  # The ICS data table: every JSON record under ics/, keyed by its dotted
  # ICS code (e.g. "01.140.30"). The table is loaded once at require time
  # and deeply frozen with Ractor.make_shareable, so every Ractor reads
  # the same shareable table instead of re-reading the data files.
  module Data
    # The directory of ICS JSON records shipped with the gem.
    DIRECTORY = File.expand_path("../../ics", __dir__)

    class << self
      # Load every ICS record, keyed by dotted ICS code.
      # @return [Hash{String => Hash}]
      def load
        paths.each_with_object({}) do |path, table|
          table[code_for(path)] = JSON.parse(File.read(path),
                                             symbolize_names: true)
        end
      end

      private

      def paths
        Dir.glob(File.join(DIRECTORY, "*.json"))
      end

      # "01_140_30.json" => "01.140.30"
      def code_for(path)
        File.basename(path, ".json").tr("_", ".")
      end
    end

    # The shareable, deep-frozen ICS data table.
    TABLE = Ractor.make_shareable(load)
  end
end
