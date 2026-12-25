# frozen_string_literal: true

module Rack
  class Attack
    class Check
      attr_reader :name, :block, :type

      def initialize(name, options = {}, &block)
        @name = name
        @block = block
        @type = options.fetch(:type, nil)
      end

      def matched_by?(request)
        match = block.call(request)
        if match
          request.env["rack.attack.matched"] = name
          request.env["rack.attack.match_type"] = type
          Rack::Attack.instrument(request)
        end
        match
      end
    end
  end
end
