# frozen_string_literal: true

# Home-server overrides (HOMESERVER.md). Each part is off unless its variable is set,
# so this file changes nothing on dabble.me or in tests.

# Photos: send every Fog S3 client to the local SeaweedFS server instead of AWS,
# and build public photo URLs from the address browsers can reach.
if ENV["AWS_ENDPOINT"].present?
  require "fog/aws"

  module HomeserverS3Endpoint
    def initialize(options = {})
      super(options.merge(endpoint: ENV["AWS_ENDPOINT"], path_style: true, region: "us-east-1"))
    end
  end
  Fog::AWS::Storage::Real.prepend(HomeserverS3Endpoint)

  CarrierWave.configure do |config|
    config.asset_host = "#{ENV.fetch('AWS_PUBLIC_ENDPOINT', ENV['AWS_ENDPOINT'])}/#{ENV.fetch('AWS_BUCKET', nil)}"
  end
end

if Rails.env.development? && ENV["EXTRA_HOSTS"].present?
  # Allow the server's LAN and Tailscale names (Rails blocks unknown hosts in development).
  Rails.application.config.hosts.concat(ENV.fetch("EXTRA_HOSTS", "").split(",").map(&:strip).reject(&:empty?))

  # No Mailgun: write emails (sign-in codes included) to tmp/mails instead of sending them.
  ActionMailer::Base.delivery_method = :file
  ActionMailer::Base.file_settings = { location: Rails.root.join("tmp/mails") }
end
