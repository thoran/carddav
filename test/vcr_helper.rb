# test/vcr_helper.rb

require 'uri'
require 'vcr'

EXAMPLE_CARDDAV_URL = 'https://carddav.example.com/dav/'
CARDDAV_URL = ENV.fetch('CARDDAV_URL', EXAMPLE_CARDDAV_URL)

# Replaces the account-identifier segment in CardDAV collection paths (e.g.
# /principals/user/<id>/ or /addressbooks/user/<id>/) with a fixed placeholder, so
# a committed cassette does not expose an account-specific id. The collection name
# after the id (an addressbook name, say) is preserved. Covers the common
# collection/realm/id layout; the credential filters still scrub email-style ids.
ACCOUNT_PATH = %r{(/(?:principals|addressbooks)/[^/]+/)[^/]+/}

def anonymise_account_path(string)
  string&.gsub(ACCOUNT_PATH, '\1anon/')
end

VCR.configure do |config|
  config.cassette_library_dir = File.expand_path('cassettes', __dir__)
  config.hook_into :webmock
  config.filter_sensitive_data(URI(EXAMPLE_CARDDAV_URL).host){URI(ENV['CARDDAV_URL']).host if ENV['CARDDAV_URL']}
  # Basic auth is base64(user:pass), so the credential filters below would not catch it — filter the Authorization header itself too.
  config.filter_sensitive_data('<BASIC_AUTH>'){|interaction| interaction.request.headers['Authorization']&.first}
  config.filter_sensitive_data('<CARDDAV_USERNAME>'){ENV['CARDDAV_USERNAME']}
  config.filter_sensitive_data('<CARDDAV_PASSWORD>'){ENV['CARDDAV_PASSWORD']}
  # Anonymise account ids in request URIs and response bodies before writing. The
  # rewrite is self-consistent (the same paths drive the next request), so the
  # anonymised cassette still replays.
  config.before_record do |interaction|
    interaction.request.uri = anonymise_account_path(interaction.request.uri)
    interaction.response.body = anonymise_account_path(interaction.response.body)
  end
end

def carddav_client
  CardDAV.new(
    CARDDAV_URL,
    username: ENV.fetch('CARDDAV_USERNAME', 'recorded'),
    password: ENV.fetch('CARDDAV_PASSWORD', 'recorded')
  )
end

# Records against the real server when credentials are present; replays from the
# committed cassette otherwise. Skips when a real request would be needed but no
# credentials are set, so the suite stays green without an account. To re-record,
# delete the cassette and re-run with credentials.
def with_carddav_cassette(name)
  cassette = File.join(VCR.configuration.cassette_library_dir, "#{name}.yml")
  unless File.exist?(cassette) || ENV['CARDDAV_USERNAME']
    raise Minitest::Skip, "no cassette '#{name}.yml' and CARDDAV_USERNAME unset; export CARDDAV_URL/CARDDAV_USERNAME/CARDDAV_PASSWORD to record"
  end
  VCR.use_cassette(name){yield}
end
