require "isoics/version"
require "json"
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

    # Ractor contract (isoics#38): the ICS data table is loaded at load
    # time and deep-frozen shareable (see Isoics::ICS::TABLE), so non-main
    # Ractors read it without any per-process setup. Call once in the main
    # Ractor after load, before worker Ractors spawn, to assert the
    # contract. Idempotent.
    def publish_ractor_state!
      return true unless defined?(Ractor)

      unless Ractor.current == Ractor.main
        raise Ractor::IsolationError,
              "Isoics.publish_ractor_state! must run in the main Ractor"
      end

      Ractor.make_shareable(ICS::TABLE)
      unless Ractor.shareable?(ICS::TABLE)
        raise Ractor::IsolationError,
              "Isoics::ICS::TABLE is not Ractor-shareable"
      end

      true
    end
  end
end
