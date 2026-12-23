module Isoics
  class Note
    # @return [String]
    attr_reader :text, :ics_code

    # @param note [Hash]
    def initialize(note)
      @text, @ics_code = note.values_at(:text, :"ics-code")
    end

    # Fetch referenced ICS.
    # @return [Isoics::ICS]
    def ics
      Isoics.fetch ics_code if ics_code
    end
  end

  class ICS
    # All ICS records, loaded from the bundled JSON data at load time and
    # deep-frozen shareable (Ractor.make_shareable), so that non-main
    # Ractors read the same read-only table instead of re-reading data files
    # or sharing unfrozen constants (isoics#38).
    TABLE = begin
      records = Dir.glob(File.expand_path("../../ics/*.json", __dir__)).sort
        .each_with_object({}) do |file, acc|
          data = JSON.parse(File.read(file), symbolize_names: true)
          acc[data[:code]] = data
        end
      defined?(Ractor) ? Ractor.make_shareable(records) : records.freeze
    end

    # @return [String]
    attr_reader(:code, :fieldcode, :groupcode, :subgroupcode, :description,
                :description_full)

    # @return [Array<Isoics::Note>]
    attr_reader :notes

    # @param ics_data [Hash]
    def initialize(fieldcode:, groupcode: nil, subgroupcode: nil)
      sbgcode = groupcode && subgroupcode
      code = [fieldcode.to_s, groupcode, sbgcode].compact.join "."
      ics_data = TABLE[code]
      if ics_data
        @code, @fieldcode, @groupcode, @subgroupcode, @description,
            @description_full = ics_data.values_at(
          :code, :fieldcode, :groupcode, :subgroupcode, :description, :descriptionFull
        )

        @notes = ics_data[:notes]&.map { |n| Note.new n }
        @notes ||= []
      else
        warn "[isoics] code \"#{code}\" not found in ICS list"
        @code = code
        @fieldcode = fieldcode
        @groupcode = groupcode
        @subgroupcode = sbgcode
      end
    end
  end
end
