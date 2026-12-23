require "isoics/version"
require "isoics/data"
require "isoics/ics"

module Isoics
  class << self
    # Fetch ICS data by code.
    # @param code [String]
    # @param fieldcode [String]
    # @param groupcode [String]
    # @param subgroupcode [String]
    # @return [Isoics::ICS]
    def fetch(code = nil, fieldcode: nil, groupcode: nil, subgroupcode: nil)
      unless code || fieldcode
        raise(ArgumentError,
              "wrong arguments (should be string or { fieldcode: [String] }")
      end

      if code
        fieldcode, groupcode, subgroupcode = code.split "."
      end

      ICS.new(fieldcode: fieldcode, groupcode: groupcode,
              subgroupcode: subgroupcode)
    end

    # Publish the ICS data table for non-main Ractors. The table is loaded
    # and deeply frozen at require time (Ractor.make_shareable), so
    # publishing only asserts that the snapshot is shareable. Idempotent;
    # call in the main Ractor after load, before workers spawn.
    # @return [Boolean]
    def publish_ractor_state!
      unless Ractor.current == Ractor.main
        raise Ractor::IsolationError,
              "Isoics.publish_ractor_state! must run in the main Ractor"
      end

      unless Ractor.shareable?(Data::TABLE)
        raise Ractor::IsolationError, "Isoics::Data::TABLE is not shareable"
      end

      true
    end
  end
end
