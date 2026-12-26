# frozen_string_literal: true

require_relative 'spec_helper'

describe 'Rack::Attack.track' do
  let(:notifications) { [] }

  before do
    Rack::Attack.track("everything") { |_req| true }
  end

  it_allows_ok_requests

  it "should tag the env" do
    get '/'

    _(last_request.env['rack.attack.matched']).must_equal 'everything'
    _(last_request.env['rack.attack.match_type']).must_equal :track
  end

  describe "with a notification subscriber and two tracks" do
    before do
      # A second track
      Rack::Attack.track("homepage") { |req| req.path == "/" }

      ActiveSupport::Notifications.subscribe("track.rack_attack") do |_name, _start, _finish, _id, payload|
        notifications.push(payload)
      end

      get "/"
    end

    it "should notify twice" do
      _(notifications.size).must_equal 2
    end
  end

  describe "without limit and period options" do
    it "should assign the track filter to a Check instance" do
      track = Rack::Attack.track("homepage") { |req| req.path == "/" }

      _(track.filter.class).must_equal Rack::Attack::Check
    end
  end

  describe "with limit and period options" do
    it "should assign the track filter to a Throttle instance" do
      track = Rack::Attack.track("homepage", limit: 10, period: 10) { |req| req.path == "/" }

      _(track.filter.class).must_equal Rack::Attack::Throttle
    end
  end

  describe "with an options hash shared with a throttle" do
    it "should not mutate the options hash" do
      options = { limit: 10, period: 10 }
      Rack::Attack.track("homepage", options) { |req| req.path == "/" }
      throttle = Rack::Attack.throttle("homepage", options) { |req| req.path == "/" }

      _(options).must_equal(limit: 10, period: 10)
      _(throttle.type).must_equal :throttle
    end

    it "should accept a frozen options hash" do
      track = Rack::Attack.track("homepage", { limit: 10, period: 10 }.freeze) { |req| req.path == "/" }

      _(track.filter.type).must_equal :track
    end
  end
end
