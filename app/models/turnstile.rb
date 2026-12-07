require "net/http"

class Turnstile
  VERIFY_URI = URI("https://challenges.cloudflare.com/turnstile/v0/siteverify")
  TEST_SITE_KEY = "1x00000000000000000000BB"
  TEST_SECRET_KEY = "1x0000000000000000000000000000000AA"

  def self.site_key
    ENV.fetch("TURNSTILE_SITE_KEY") { TEST_SITE_KEY if Rails.env.local? }
  end

  def self.secret_key
    ENV.fetch("TURNSTILE_SECRET_KEY") { TEST_SECRET_KEY if Rails.env.local? }
  end

  def self.enabled?
    site_key.present? && secret_key.present?
  end

  def self.verify(token, remote_ip:)
    return true unless enabled?
    return false if token.blank?

    response = Net::HTTP.start(VERIFY_URI.host, VERIFY_URI.port, use_ssl: true, open_timeout: 3, read_timeout: 3) do |http|
      http.post(VERIFY_URI.path, URI.encode_www_form(secret: secret_key, response: token, remoteip: remote_ip))
    end
    result = JSON.parse(response.body)
    Rails.logger.warn("[Turnstile] Vérification refusée : #{result['error-codes'].inspect}") unless result["success"]
    result["success"] == true
  rescue Net::OpenTimeout, Net::ReadTimeout, SocketError, SystemCallError, OpenSSL::SSL::SSLError, JSON::ParserError => e
    Rails.logger.error("[Turnstile] Cloudflare injoignable, demande acceptée : #{e.class} - #{e.message}")
    true
  end
end
