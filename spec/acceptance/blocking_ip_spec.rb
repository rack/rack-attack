# frozen_string_literal: true

require_relative "../spec_helper"

describe "Blocking an IP" do
  let(:notifications) { [] }

  before do
    Rack::Attack.blocklist_ip("1.2.3.4")
  end

  it "forbids request if IP matches" do
    get "/", {}, "REMOTE_ADDR" => "1.2.3.4"

    assert_equal 403, last_response.status
  end

  it "succeeds if IP doesn't match" do
    get "/", {}, "REMOTE_ADDR" => "5.6.7.8"

    assert_equal 200, last_response.status
  end

  it "succeeds if IP is missing" do
    get "/", {}, "REMOTE_ADDR" => ""

    assert_equal 200, last_response.status
  end

  it "notifies when the request is blocked" do
    ActiveSupport::Notifications.subscribe("blocklist.rack_attack") do |_name, _start, _finish, _id, payload|
      notifications.push(payload)
    end

    get "/", {}, "REMOTE_ADDR" => "5.6.7.8"

    assert notifications.empty?

    get "/", {}, "REMOTE_ADDR" => "1.2.3.4"

    assert_equal 1, notifications.size
    notification = notifications.pop
    assert_equal :blocklist, notification[:request].env["rack.attack.match_type"]
  end

  it "forbids equivalent IPv6 representations" do
    Rack::Attack.blocklist_ip("::1")

    get "/", {}, "REMOTE_ADDR" => "0:0:0:0:0:0:0:1"

    assert_equal 403, last_response.status
  end

  it "is not affected if the configured IP string is mutated later" do
    ip = +"9.8.7.6"
    Rack::Attack.blocklist_ip(ip)
    ip.replace("5.6.7.8")

    get "/", {}, "REMOTE_ADDR" => "9.8.7.6"
    assert_equal 403, last_response.status

    get "/", {}, "REMOTE_ADDR" => "5.6.7.8"
    assert_equal 200, last_response.status
  end

  it "re-parses request IP if REMOTE_ADDR changes mid-request" do
    Rack::Attack.safelist("rewrite ip") do |req|
      req.env["REMOTE_ADDR"] = "1.2.3.4"
      false
    end

    get "/", {}, "REMOTE_ADDR" => "5.6.7.8"

    assert_equal 403, last_response.status
  end

  it "raises IPAddr::InvalidAddressError for an invalid configured IP" do
    assert_raises(IPAddr::InvalidAddressError) do
      Rack::Attack.blocklist_ip("not-an-ip")
    end
  end
end
